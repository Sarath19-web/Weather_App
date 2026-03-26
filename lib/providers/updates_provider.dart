import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/weather_data.dart';
import '../core/storage/task_repository.dart';

// ─── Data Models ─────────────────────────────────────────────────────────────

enum TaskPriority { high, medium, low }

/// Weather snapshot bound to a specific task's scheduled time.
class TaskWeatherData {
  final double temperature;
  final double apparentTemperature;
  final int weatherCode;
  final double windSpeed;
  final int precipitationProbability;
  final int humidity;
  final String condition;

  const TaskWeatherData({
    required this.temperature,
    required this.apparentTemperature,
    required this.weatherCode,
    required this.windSpeed,
    required this.precipitationProbability,
    required this.humidity,
    required this.condition,
  });

  /// Derive the condition label from weather code.
  static String conditionFromCode(int code) {
    if (code == 0) return 'Clear Sky';
    if (code == 1) return 'Mainly Clear';
    if (code == 2) return 'Partly Cloudy';
    if (code == 3) return 'Overcast';
    if (code <= 48) return 'Foggy';
    if (code <= 55) return 'Drizzle';
    if (code <= 67) return 'Rain';
    if (code <= 77) return 'Snow';
    if (code <= 82) return 'Rain Showers';
    if (code <= 86) return 'Snow Showers';
    return 'Thunderstorm';
  }

  /// Gradient colors for this weather condition.
  List<Color> get gradientColors {
    if (weatherCode == 0 || weatherCode == 1) return const [Color(0xFFFF9800), Color(0xFFFFC107), Color(0xFFFFEE58)];
    if (weatherCode == 2) return const [Color(0xFF42A5F5), Color(0xFF64B5F6), Color(0xFF90CAF9)];
    if (weatherCode == 3) return const [Color(0xFF546E7A), Color(0xFF78909C), Color(0xFF90A4AE)];
    if (weatherCode <= 48) return const [Color(0xFF78909C), Color(0xFF90A4AE), Color(0xFFB0BEC5)];
    if (weatherCode <= 57) return const [Color(0xFF5C6BC0), Color(0xFF7986CB), Color(0xFF9FA8DA)];
    if (weatherCode <= 67 || (weatherCode >= 80 && weatherCode <= 82)) return const [Color(0xFF1565C0), Color(0xFF1976D2), Color(0xFF42A5F5)];
    if (weatherCode <= 77 || (weatherCode >= 85 && weatherCode <= 86)) return const [Color(0xFF81D4FA), Color(0xFF4FC3F7), Color(0xFF29B6F6)];
    return const [Color(0xFF311B92), Color(0xFF4527A0), Color(0xFF7C4DFF)]; // thunderstorm
  }

  /// Whether text on this gradient should be white.
  bool get useWhiteText {
    if (weatherCode == 0 || weatherCode == 1) return false; // sunny - dark text
    return true;
  }
}

class UserTask {
  final String id;
  final String title;
  final TaskPriority priority;
  final bool isDone;
  final DateTime? date;
  final TimeOfDay? startTime;
  final TimeOfDay? endTime;
  final TaskWeatherData? weatherData;

  const UserTask({
    required this.id,
    required this.title,
    this.priority = TaskPriority.medium,
    this.isDone = false,
    this.date,
    this.startTime,
    this.endTime,
    this.weatherData,
  });

  UserTask copyWith({bool? isDone, TaskWeatherData? weatherData}) =>
      UserTask(
        id: id, title: title, priority: priority,
        isDone: isDone ?? this.isDone,
        date: date, startTime: startTime, endTime: endTime,
        weatherData: weatherData ?? this.weatherData,
      );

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
  final Set<String> selectedTaskIds;

  const UpdatesState({this.alerts = const [], this.suggestions = const [], this.tasks = const [], this.recommendations = const [], this.selectedTaskIds = const {}});

  UpdatesState copyWith({List<WeatherAlert>? alerts, List<SmartSuggestion>? suggestions, List<UserTask>? tasks, List<AiRecommendation>? recommendations, Set<String>? selectedTaskIds}) =>
      UpdatesState(alerts: alerts ?? this.alerts, suggestions: suggestions ?? this.suggestions, tasks: tasks ?? this.tasks, recommendations: recommendations ?? this.recommendations, selectedTaskIds: selectedTaskIds ?? this.selectedTaskIds);

  bool get isSelectMode => selectedTaskIds.isNotEmpty;
  List<UserTask> get selectedTasks => tasks.where((t) => selectedTaskIds.contains(t.id)).toList();
}

// ─── Notifier ────────────────────────────────────────────────────────────────

class UpdatesNotifier extends StateNotifier<UpdatesState> {
  UpdatesNotifier() : super(const UpdatesState()) {
    _loadPersistedTasks();
  }

  WeatherData? _weatherData;
  Timer? _debounce;

  // ── Persistence ───────────────────────────────────────────────────────────

  Future<void> _loadPersistedTasks() async {
    final tasks = await TaskRepository.instance.loadTasks();
    if (tasks.isNotEmpty) {
      state = state.copyWith(tasks: tasks);
      _bindWeatherToTasks();
    }
  }

  /// Debounced save — coalesces rapid mutations into a single write (300 ms).
  void _scheduleSave() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      TaskRepository.instance.saveTasks(state.tasks);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void processWeather(WeatherData data) {
    _weatherData = data;
    state = state.copyWith(alerts: _generateAlerts(data), suggestions: _generateSuggestions(data));
    _bindWeatherToTasks();
    _runAiEngine();
  }

  void addTask(UserTask task) {
    final updated = [...state.tasks, task];
    updated.sort(_compareByDateTime);
    state = state.copyWith(tasks: updated);
    _bindWeatherToTasks();
    _runAiEngine();
    _scheduleSave();
  }

  /// Sort tasks chronologically: tasks with dates come first sorted by date+time,
  /// tasks without dates go to the end.
  int _compareByDateTime(UserTask a, UserTask b) {
    final aDate = a.date;
    final bDate = b.date;
    if (aDate == null && bDate == null) return 0;
    if (aDate == null) return 1; // no-date tasks go last
    if (bDate == null) return -1;
    final aDT = DateTime(aDate.year, aDate.month, aDate.day, a.startTime?.hour ?? 0, a.startTime?.minute ?? 0);
    final bDT = DateTime(bDate.year, bDate.month, bDate.day, b.startTime?.hour ?? 0, b.startTime?.minute ?? 0);
    return aDT.compareTo(bDT);
  }

  void toggleTask(String id) {
    state = state.copyWith(tasks: state.tasks.map((t) => t.id == id ? t.copyWith(isDone: !t.isDone) : t).toList());
    _scheduleSave();
  }

  void removeTask(String id) {
    state = state.copyWith(
      tasks: state.tasks.where((t) => t.id != id).toList(),
      selectedTaskIds: Set.from(state.selectedTaskIds)..remove(id),
    );
    _runAiEngine();
    _scheduleSave();
  }

  void toggleSelectTask(String id) {
    final updated = Set<String>.from(state.selectedTaskIds);
    if (updated.contains(id)) { updated.remove(id); } else { updated.add(id); }
    state = state.copyWith(selectedTaskIds: updated);
  }

  void clearSelection() {
    state = state.copyWith(selectedTaskIds: {});
  }

  // ── Bind hourly forecast to each task ─────────────────────────────────────

  void _bindWeatherToTasks() {
    if (_weatherData == null) return;

    final updated = <UserTask>[];
    for (final task in state.tasks) {
      if (task.date != null && task.startTime != null) {
        final taskDT = DateTime(task.date!.year, task.date!.month, task.date!.day, task.startTime!.hour, task.startTime!.minute);

        // Find matching hourly forecast
        HourlyForecast? match;
        for (final h in _weatherData!.hourly) {
          if (h.time.year == taskDT.year && h.time.month == taskDT.month && h.time.day == taskDT.day && h.time.hour == taskDT.hour) {
            match = h;
            break;
          }
        }

        if (match != null) {
          updated.add(task.copyWith(
            weatherData: TaskWeatherData(
              temperature: match.temperature,
              apparentTemperature: match.temperature - 2, // approx
              weatherCode: match.weatherCode,
              windSpeed: match.windSpeed,
              precipitationProbability: match.precipitationProbability,
              humidity: _weatherData!.current.humidity, // hourly doesn't have humidity, use current
              condition: TaskWeatherData.conditionFromCode(match.weatherCode),
            ),
          ));
        } else {
          updated.add(task);
        }
      } else {
        // No date/time → use current weather
        final c = _weatherData!.current;
        updated.add(task.copyWith(
          weatherData: TaskWeatherData(
            temperature: c.temperature,
            apparentTemperature: c.apparentTemperature,
            weatherCode: c.weatherCode,
            windSpeed: c.windSpeed,
            precipitationProbability: 0,
            humidity: c.humidity,
            condition: TaskWeatherData.conditionFromCode(c.weatherCode),
          ),
        ));
      }
    }
    state = state.copyWith(tasks: updated);
  }

  // ── Alerts ────────────────────────────────────────────────────────────────

  List<WeatherAlert> _generateAlerts(WeatherData data) {
    final alerts = <WeatherAlert>[];
    final c = data.current;
    if ([95, 96, 99].contains(c.weatherCode)) alerts.add(const WeatherAlert(title: 'Thunderstorm Warning', message: 'Severe thunderstorm detected. Stay indoors.', severity: TaskPriority.high));
    if (data.hourly.take(6).any((h) => h.precipitationProbability > 60)) alerts.add(const WeatherAlert(title: 'Rain Incoming', message: 'Heavy rain expected within the next 2-6 hours.', severity: TaskPriority.medium));
    if (c.windSpeed > 40) alerts.add(WeatherAlert(title: 'High Wind Advisory', message: 'Wind at ${c.windSpeed.toStringAsFixed(0)} km/h.', severity: TaskPriority.high));
    if (c.temperature > 40) alerts.add(const WeatherAlert(title: 'Extreme Heat', message: 'Temperature exceeds 40C.', severity: TaskPriority.high));
    if (c.temperature < 0) alerts.add(const WeatherAlert(title: 'Freezing', message: 'Sub-zero temperatures.', severity: TaskPriority.medium));
    return alerts;
  }

  // ── Smart Suggestions ─────────────────────────────────────────────────────

  List<SmartSuggestion> _generateSuggestions(WeatherData data) {
    final s = <SmartSuggestion>[];
    final c = data.current;
    final h = DateTime.now().hour;
    final commute = (h >= 7 && h <= 10) || (h >= 16 && h <= 19);
    final rain = data.hourly.take(6).any((x) => x.precipitationProbability > 50);
    if (rain && commute) s.add(const SmartSuggestion(title: 'Work From Home', description: 'Rain during commute hours.', icon: 'home_work', priority: TaskPriority.high));
    if ([95, 96, 99].contains(c.weatherCode)) s.add(const SmartSuggestion(title: 'Reschedule Outdoor Meetings', description: 'Thunderstorm conditions.', icon: 'event_busy', priority: TaskPriority.high));
    if (c.temperature > 35) s.add(const SmartSuggestion(title: 'Avoid Outdoor Tasks', description: 'Extreme heat detected.', icon: 'wb_sunny', priority: TaskPriority.medium));
    if (c.windSpeed < 15 && c.cloudCover < 30 && c.temperature > 18 && c.temperature < 32) s.add(const SmartSuggestion(title: 'Great Day for Outdoors', description: 'Clear skies and mild temps.', icon: 'park', priority: TaskPriority.low));
    if (c.humidity > 85) s.add(const SmartSuggestion(title: 'Stay Hydrated', description: 'High humidity.', icon: 'water_drop', priority: TaskPriority.medium));
    return s;
  }

  // ── AI Engine ─────────────────────────────────────────────────────────────

  void _runAiEngine() {
    if (_weatherData == null) return;
    final recs = <AiRecommendation>[];
    final now = DateTime.now();

    for (final task in state.tasks.where((t) => !t.isDone)) {
      if (task.weatherData != null) {
        final w = task.weatherData!;
        if (w.precipitationProbability > 60) recs.add(AiRecommendation(message: 'Reschedule "${task.title}" - ${w.precipitationProbability}% rain probability.', urgency: TaskPriority.high));
        if ([95, 96, 99].contains(w.weatherCode)) recs.add(AiRecommendation(message: 'Cancel or move "${task.title}" indoors - storm expected.', urgency: TaskPriority.high));
        if (w.windSpeed > 35) recs.add(AiRecommendation(message: 'Delay "${task.title}" - high winds (${w.windSpeed.toStringAsFixed(0)} km/h).', urgency: TaskPriority.medium));
        if (w.precipitationProbability < 20 && w.weatherCode < 3 && w.windSpeed < 20) recs.add(AiRecommendation(message: 'Proceed with "${task.title}" - clear weather.', urgency: TaskPriority.low));
      }
      if (task.priority == TaskPriority.high && task.date != null) {
        final isToday = task.date!.year == now.year && task.date!.month == now.month && task.date!.day == now.day;
        if (isToday) recs.add(AiRecommendation(message: 'High-priority: "${task.title}" is due today.', urgency: TaskPriority.high));
      }
    }

    if (now.hour >= 12 && now.hour <= 14) recs.add(const AiRecommendation(message: 'Peak productivity window. Focus on critical tasks.', urgency: TaskPriority.low));
    if (now.hour >= 17) recs.add(const AiRecommendation(message: 'Evening approaching. Wrap up pending items.', urgency: TaskPriority.low));

    state = state.copyWith(recommendations: recs);
  }
}

final updatesProvider = StateNotifierProvider<UpdatesNotifier, UpdatesState>((ref) => UpdatesNotifier());
