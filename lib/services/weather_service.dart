import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';
import '../core/errors/failures.dart';
import '../models/location_data.dart';
import '../models/weather_data.dart';

/// Result type for weather fetch operations.
typedef WeatherResult = ({WeatherData? data, Failure? failure});

/// Abstraction for weather data retrieval.
abstract interface class IWeatherService {
  Future<WeatherResult> fetchWeather(LocationData location);
}

/// Open-Meteo implementation — no API key required.
final class WeatherService implements IWeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<WeatherResult> fetchWeather(LocationData location) async {
    final uri = _buildUri(location.latitude, location.longitude);

    try {
      final response = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        return (data: null, failure: WeatherApiFailure(response.statusCode));
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final data = WeatherData.fromJson(json);
      return (data: data, failure: null);
    } on SocketException {
      return (data: null, failure: const NetworkFailure());
    } on TimeoutException {
      return (data: null, failure: const NetworkFailure());
    } on FormatException {
      return (data: null, failure: const WeatherParseFailure());
    } catch (e) {
      return (data: null, failure: WeatherUnknownFailure(e.toString()));
    }
  }

  static Uri _buildUri(double lat, double lon) {
    return Uri.parse(AppConstants.weatherBaseUrl).replace(
      queryParameters: {
        'latitude':       lat.toStringAsFixed(6),
        'longitude':      lon.toStringAsFixed(6),
        'current':        AppConstants.currentFields,
        'hourly':         AppConstants.hourlyFields,
        'daily':          AppConstants.dailyFields,
        'timezone':       'auto',
        'forecast_days':  '10',
      },
    );
  }
}
