import 'package:flutter/material.dart';
import '../../../providers/updates_provider.dart';

/// A single slim horizontal row used inside the collapsed grouped card.
///
/// Layout:
///   [●] [10:30 AM] [Title ............] [🌤 28°]
class CompactTaskItem extends StatelessWidget {
  const CompactTaskItem({
    super.key,
    required this.task,
    required this.isDark,
    this.isSelected = false,
    this.isSelectMode = false,
    this.onTap,
  });

  final UserTask task;
  final bool isDark;
  final bool isSelected;
  final bool isSelectMode;
  final VoidCallback? onTap;

  // ── helpers ──────────────────────────────────────────────────────────────

  IconData _weatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny_rounded;
    if (code <= 2) return Icons.wb_cloudy_rounded;
    if (code == 3) return Icons.cloud_rounded;
    if (code <= 48) return Icons.foggy;
    if (code <= 55) return Icons.grain_rounded;
    if (code <= 67) return Icons.water_drop_rounded;
    if (code <= 77) return Icons.ac_unit_rounded;
    return Icons.thunderstorm_rounded;
  }

  Color _priorityColor() => switch (task.priority) {
        TaskPriority.high => const Color(0xFFEF4444),
        TaskPriority.medium => const Color(0xFFF59E0B),
        TaskPriority.low => const Color(0xFF22C55E),
      };

  String _formatTime() {
    final t = task.startTime;
    if (t == null) return '—';
    final h = t.hour;
    final m = t.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h > 12 ? h - 12 : (h == 0 ? 12 : h);
    return '$h12:$m $period';
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final tc = isDark ? Colors.white : const Color(0xFF1E293B);
    final w = task.weatherData;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blueAccent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            // Select checkbox (select mode) or priority dot (normal mode)
            if (isSelectMode)
              _SelectDot(isSelected: isSelected, tc: tc)
            else
              _PriorityDot(color: _priorityColor()),

            const SizedBox(width: 10),

            // Time column – fixed width
            SizedBox(
              width: 62,
              child: Text(
                _formatTime(),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: tc.withValues(alpha: 0.45),
                ),
              ),
            ),

            const SizedBox(width: 8),

            // Task title – flexible
            Expanded(
              child: Text(
                task.title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: tc.withValues(alpha: task.isDone ? 0.4 : 0.88),
                  decoration: task.isDone ? TextDecoration.lineThrough : null,
                  decorationColor: tc.withValues(alpha: 0.4),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),

            const SizedBox(width: 8),

            // Weather badge
            if (w != null)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_weatherIcon(w.weatherCode),
                      size: 13, color: tc.withValues(alpha: 0.55)),
                  const SizedBox(width: 3),
                  Text(
                    '${w.temperature.toStringAsFixed(0)}°',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: tc.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _PriorityDot extends StatelessWidget {
  const _PriorityDot({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

class _SelectDot extends StatelessWidget {
  const _SelectDot({required this.isSelected, required this.tc});
  final bool isSelected;
  final Color tc;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? Colors.blueAccent : Colors.transparent,
          border: Border.all(
            color: isSelected ? Colors.blueAccent : tc.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: isSelected
            ? const Icon(Icons.check, size: 10, color: Colors.white)
            : null,
      );
}
