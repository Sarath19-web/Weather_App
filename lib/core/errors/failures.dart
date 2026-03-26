/// Sealed class hierarchy for location and weather failures.
/// Every failure carries a human-readable [message] suitable for display.
sealed class Failure {
  const Failure(this.message);
  final String message;
}

// ── Location failures ────────────────────────────────────────────────────────

/// GPS / location services are switched off on the device.
final class LocationServiceDisabledFailure extends Failure {
  const LocationServiceDisabledFailure()
      : super('Location services are disabled. Please enable GPS in device settings.');
}

/// User denied the permission prompt.
final class LocationPermissionDeniedFailure extends Failure {
  const LocationPermissionDeniedFailure()
      : super('Location permission was denied. Please allow location access to continue.');
}

/// User denied and selected "Don\'t ask again"; must be resolved in app settings.
final class LocationPermissionPermanentlyDeniedFailure extends Failure {
  const LocationPermissionPermanentlyDeniedFailure()
      : super('Location permission is permanently denied. Open app settings to enable it.');
}

/// Location fix timed out.
final class LocationTimeoutFailure extends Failure {
  const LocationTimeoutFailure()
      : super('Could not determine your location in time. Please try again.');
}

/// Catch-all for unexpected location errors.
final class LocationUnknownFailure extends Failure {
  const LocationUnknownFailure(String detail)
      : super('Location error: $detail');
}

// ── Weather / network failures ───────────────────────────────────────────────

/// API returned a non-2xx status code.
final class WeatherApiFailure extends Failure {
  const WeatherApiFailure(int statusCode)
      : super('Weather service returned an error (HTTP $statusCode).');
}

/// JSON parsing failed.
final class WeatherParseFailure extends Failure {
  const WeatherParseFailure()
      : super('Could not parse weather data. Please try again.');
}

/// Network is unreachable.
final class NetworkFailure extends Failure {
  const NetworkFailure()
      : super('No internet connection. Please check your network and retry.');
}

/// Catch-all for unexpected weather errors.
final class WeatherUnknownFailure extends Failure {
  const WeatherUnknownFailure(String detail)
      : super('Weather error: $detail');
}
