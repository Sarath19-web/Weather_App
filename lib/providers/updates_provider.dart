import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/weather_data.dart';

// ─── Data Models ─────────────────────────────────────────────────────────────

enum TaskPriority { high, medium, low }

class UserTask {
  final String id;
  final String title;
  final TaskPriority priority;
  final bool isDone;
  final DateTime? date;
  final TimeOfDay? startTime;
  final TimeOfDay? endTime;

  const UserTask({
    required this.id,
    required this.title,
    this.priority = TaskPriority.medium,
    this.isDone = false,
    this.date,
    this.startTime,
    this.endTime,
  });

  UserTask copyWith({bool? isDone, DateTime? date, TimeOfDay? startTime, TimeOfDay? endTime}) =>
      UserTask(
        id: id,
        title: title,
        priority: priority,
        isDone: isDone ?? this.isDone,
        date: date ?? this.date,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
      );

  /// The hour (0-23) the task starts, or null if no time set.
  int? get startHour => startTime?.hour;
}

class SmartSuggestion {
  final String title;
  final String description;
  final String icon;
  final TaskPriority priority;

  const SmartSuggestion({required this.title, required this.description, required this.icon, required this.priority});
}

class AiRecommendation {
  final String message;
  final TaskPriority urgency;

  const AiRecommendation({required this.message, required this.urgency});
}

class WeatherAlert {
  final String title;
  final String message;
  final TaskPriority severity;

  const WeatherAlert({required this.title, required this.message, required this.severity});
}

// ─── State ───────────────────────────────────────────────────────────────────

class UpdatesState {
  final List<WeatherAlert> alerts;
  final List<SmartSuggestion> suggestions;
  final List<UserTask> tasks;
  final List<AiRecommendation> recommendations;

  const UpdatesState({
    this.alerts = const [],
    this.suggestions = const [],
    this.tasks = const [],
    this.recommendations = const [],
  });

  UpdatesState copyWith({
    List<WeatherAlert>? alerts,
    List<SmartSuggestion>? suggestions,
    List<UserTask>? tasks,
    List<AiRecommendation>? recommendations,
  }) =>
      UpdatesState(
        alerts: alerts ?? this.alerts,
        suggestions: suggestions ?? this.suggestions,
        tasks: tasks ?? this.tasks,
        recommendations: recommendations ?? this.recommendations,
      );
}

// ─── Notifier ────────────────────────────────────────────────────────────────

class UpdatesNotifier extends StateNotifier<UpdatesState> {
  UpdatesNotifier() : super(const UpdatesState());

  WeatherData? _weatherData;

  void processWeather(WeatherData data) {
    _weatherData = data;
    final alerts = _generateAlerts(data);
    final suggestions = _generateSuggestions(data);
    state = state.copyWith(alerts: alerts, suggestions: suggestions);
    _runAiEngine();
  }

  void addTask(UserTask task) {
    state = state.copyWith(tasks: [...state.tasks, task]);
    _runAiEngine();
  }

  void toggleTask(String id) {
    final updated = state.tasks.map((t) => t.id == id ? t.copyWith(isDone: !t.isDone) : t).toList();
    state = state.copyWith(tasks: updated);
  }

  void removeTask(String id) {
    state = state.copyWith(tasks: state.tasks.where((t) => t.id != id).toList());
    _runAiEngine();
  }

  // ── Alert generation ──────────────────────────────────────────────────────

  List<WeatherAlert> _generateAlerts(WeatherData data) {
    final alerts = <WeatherAlert>[];
    final c = data.current;
    final upcomingRain = data.hourly.take(6).any((h) => h.precipitationProbability > 60);

    if ([95, 96, 99].contains(c.weatherCode)) {
      alerts.add(const WeatherAlert(title: 'Thunderstorm Warning', message: 'Severe thunderstorm detected. Stay indoors and avoid travel.', severity: TaskPriority.high));
    }
    if (upcomingRain) {
      alerts.add(const WeatherAlert(title: 'Rain Incoming', message: 'Heavy rain expected within the next 2-6 hours.', severity: TaskPriority.medium));
    }
    if (c.windSpeed > 40) {
      alerts.add(WeatherAlert(title: 'High Wind Advisory', message: 'Wind at ${c.windSpeed.toStringAsFixed(0)} km/h. Avoid outdoor activities.', severity: TaskPriority.high));
    }
    if (c.temperature > 40) {
      alerts.add(const WeatherAlert(title: 'Extreme Heat', message: 'Temperature exceeds 40C. Limit sun exposure.', severity: TaskPriority.high));
    }
    if (c.temperature < 0) {
      alerts.add(const WeatherAlert(title: 'Freezing Conditions', message: 'Sub-zero temperatures. Roads may be icy.', severity: TaskPriority.medium));
    }
    return alerts;
  }

  // ── Smart suggestion generation ───────────────────────────────────────────

  List<SmartSuggestion> _generateSuggestions(WeatherData data) {
    final suggestions = <SmartSuggestion>[];
    final c = data.current;
    final hour = DateTime.now().hour;
    final isCommuteHour = (hour >= 7 && hour <= 10) || (hour >= 16 && hour <= 19);
    final rainLikely = data.hourly.take(6).any((h) => h.precipitationProbability > 50);

    if (rainLikely && isCommuteHour) {
      suggestions.add(const SmartSuggestion(title: 'Work From Home Recommended', description: 'Rain expected during commute hours. Consider remote work.', icon: 'home_work', priority: TaskPriority.high));
    }
    if ([95, 96, 99].contains(c.weatherCode)) {
      suggestions.add(const SmartSuggestion(title: 'Reschedule Outdoor Meetings', description: 'Thunderstorm conditions. Move meetings indoors.', icon: 'event_busy', priority: TaskPriority.high));
    }
    if (c.temperature > 35) {
      suggestions.add(const SmartSuggestion(title: 'Avoid Outdoor Tasks', description: 'Extreme heat. Postpone outdoor work until evening.', icon: 'wb_sunny', priority: TaskPriority.medium));
    }
    if (data.hourly.where((h) => h.time.hour >= 17 && h.time.hour <= 19).any((h) => h.precipitationProbability > 60)) {
      suggestions.add(const SmartSuggestion(title: 'Finish Meetings Early', description: 'Rain forecasted after 5 PM. Wrap up before then.', icon: 'logout', priority: TaskPriority.medium));
    }
    if (c.windSpeed < 15 && c.cloudCover < 30 && c.temperature > 18 && c.temperature < 32) {
      suggestions.add(const SmartSuggestion(title: 'Great Day for Outdoors', description: 'Clear skies and mild temperature. Perfect for outdoor tasks.', icon: 'park', priority: TaskPriority.low));
    }
    if (c.humidity > 85) {
      suggestions.add(const SmartSuggestion(title: 'Stay Hydrated', description: 'High humidity. Drink extra water and avoid prolonged exertion.', icon: 'water_drop', priority: TaskPriority.medium));
    }
    return suggestions;
  }

  // ── AI Priority Engine (per-task weather cross-reference) ─────────────────

  void _runAiEngine() {
    if (_weatherData == null) return;
    final recs = <AiRecommendation>[];
    final now = DateTime.now();
    final pendingTasks = state.tasks.where((t) => !t.isDone).toList();

    for (final task in pendingTasks) {
      if (task.date != null && task.startTime != null) {
        final taskDateTime = DateTime(task.date!.year, task.date!.month, task.date!.day, task.startTime!.hour, task.startTime!.minute);

        // Find the hourly forecast closest to the task time
        HourlyForecast? matchedForecast;
        for (final h in _weatherData!.hourly) {
          if (h.time.year == taskDateTime.year && h.time.month == taskDateTime.month && h.time.day == taskDateTime.day && h.time.hour == taskDateTime.hour) {
            matchedForecast = h;
            break;
          }
        }

        if (matchedForecast != null) {
          // Rain during task
          if (matchedForecast.precipitationProbability > 60) {
            recs.add(AiRecommendation(
              message: 'Reschedule "${task.title}" - ${matchedForecast.precipitationProbability}% rain probability at that time.',
              urgency: TaskPriority.high,
            ));
          }
          // Storm during task
          if ([95, 96, 99].contains(matchedForecast.weatherCode)) {
            recs.add(AiRecommendation(
              message: 'Cancel or move "${task.title}" indoors - thunderstorm conditions forecasted.',
              urgency: TaskPriority.high,
            ));
          }
          // High wind
          if (matchedForecast.windSpeed > 35) {
            recs.add(AiRecommendation(
              message: 'Consider delaying "${task.title}" - high winds (${matchedForecast.windSpeed.toStringAsFixed(0)} km/h) expected.',
              urgency: TaskPriority.medium,
            ));
          }
          // Good weather
          if (matchedForecast.precipitationProbability < 20 && matchedForecast.weatherCode < 3 && matchedForecast.windSpeed < 20) {
            recs.add(AiRecommendation(
              message: 'Proceed with "${task.title}" as planned - clear weather expected.',
              urgency: TaskPriority.low,
            ));
          }
        } else {
          // Task is beyond forecast range
          if (taskDateTime.isAfter(now)) {
            recs.add(AiRecommendation(
              message: 'No forecast data for "${task.title}" at ${task.startTime!.format(const _DummyContext())}. Check closer to the date.',
              urgency: TaskPriority.low,
            ));
          }
        }
      }

      // Generic priority-based recommendations
      if (task.priority == TaskPriority.high && task.date != null) {
        final isToday = task.date!.year == now.year && task.date!.month == now.month && task.date!.day == now.day;
        if (isToday) {
          recs.add(AiRecommendation(
            message: 'High-priority task "${task.title}" is due today. Focus on completing it.',
            urgency: TaskPriority.high,
          ));
        }
      }
    }

    // Time-based context
    if (now.hour >= 12 && now.hour <= 14) {
      recs.add(const AiRecommendation(message: 'Peak productivity window. Prioritize critical tasks now.', urgency: TaskPriority.low));
    }
    if (now.hour >= 17) {
      recs.add(const AiRecommendation(message: 'Evening approaching. Consider wrapping up pending items.', urgency: TaskPriority.low));
    }

    state = state.copyWith(recommendations: recs);
  }
}

/// Minimal BuildContext stand-in for TimeOfDay.format when no context available.
class _DummyContext implements BuildContext {
  const _DummyContext();
  @override dynamic noSuchMethod(Invocation invocation) => null;
}

final updatesProvider = StateNotifierProvider<UpdatesNotifier, UpdatesState>((ref) {
  return UpdatesNotifier();
});
