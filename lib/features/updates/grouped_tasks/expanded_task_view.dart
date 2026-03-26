import 'package:flutter/material.dart';
import '../../../providers/updates_provider.dart';

/// Full-detail task card used inside an expanded grouped date card.
///
/// Visually similar to the main `_DynamicWeatherTaskCard` but optimised for
/// the in-place expansion context: no screenshot, compact weather stats row.
class ExpandedTaskItem extends StatelessWidget {
  const ExpandedTaskItem({
    super.key,
    required this.task,
    required this.isDark,
    required this.onToggle,
    required this.onDelete,
    this.isSelected = false,
    this.isSelectMode = false,
    this.onTap,
  });

  final UserTask task;
  final bool isDark;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final bool isSelected;
  final bool isSelectMode;
  final VoidCallback? onTap;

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

  @override
  Widget build(BuildContext context) {
    final w = task.weatherData;
    final hasWeather = w != null;

    final gradients = hasWeather
        ? w.gradientColors
        : [const Color(0xFF0F172A), const Color(0xFF1E293B)];
    final textColor = (hasWeather && !w.useWhiteText)
        ? const Color(0xFF1E293B)
        : Colors.white;

    final timeStr = task.startTime != null
        ? (task.endTime != null
            ? '${task.startTime!.format(context)} – ${task.endTime!.format(context)}'
            : task.startTime!.format(context))
        : '';

    return GestureDetector(
      onTap: isSelectMode ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradients,
          ),
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: Colors.blueAccent, width: 2.0)
              : Border.all(color: Colors.white.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: gradients.first.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Done toggle
                  GestureDetector(
                    onTap: onToggle,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: task.isDone
                              ? Colors.white.withValues(alpha: 0.25)
                              : Colors.transparent,
                          border: Border.all(
                            color: task.isDone
                                ? Colors.white
                                : textColor.withValues(alpha: 0.4),
                            width: 1.8,
                          ),
                        ),
                        child: task.isDone
                            ? Icon(Icons.check, size: 12, color: textColor)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Title + time
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                            decoration: task.isDone
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: textColor.withValues(alpha: 0.5),
                          ),
                        ),
                        if (timeStr.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              timeStr,
                              style: TextStyle(
                                fontSize: 11,
                                color: textColor.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),
                  _PriBadge(task.priority),
                  const SizedBox(width: 6),

                  // Delete
                  GestureDetector(
                    onTap: onDelete,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: textColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.close_rounded,
                          size: 12, color: textColor.withValues(alpha: 0.5)),
                    ),
                  ),
                ],
              ),
            ),

            // ── Weather row ──────────────────────────────────────────────────
            if (hasWeather) ...[
              Divider(
                  color: textColor.withValues(alpha: 0.1),
                  height: 18,
                  indent: 14,
                  endIndent: 14),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Row(
                  children: [
                    Icon(_weatherIcon(w.weatherCode),
                        size: 22, color: textColor.withValues(alpha: 0.75)),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${w.temperature.toStringAsFixed(0)}°C',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: textColor,
                              height: 1.0),
                        ),
                        Text(
                          w.condition,
                          style: TextStyle(
                              fontSize: 10.5,
                              color: textColor.withValues(alpha: 0.65)),
                        ),
                      ],
                    ),
                    const Spacer(),
                    _InlineStat(
                        icon: Icons.water_drop_rounded,
                        value: '${w.precipitationProbability}%',
                        textColor: textColor),
                    _InlineStat(
                        icon: Icons.air_rounded,
                        value: '${w.windSpeed.toStringAsFixed(0)} km/h',
                        textColor: textColor),
                    _InlineStat(
                        icon: Icons.opacity_rounded,
                        value: '${w.humidity}%',
                        textColor: textColor),
                  ],
                ),
              ),
            ] else
              const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

// ── helpers ───────────────────────────────────────────────────────────────────

class _PriBadge extends StatelessWidget {
  const _PriBadge(this.priority);
  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    final (c, l) = switch (priority) {
      TaskPriority.high => (const Color(0xFFEF4444), 'HIGH'),
      TaskPriority.medium => (const Color(0xFFF59E0B), 'MED'),
      TaskPriority.low => (const Color(0xFF22C55E), 'LOW'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(5)),
      child: Text(l,
          style: TextStyle(
              color: c,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5)),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat(
      {required this.icon, required this.value, required this.textColor});
  final IconData icon;
  final String value;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor.withValues(alpha: 0.5)),
          const SizedBox(width: 3),
          Text(value,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: textColor.withValues(alpha: 0.78))),
        ],
      ),
    );
  }
}
