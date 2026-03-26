import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/failures.dart';
import '../models/location_data.dart';
import '../models/weather_data.dart';
import '../services/weather_service.dart';
import '../services/widget_service.dart';

// ── Infrastructure ───────────────────────────────────────────────────────────

final weatherServiceProvider = Provider<WeatherService>(
  (_) => WeatherService(),
);

// ── State ────────────────────────────────────────────────────────────────────

sealed class WeatherState {
  const WeatherState();
}

final class WeatherInitial extends WeatherState {
  const WeatherInitial();
}

final class WeatherLoading extends WeatherState {
  const WeatherLoading();
}

final class WeatherSuccess extends WeatherState {
  const WeatherSuccess(this.data);
  final WeatherData data;
}

final class WeatherFailedState extends WeatherState {
  const WeatherFailedState(this.failure);
  final Failure failure;
}

// ── Notifier ─────────────────────────────────────────────────────────────────

class WeatherNotifier extends Notifier<WeatherState> {
  @override
  WeatherState build() => const WeatherInitial();

  WeatherService get _service => ref.read(weatherServiceProvider);

  /// Fetch weather for the given [location].
  Future<void> fetch(LocationData location) async {
    state = const WeatherLoading();

    final result = await _service.fetchWeather(location);

    if (result.failure != null) {
      state = WeatherFailedState(result.failure!);
    } else {
      state = WeatherSuccess(result.data!);
      // Sync to home_widget
      await WidgetService.updateWidgetData(location, result.data!);
    }
  }

  void reset() => state = const WeatherInitial();
}

final weatherProvider =
    NotifierProvider<WeatherNotifier, WeatherState>(WeatherNotifier.new);
