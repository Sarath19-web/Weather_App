/// Immutable value object for current weather conditions.
final class CurrentWeather {
  const CurrentWeather({
    required this.temperature,
    required this.apparentTemperature,
    required this.weatherCode,
    required this.windSpeed,
    required this.windDirection,
    required this.humidity,
    required this.cloudCover,
    required this.time,
  });

  final double temperature;
  final double apparentTemperature;
  final int weatherCode;
  final double windSpeed;
  final double windDirection;
  final int humidity;
  final int cloudCover;
  final DateTime time;

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    return CurrentWeather(
      temperature:          (current['temperature_2m'] as num).toDouble(),
      apparentTemperature:  (current['apparent_temperature'] as num).toDouble(),
      weatherCode:          current['weather_code'] as int,
      windSpeed:            (current['wind_speed_10m'] as num).toDouble(),
      windDirection:        (current['wind_direction_10m'] as num).toDouble(),
      humidity:             current['relative_humidity_2m'] as int,
      cloudCover:           current['cloud_cover'] as int,
      time:                 DateTime.parse(current['time'] as String),
    );
  }

  @override
  String toString() =>
      'CurrentWeather(${temperature.toStringAsFixed(1)}C, code: $weatherCode)';
}

/// Immutable value object for a single day in the 10-day daily forecast.
final class DailyForecast {
  const DailyForecast({
    required this.date,
    required this.maxTemp,
    required this.minTemp,
    required this.weatherCode,
    required this.sunrise,
    required this.sunset,
    required this.precipitationSum,
  });

  final DateTime date;
  final double maxTemp;
  final double minTemp;
  final int weatherCode;
  final DateTime sunrise;
  final DateTime sunset;
  final double precipitationSum;
}

/// Immutable value object for a single hour in the hourly forecast.
final class HourlyForecast {
  const HourlyForecast({
    required this.time,
    required this.temperature,
    required this.precipitationProbability,
    required this.weatherCode,
    required this.windSpeed,
  });

  final DateTime time;
  final double temperature;
  final int precipitationProbability;
  final int weatherCode;
  final double windSpeed;
}

/// Root aggregate returned by the weather service.
final class WeatherData {
  const WeatherData({
    required this.current,
    required this.hourly,
    required this.daily,
    required this.latitude,
    required this.longitude,
    required this.timezone,
  });

  final CurrentWeather current;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;
  final double latitude;
  final double longitude;
  final String timezone;

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    return WeatherData(
      current:   CurrentWeather.fromJson(json),
      hourly:    _parseHourly(json),
      daily:     _parseDaily(json),
      latitude:  (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timezone:  json['timezone'] as String? ?? 'UTC',
    );
  }

  static List<HourlyForecast> _parseHourly(Map<String, dynamic> json) {
    final h = json['hourly'] as Map<String, dynamic>? ?? {};
    final times  = (h['time']  as List?)?.cast<String>() ?? [];
    final temps  = (h['temperature_2m'] as List?)?.cast<num>() ?? [];
    final precip = (h['precipitation_probability'] as List?)?.cast<int>() ?? [];
    final codes  = (h['weather_code'] as List?)?.cast<int>() ?? [];
    final winds  = (h['wind_speed_10m'] as List?)?.cast<num>() ?? [];

    return List.generate(times.length, (i) {
      return HourlyForecast(
        time:                     DateTime.parse(times[i]),
        temperature:              temps[i].toDouble(),
        precipitationProbability: i < precip.length ? precip[i] : 0,
        weatherCode:              i < codes.length  ? codes[i]  : 0,
        windSpeed:                i < winds.length  ? winds[i].toDouble() : 0,
      );
    });
  }

  static List<DailyForecast> _parseDaily(Map<String, dynamic> json) {
    final d = json['daily'] as Map<String, dynamic>? ?? {};
    final times    = (d['time']                as List?)?.cast<String>() ?? [];
    final maxTemps = (d['temperature_2m_max']  as List?)?.cast<num>()   ?? [];
    final minTemps = (d['temperature_2m_min']  as List?)?.cast<num>()   ?? [];
    final codes    = (d['weather_code']         as List?)?.cast<int>()   ?? [];
    final sunrises = (d['sunrise']              as List?)?.cast<String>() ?? [];
    final sunsets  = (d['sunset']               as List?)?.cast<String>() ?? [];
    final precips  = (d['precipitation_sum']    as List?)?.cast<num>()   ?? [];

    return List.generate(times.length, (i) {
      return DailyForecast(
        date:             DateTime.parse(times[i]),
        maxTemp:          i < maxTemps.length ? maxTemps[i].toDouble() : 0,
        minTemp:          i < minTemps.length ? minTemps[i].toDouble() : 0,
        weatherCode:      i < codes.length   ? codes[i]               : 0,
        sunrise:          i < sunrises.length ? DateTime.parse(sunrises[i]) : DateTime.now(),
        sunset:           i < sunsets.length  ? DateTime.parse(sunsets[i])  : DateTime.now(),
        precipitationSum: i < precips.length  ? precips[i].toDouble()       : 0,
      );
    });
  }
}
