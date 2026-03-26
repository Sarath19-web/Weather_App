import 'dart:convert';
import 'dart:developer' as dev;

import 'package:flutter/material.dart' show TimeOfDay;

import '../../providers/updates_provider.dart';
import 'secure_storage_service.dart';

/// Persists and retrieves [UserTask] list using [SecureStorageService].
///
/// JSON format stored at [_kTasksKey]:
/// ```json
/// [
///   {
///     "id": "uuid",
///     "title": "Buy groceries",
///     "priority": "medium",
///     "isDone": false,
///     "date": "2026-03-26",          // nullable
///     "startTime": "15:00",           // nullable  HH:mm
///     "endTime": "16:00"              // nullable  HH:mm
///   },
///   ...
/// ]
/// ```
/// `weatherData` is intentionally excluded — it is re-derived from
/// the live forecast on every app launch.
class TaskRepository {
  TaskRepository._();

  static final TaskRepository instance = TaskRepository._();

  static const String _kTasksKey = 'user_tasks_v1';

  final SecureStorageService _storage = SecureStorageService.instance;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Returns the persisted task list.  On any error returns an empty list.
  Future<List<UserTask>> loadTasks() async {
    try {
      final raw = await _storage.read(_kTasksKey);
      if (raw == null || raw.isEmpty) return [];

      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(_taskFromJson)
          .toList();
    } catch (e, st) {
      dev.log('TaskRepository.loadTasks error: $e', stackTrace: st);
      return [];
    }
  }

  /// Persists [tasks].  Weather data is stripped before saving.
  Future<void> saveTasks(List<UserTask> tasks) async {
    try {
      final encoded = jsonEncode(tasks.map(_taskToJson).toList());
      await _storage.write(_kTasksKey, encoded);
    } catch (e, st) {
      dev.log('TaskRepository.saveTasks error: $e', stackTrace: st);
    }
  }

  // ── JSON helpers ───────────────────────────────────────────────────────────

  Map<String, dynamic> _taskToJson(UserTask t) => {
        'id': t.id,
        'title': t.title,
        'priority': t.priority.name,
        'isDone': t.isDone,
        if (t.date != null)
          'date':
              '${t.date!.year.toString().padLeft(4, '0')}-'
              '${t.date!.month.toString().padLeft(2, '0')}-'
              '${t.date!.day.toString().padLeft(2, '0')}',
        if (t.startTime != null)
          'startTime':
              '${t.startTime!.hour.toString().padLeft(2, '0')}:'
              '${t.startTime!.minute.toString().padLeft(2, '0')}',
        if (t.endTime != null)
          'endTime':
              '${t.endTime!.hour.toString().padLeft(2, '0')}:'
              '${t.endTime!.minute.toString().padLeft(2, '0')}',
      };

  UserTask _taskFromJson(Map<String, dynamic> m) {
    final priority = switch (m['priority'] as String? ?? 'medium') {
      'high' => TaskPriority.high,
      'low' => TaskPriority.low,
      _ => TaskPriority.medium,
    };

    DateTime? date;
    if (m['date'] is String) {
      final parts = (m['date'] as String).split('-');
      if (parts.length == 3) {
        date = DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }
    }

    TimeOfDay? startTime;
    if (m['startTime'] is String) {
      final p = (m['startTime'] as String).split(':');
      if (p.length == 2) {
        startTime = TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
      }
    }

    TimeOfDay? endTime;
    if (m['endTime'] is String) {
      final p = (m['endTime'] as String).split(':');
      if (p.length == 2) {
        endTime = TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
      }
    }

    return UserTask(
      id: m['id'] as String,
      title: m['title'] as String,
      priority: priority,
      isDone: m['isDone'] as bool? ?? false,
      date: date,
      startTime: startTime,
      endTime: endTime,
      // weatherData intentionally omitted — re-bound by UpdatesNotifier
    );
  }
}
