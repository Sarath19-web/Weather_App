import '../../../providers/updates_provider.dart';

/// Number of tasks per day above which a date group is collapsed into a card.
const int kGroupThreshold = 3;

/// Sentinel key for tasks that have no scheduled date.
final DateTime kUnscheduledKey = DateTime(0);

/// Groups [tasks] by calendar day (year/month/day).
///
/// Tasks without a date are placed under [kUnscheduledKey].
/// The returned map is insertion-ordered, sorted chronologically
/// with unscheduled tasks last.
Map<DateTime, List<UserTask>> groupTasksByDay(List<UserTask> tasks) {
  final map = <DateTime, List<UserTask>>{};

  for (final task in tasks) {
    final key = task.date != null
        ? DateTime(task.date!.year, task.date!.month, task.date!.day)
        : kUnscheduledKey;
    (map[key] ??= []).add(task);
  }

  final sorted = map.entries.toList()
    ..sort((a, b) {
      if (a.key == kUnscheduledKey) return 1;
      if (b.key == kUnscheduledKey) return -1;
      return a.key.compareTo(b.key);
    });

  return Map.fromEntries(sorted);
}

/// Returns `true` when [tasks] for a day should be collapsed into a group card.
bool shouldGroup(List<UserTask> tasks) => tasks.length > kGroupThreshold;

/// Format a [DateTime] key as a stable string ID for provider tracking.
String dateKey(DateTime date) {
  if (date == kUnscheduledKey) return 'unscheduled';
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
