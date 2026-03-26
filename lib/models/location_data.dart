import 'package:geolocator/geolocator.dart';

/// Immutable value object representing a resolved geographic coordinate pair.
final class LocationData {
  const LocationData({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.timestamp,
    this.address,
  });

  final double latitude;
  final double longitude;
  final String? address;

  /// Horizontal accuracy in metres.
  final double accuracy;

  final DateTime timestamp;

  factory LocationData.fromPosition(Position position, {String? address}) => LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        timestamp: position.timestamp,
        address: address,
      );

  /// Reconstruct from SharedPreferences cached values.
  factory LocationData.fromCache({
    required double latitude,
    required double longitude,
    required int cachedAtMs,
    String? address,
  }) =>
      LocationData(
        latitude: latitude,
        longitude: longitude,
        accuracy: double.nan, // accuracy not cached
        timestamp: DateTime.fromMillisecondsSinceEpoch(cachedAtMs),
        address: address,
      );

  bool get isAccurate => accuracy.isNaN || accuracy <= 100;

  LocationData copyWith({
    double? latitude,
    double? longitude,
    double? accuracy,
    DateTime? timestamp,
    String? address,
  }) {
    return LocationData(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracy: accuracy ?? this.accuracy,
      timestamp: timestamp ?? this.timestamp,
      address: address ?? this.address,
    );
  }

  @override
  String toString() =>
      'LocationData(lat: $latitude, lon: $longitude, address: $address, accuracy: ${accuracy}m)';

  @override
  bool operator ==(Object other) =>
      other is LocationData &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.address == address;

  @override
  int get hashCode => Object.hash(latitude, longitude, address);
}
