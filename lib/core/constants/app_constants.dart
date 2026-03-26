/// Central place for all compile-time constants.
abstract final class AppConstants {
  // ── Weather API ────────────────────────────────────────────────────────────
  static const String weatherBaseUrl = 'https://api.open-meteo.com/v1/forecast';

  /// Fields requested from the current-weather endpoint.
  static const String currentFields =
      'temperature_2m,apparent_temperature,weather_code,'
      'wind_speed_10m,wind_direction_10m,relative_humidity_2m,cloud_cover';

  static const String hourlyFields =
      'temperature_2m,precipitation_probability,weather_code,wind_speed_10m';

  static const String dailyFields =
      'temperature_2m_max,temperature_2m_min,weather_code,'
      'sunrise,sunset,precipitation_sum';

  // ── Location ───────────────────────────────────────────────────────────────
  /// Duration before a single location fix is considered timed-out.
  static const Duration locationTimeout = Duration(seconds: 15);

  /// Minimum distance (metres) before a cached position is considered stale.
  static const double locationStalenessMetres = 500;

  /// Maximum age of an accepted last-known position.
  static const Duration locationMaxAge = Duration(minutes: 5);

  // ── Cache ──────────────────────────────────────────────────────────────────
  static const String prefKeyLat        = 'cached_lat';
  static const String prefKeyLon        = 'cached_lon';
  static const String prefKeyCachedAt   = 'cached_at_ms';
  static const String prefKeyThemeMode  = 'theme_mode';

  /// How long a cached position is considered fresh.
  static const Duration positionCacheTtl = Duration(minutes: 10);
}
