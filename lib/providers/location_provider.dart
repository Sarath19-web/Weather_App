import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/failures.dart';
import '../models/location_data.dart';
import '../services/location_service.dart';

// ── Infrastructure provider ───────────────────────────────────────────────────

/// Single [LocationService] instance for the lifetime of the app.
/// No async dependency chain — [LocationService] manages its own
/// [SharedPreferences] lazily, eliminating the provider deadlock.
final locationServiceProvider = Provider<LocationService>(
  (_) => LocationService(),
);

// ── State ────────────────────────────────────────────────────────────────────

sealed class LocationState {
  const LocationState();
}

final class LocationInitial extends LocationState {
  const LocationInitial();
}

final class LocationLoading extends LocationState {
  const LocationLoading();
}

final class LocationSuccess extends LocationState {
  const LocationSuccess(this.data);
  final LocationData data;
}

final class LocationPermissionDenied extends LocationState {
  const LocationPermissionDenied();
}

final class LocationPermissionPermanentDenied extends LocationState {
  const LocationPermissionPermanentDenied();
}

final class LocationServiceOff extends LocationState {
  const LocationServiceOff();
}

final class LocationFailedState extends LocationState {
  const LocationFailedState(this.failure);
  final Failure failure;
}

// ── Notifier ─────────────────────────────────────────────────────────────────

/// Drives the location resolution lifecycle.
class LocationNotifier extends Notifier<LocationState> {
  @override
  LocationState build() => const LocationInitial();

  LocationService get _service => ref.read(locationServiceProvider);

  /// Primary entry point — resolve location (cache-first, then fresh GPS).
  Future<void> resolve() async {
    state = const LocationLoading();
    try {
      final result = await _service.getCachedOrFreshLocation();
      state = result.failure != null
          ? _mapFailure(result.failure!)
          : LocationSuccess(result.data!);
    } catch (e) {
      // Safety net: any unexpected exception must leave a recoverable state,
      // never the permanent LocationLoading spinner.
      state = LocationFailedState(LocationUnknownFailure(e.toString()));
    }
  }

  /// Force a fresh GPS fix, ignoring the cache.
  Future<void> refresh() async {
    state = const LocationLoading();
    try {
      final result = await _service.getCurrentLocation();
      state = result.failure != null
          ? _mapFailure(result.failure!)
          : LocationSuccess(result.data!);
    } catch (e) {
      state = LocationFailedState(LocationUnknownFailure(e.toString()));
    }
  }

  Future<void> openLocationSettings() => _service.openLocationSettings();
  Future<void> openAppSettings()      => _service.openAppSettings();

  LocationState _mapFailure(Failure failure) => switch (failure) {
        LocationServiceDisabledFailure()             => const LocationServiceOff(),
        LocationPermissionDeniedFailure()            => const LocationPermissionDenied(),
        LocationPermissionPermanentlyDeniedFailure() => const LocationPermissionPermanentDenied(),
        _                                            => LocationFailedState(failure),
      };
}

final locationProvider =
    NotifierProvider<LocationNotifier, LocationState>(LocationNotifier.new);
