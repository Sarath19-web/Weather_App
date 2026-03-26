import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/failures.dart';
import '../models/location_data.dart';

/// Result type wrapping either a [LocationData] value or a [Failure].
typedef LocationResult = ({LocationData? data, Failure? failure});

/// Abstraction for the location service — makes unit-testing straightforward.
abstract interface class ILocationService {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<LocationResult> getCurrentLocation();
  Future<LocationResult> getCachedOrFreshLocation();
  Future<void> openLocationSettings();
  Future<void> openAppSettings();
}

/// Production implementation backed by [Geolocator] and [SharedPreferences].
///
/// [SharedPreferences] is initialised lazily — no constructor injection needed,
/// which prevents the async-provider deadlock that caused the infinite
/// "Detecting location" spinner.
final class LocationService implements ILocationService {
  LocationService();

  /// Lazy SharedPreferences singleton — resolved once, reused thereafter.
  SharedPreferences? _prefsCache;

  Future<SharedPreferences> get _prefs async {
    _prefsCache ??= await SharedPreferences.getInstance();
    return _prefsCache!;
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() =>
      Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  /// Full permission + location flow in one call.
  ///
  /// Order of operations:
  ///   1. Check whether location services are enabled on device.
  ///   2. Check / request permission (shows dialog if needed).
  ///   3. Try last-known position first (fast path).
  ///   4. Request fresh GPS fix with dual-layer timeout guard.
  @override
  Future<LocationResult> getCurrentLocation() async {
    // 1. GPS service enabled?
    final serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) {
      return (data: null, failure: const LocationServiceDisabledFailure());
    }

    // 2. Permission
    final permFailure = await _resolvePermission();
    if (permFailure != null) return (data: null, failure: permFailure);

    // 3. Position fix
    final result = await _fetchPosition();
    if (result.data != null) {
      // 4. Geocode
      try {
        final placemarks = await placemarkFromCoordinates(result.data!.latitude, result.data!.longitude).timeout(const Duration(seconds: 5));
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final city = place.locality ?? place.subAdministrativeArea ?? '';
          final country = place.country ?? '';
          final address = [city, country].where((e) => e.isNotEmpty).join(', ');
          return (data: result.data!.copyWith(address: address.isNotEmpty ? address : 'Unknown Location'), failure: null);
        }
      } catch (_) {
        return (data: result.data!.copyWith(address: 'Unknown Location'), failure: null);
      }
    }
    return result;
  }

  /// Returns a cached position if it is still within [AppConstants.positionCacheTtl],
  /// otherwise falls back to a fresh GPS fix.
  @override
  Future<LocationResult> getCachedOrFreshLocation() async {
    final cached = await _readCache();
    if (cached != null) {
      final age = DateTime.now().difference(cached.timestamp);
      if (age < AppConstants.positionCacheTtl) {
        return (data: cached, failure: null);
      }
    }
    final result = await getCurrentLocation();
    if (result.data != null) await _writeCache(result.data!);
    return result;
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  /// Returns a [Failure] if permission is not (or cannot be) granted, else null.
  Future<Failure?> _resolvePermission() async {
    var permission = await checkPermission();

    if (permission == LocationPermission.denied) {
      // Shows the system permission dialog.
      permission = await requestPermission();
    }

    return switch (permission) {
      LocationPermission.denied =>
        const LocationPermissionDeniedFailure(),
      LocationPermission.deniedForever =>
        const LocationPermissionPermanentlyDeniedFailure(),
      _ => null, // whileInUse or always — proceed
    };
  }

  /// Fetches a fresh position with dual-layer timeout protection.
  ///
  /// Layer 1 — geolocator [timeLimit]: platform-level cancellation.
  /// Layer 2 — Dart [Future.timeout]: catches cases where the platform layer
  ///           silently hangs (observed on some Android 12+ devices).
  Future<LocationResult> _fetchPosition() async {
    try {
      // Fast path: use last-known position if recent enough.
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        final age = DateTime.now().difference(lastKnown.timestamp);
        if (age < AppConstants.locationMaxAge) {
          return (data: LocationData.fromPosition(lastKnown), failure: null);
        }
      }

      // Fresh fix — platform timeout + Dart-level safety net.
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: AppConstants.locationTimeout,
      ).timeout(
        // Safety net: 3 s longer than the geolocator timeout so the platform
        // error fires first under normal conditions.
        AppConstants.locationTimeout + const Duration(seconds: 3),
        onTimeout: () => throw TimeoutException('Location fix timed out'),
      );

      return (data: LocationData.fromPosition(position), failure: null);
    } on TimeoutException {
      return (data: null, failure: const LocationTimeoutFailure());
    } on LocationServiceDisabledException {
      return (data: null, failure: const LocationServiceDisabledFailure());
    } on PermissionDeniedException {
      return (data: null, failure: const LocationPermissionDeniedFailure());
    } catch (e) {
      return (data: null, failure: LocationUnknownFailure(e.toString()));
    }
  }

  // ── Cache helpers (now async because _prefs is async) ─────────────────────

  Future<LocationData?> _readCache() async {
    final p = await _prefs;
    final lat      = p.getDouble(AppConstants.prefKeyLat);
    final lon      = p.getDouble(AppConstants.prefKeyLon);
    final cachedAt = p.getInt(AppConstants.prefKeyCachedAt);
    final address  = p.getString('address_cache');

    if (lat == null || lon == null || cachedAt == null) return null;

    return LocationData.fromCache(
      latitude:   lat,
      longitude:  lon,
      cachedAtMs: cachedAt,
      address:    address,
    );
  }

  Future<void> _writeCache(LocationData data) async {
    final p = await _prefs;
    final futures = <Future>[
      p.setDouble(AppConstants.prefKeyLat, data.latitude),
      p.setDouble(AppConstants.prefKeyLon, data.longitude),
      p.setInt(AppConstants.prefKeyCachedAt,
          data.timestamp.millisecondsSinceEpoch),
    ];
    if (data.address != null) {
      futures.add(p.setString('address_cache', data.address!));
    }
    await Future.wait(futures);
  }
}
