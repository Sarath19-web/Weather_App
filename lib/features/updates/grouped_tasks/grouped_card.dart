import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/weather_data.dart';
import '../../../providers/updates_provider.dart';

import 'grouping_logic.dart';
import 'compact_task_item.dart';
import 'expanded_task_view.dart';

// ══════════════════════════════════════════════════════════════════════════════
// RIVERPOD STATE — Expanded group tracking
// ══════════════════════════════════════════════════════════════════════════════

/// Set of date-key strings that are currently in the expanded/full-detail view.
/// Key format: "yyyy-MM-dd" or "unscheduled".
final expandedGroupsProvider =
    StateProvider<Set<String>>((ref) => const {});

// ══════════════════════════════════════════════════════════════════════════════
// TOP-LEVEL WIDGET  (used directly by UpdatesScreen)
// ══════════════════════════════════════════════════════════════════════════════

/// Renders all [tasks] grouped by calendar day.
///
/// Days with **> [kGroupThreshold] tasks** are shown as a collapsible
/// [GroupedDateCard].  Days with fewer tasks show a date header followed by
/// individual [ExpandedTaskItem] cards.
class GroupedDayCards extends ConsumerWidget {
  const GroupedDayCards({
    super.key,
    required this.tasks,
    required this.weatherData,
    required this.selectedIds,
    required this.isSelectMode,
    required this.onToggleTask,
    required this.onDeleteTask,
    required this.onSelectTask,
  });

  final List<UserTask> tasks;
  final WeatherData weatherData;
  final Set<String> selectedIds;
  final bool isSelectMode;
  final void Function(String id) onToggleTask;
  final void Function(String id) onDeleteTask;
  final void Function(String id) onSelectTask;

  bool _isDark(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark ||
      MediaQuery.of(ctx).platformBrightness == Brightness.dark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tasks.isEmpty) return const SizedBox.shrink();

    final grouped = groupTasksByDay(tasks);
    final isDark = _isDark(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in grouped.entries)
          _buildDaySection(context, ref, entry.key, entry.value, isDark),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildDaySection(
    BuildContext context,
    WidgetRef ref,
    DateTime date,
    List<UserTask> dayTasks,
    bool isDark,
  ) {
    final isUnscheduled = date == kUnscheduledKey;
    final label = isUnscheduled
        ? 'Unscheduled'
        : DateFormat('EEE, d MMM yyyy').format(date);
    final key = dateKey(date);

    if (shouldGroup(dayTasks)) {
      // ≥ 4 tasks → grouped card with compact preview + expandable full view
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: GroupedDateCard(
          dateKey: key,
          dateLabel: label,
          tasks: dayTasks,
          selectedIds: selectedIds,
          isSelectMode: isSelectMode,
          isDark: isDark,
          onToggle: onToggleTask,
          onDelete: onDeleteTask,
          onSelect: onSelectTask,
        ),
      );
    } else {
      // ≤ 3 tasks → date section header + individual cards
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DateSectionHeader(label: label, isDark: isDark),
          ...dayTasks.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ExpandedTaskItem(
                key: ValueKey(t.id),
                task: t,
                isDark: isDark,
                onToggle: () => onToggleTask(t.id),
                onDelete: () => onDeleteTask(t.id),
                isSelected: selectedIds.contains(t.id),
                isSelectMode: isSelectMode,
                onTap: () => onSelectTask(t.id),
              ),
            ),
          ),
        ],
      );
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// GROUPED DATE CARD
// ══════════════════════════════════════════════════════════════════════════════

/// A card that shows all tasks for a single day when that day has > 3 tasks.
///
/// **Collapsed** → date header + compact scrollable task strips.
/// **Expanded**  → date header + full-detail [ExpandedTaskItem] cards.
///
/// The expand/collapse state is stored in [expandedGroupsProvider].
class GroupedDateCard extends ConsumerWidget {
  const GroupedDateCard({
    super.key,
    required this.dateKey,
    required this.dateLabel,
    required this.tasks,
    required this.selectedIds,
    required this.isSelectMode,
    required this.isDark,
    required this.onToggle,
    required this.onDelete,
    required this.onSelect,
  });

  final String dateKey;
  final String dateLabel;
  final List<UserTask> tasks;
  final Set<String> selectedIds;
  final bool isSelectMode;
  final bool isDark;
  final void Function(String) onToggle;
  final void Function(String) onDelete;
  final void Function(String) onSelect;

  void _toggleExpanded(WidgetRef ref) {
    final current = Set<String>.from(ref.read(expandedGroupsProvider));
    if (current.contains(dateKey)) {
      current.remove(dateKey);
    } else {
      current.add(dateKey);
    }
    ref.read(expandedGroupsProvider.notifier).state = current;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isExpanded = ref.watch(expandedGroupsProvider).contains(dateKey);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor =
        (isDark ? Colors.white : Colors.black).withValues(alpha: 0.10);
    final doneCount = tasks.where((t) => t.isDone).length;

    return Card(
      elevation: 3,
      color: cardBg,
      shadowColor: Colors.black.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header ──────────────────────────────────────────────────────
          _CardHeader(
            dateLabel: dateLabel,
            totalCount: tasks.length,
            doneCount: doneCount,
            isDark: isDark,
            isExpanded: isExpanded,
            onTap: () => _toggleExpanded(ref),
          ),

          Divider(
            height: 1,
            color: (isDark ? Colors.white : Colors.black)
                .withValues(alpha: 0.07),
          ),

          // ── Animated body ─────────────────────────────────────────────
          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: isExpanded
                  ? _ExpandedBody(
                      key: ValueKey('exp_$dateKey'),
                      tasks: tasks,
                      isDark: isDark,
                      isSelectMode: isSelectMode,
                      selectedIds: selectedIds,
                      onToggle: onToggle,
                      onDelete: onDelete,
                      onSelect: onSelect,
                    )
                  : _CollapsedBody(
                      key: ValueKey('col_$dateKey'),
                      tasks: tasks,
                      isDark: isDark,
                      isSelectMode: isSelectMode,
                      selectedIds: selectedIds,
                      onSelect: onSelect,
                      onExpandTap: () => _toggleExpanded(ref),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// CARD HEADER
// ══════════════════════════════════════════════════════════════════════════════

class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.dateLabel,
    required this.totalCount,
    required this.doneCount,
    required this.isDark,
    required this.isExpanded,
    required this.onTap,
  });

  final String dateLabel;
  final int totalCount;
  final int doneCount;
  final bool isDark;
  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tc = isDark ? Colors.white : const Color(0xFF1E293B);
    final accent = isDark ? Colors.blue[300]! : Colors.blue[600]!;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Row(
          children: [
            // Calendar icon badge
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.calendar_month_rounded,
                  size: 16, color: accent),
            ),
            const SizedBox(width: 12),

            // Date + progress
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateLabel,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: tc,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      // Progress bar
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: totalCount == 0
                                ? 0
                                : doneCount / totalCount,
                            minHeight: 3,
                            backgroundColor: tc.withValues(alpha: 0.1),
                            valueColor:
                                AlwaysStoppedAnimation<Color>(accent),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$doneCount/$totalCount done',
                        style: TextStyle(
                          fontSize: 10,
                          color: tc.withValues(alpha: 0.45),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Meeting count pill
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$totalCount',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ),

            const SizedBox(width: 8),

            // Expand / collapse chevron
            AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 22,
                color: tc.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// COLLAPSED BODY  – compact scrollable list
// ══════════════════════════════════════════════════════════════════════════════

class _CollapsedBody extends StatelessWidget {
  const _CollapsedBody({
    super.key,
    required this.tasks,
    required this.isDark,
    required this.isSelectMode,
    required this.selectedIds,
    required this.onSelect,
    required this.onExpandTap,
  });

  final List<UserTask> tasks;
  final bool isDark;
  final bool isSelectMode;
  final Set<String> selectedIds;
  final void Function(String) onSelect;
  final VoidCallback onExpandTap;

  static const double _rowHeight = 44.0;
  static const double _maxVisible = 3.5; // shows ~3.5 rows → hint that more exist

  @override
  Widget build(BuildContext context) {
    final tc = isDark ? Colors.white : const Color(0xFF1E293B);
    final listHeight = (_rowHeight * _maxVisible).clamp(0.0, _rowHeight * 4.2);
    final dividerColor =
        (isDark ? Colors.white : Colors.black).withValues(alpha: 0.05);
    final borderColor =
        (isDark ? Colors.white : Colors.black).withValues(alpha: 0.09);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: listHeight,
          child: ListView.separated(
            physics: const BouncingScrollPhysics(
                parent: ClampingScrollPhysics()),
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: tasks.length,
            separatorBuilder: (_, __) =>
                Divider(height: 1, color: dividerColor, indent: 14, endIndent: 14),
            itemBuilder: (context, i) {
              final t = tasks[i];
              return CompactTaskItem(
                key: ValueKey(t.id),
                task: t,
                isDark: isDark,
                isSelected: selectedIds.contains(t.id),
                isSelectMode: isSelectMode,
                onTap: isSelectMode ? () => onSelect(t.id) : null,
              );
            },
          ),
        ),

        // ── "Tap to expand" footer ──────────────────────────────────────
        InkWell(
          onTap: onExpandTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : Colors.black)
                  .withValues(alpha: 0.03),
              border: Border(
                top: BorderSide(color: borderColor),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.expand_more_rounded,
                    size: 14, color: tc.withValues(alpha: 0.35)),
                const SizedBox(width: 5),
                Text(
                  'Tap to view full details',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: tc.withValues(alpha: 0.35),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// EXPANDED BODY  – full detail cards
// ══════════════════════════════════════════════════════════════════════════════

class _ExpandedBody extends StatelessWidget {
  const _ExpandedBody({
    super.key,
    required this.tasks,
    required this.isDark,
    required this.isSelectMode,
    required this.selectedIds,
    required this.onToggle,
    required this.onDelete,
    required this.onSelect,
  });

  final List<UserTask> tasks;
  final bool isDark;
  final bool isSelectMode;
  final Set<String> selectedIds;
  final void Function(String) onToggle;
  final void Function(String) onDelete;
  final void Function(String) onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...tasks.map(
            (t) => ExpandedTaskItem(
              key: ValueKey(t.id),
              task: t,
              isDark: isDark,
              onToggle: () => onToggle(t.id),
              onDelete: () => onDelete(t.id),
              isSelected: selectedIds.contains(t.id),
              isSelectMode: isSelectMode,
              onTap: () => onSelect(t.id),
            ),
          ),
          const SizedBox(height: 2),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// DATE SECTION HEADER  (for ungrouped days with ≤3 tasks)
// ══════════════════════════════════════════════════════════════════════════════

class _DateSectionHeader extends StatelessWidget {
  const _DateSectionHeader({required this.label, required this.isDark});
  final String label;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final tc = isDark ? Colors.white : const Color(0xFF1E293B);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: tc.withValues(alpha: 0.35),
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1,
              color: (isDark ? Colors.white : Colors.black)
                  .withValues(alpha: 0.07),
            ),
          ),
        ],
      ),
    );
  }
}
