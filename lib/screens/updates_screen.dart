import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/weather_data.dart';
import '../../providers/updates_provider.dart';
import '../theme/weather_theme_manager.dart';

class UpdatesScreen extends ConsumerStatefulWidget {
  const UpdatesScreen({super.key, required this.weatherData});
  final WeatherData weatherData;

  @override
  ConsumerState<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends ConsumerState<UpdatesScreen>
    with SingleTickerProviderStateMixin {
  final _titleCtrl = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedStart;
  TimeOfDay? _selectedEnd;
  TaskPriority _selectedPriority = TaskPriority.medium;
  late final AnimationController _bgAnimCtrl;

  @override
  void initState() {
    super.initState();
    _bgAnimCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(updatesProvider.notifier).processWeather(widget.weatherData);
    });
  }

  @override
  void didUpdateWidget(covariant UpdatesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.weatherData != oldWidget.weatherData) {
      ref.read(updatesProvider.notifier).processWeather(widget.weatherData);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bgAnimCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(updatesProvider);
    final isDay = DateTime.now().hour > 6 && DateTime.now().hour < 18;
    final theme = WeatherThemeManager.getThemeFromCode(widget.weatherData.current.weatherCode, isDay);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Dynamic Weather Background ─────────────────────────────────
          AnimatedBuilder(
            animation: _bgAnimCtrl,
            builder: (_, __) => CustomPaint(
              painter: _WeatherBackgroundPainter(
                gradients: theme.backgroundGradients,
                phase: _bgAnimCtrl.value,
                weatherCode: widget.weatherData.current.weatherCode,
                isDark: isDark,
              ),
              child: const SizedBox.expand(),
            ),
          ),

          // ── Content ────────────────────────────────────────────────────
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Header
              SliverPadding(
                padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 20, 24, 8),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Updates', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: textColor, letterSpacing: -0.5)),
                      const SizedBox(height: 4),
                      Text(DateFormat('EEEE, d MMMM yyyy').format(now), style: TextStyle(fontSize: 13, color: textColor.withValues(alpha: 0.5), fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),

              // Weather Alerts
              if (state.alerts.isNotEmpty) ...[
                _sectionTitle('WEATHER ALERTS', textColor),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverList(delegate: SliverChildBuilderDelegate(
                    (_, i) => _AlertCard(alert: state.alerts[i], isDark: isDark),
                    childCount: state.alerts.length,
                  )),
                ),
              ],

              // Smart Suggestions
              if (state.suggestions.isNotEmpty) ...[
                _sectionTitle('SMART SUGGESTIONS', textColor),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverList(delegate: SliverChildBuilderDelegate(
                    (_, i) => _SuggestionCard(suggestion: state.suggestions[i], isDark: isDark),
                    childCount: state.suggestions.length,
                  )),
                ),
              ],

              // Task Input
              _sectionTitle('SCHEDULE TASK / MEETING', textColor),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                sliver: SliverToBoxAdapter(child: _buildTaskInput(isDark, textColor, context)),
              ),

              // Task List
              if (state.tasks.isNotEmpty) ...[
                _sectionTitle('YOUR TASKS', textColor),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverList(delegate: SliverChildBuilderDelegate(
                    (_, i) => _TaskCard(
                      task: state.tasks[i],
                      isDark: isDark,
                      onToggle: () => ref.read(updatesProvider.notifier).toggleTask(state.tasks[i].id),
                      onDelete: () => ref.read(updatesProvider.notifier).removeTask(state.tasks[i].id),
                    ),
                    childCount: state.tasks.length,
                  )),
                ),
              ],

              // AI Recommendations
              if (state.recommendations.isNotEmpty) ...[
                _sectionTitle('AI RECOMMENDATIONS', textColor),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                  sliver: SliverList(delegate: SliverChildBuilderDelegate(
                    (_, i) => _RecommendationCard(rec: state.recommendations[i], isDark: isDark),
                    childCount: state.recommendations.length,
                  )),
                ),
              ],

              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
        ],
      ),
    );
  }

  SliverPadding _sectionTitle(String title, Color color) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      sliver: SliverToBoxAdapter(
        child: Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color.withValues(alpha: 0.4), letterSpacing: 1.5)),
      ),
    );
  }

  // ── Task Input with Calendar / Time Pickers ────────────────────────────

  Widget _buildTaskInput(bool isDark, Color textColor, BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              TextField(
                controller: _titleCtrl,
                style: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Meeting or task title...',
                  hintStyle: TextStyle(color: textColor.withValues(alpha: 0.3)),
                  border: InputBorder.none,
                  isDense: true,
                  prefixIcon: Icon(Icons.edit_note_rounded, color: textColor.withValues(alpha: 0.3), size: 20),
                ),
              ),
              Divider(color: textColor.withValues(alpha: 0.08)),
              const SizedBox(height: 8),

              // Date & Time Row
              Row(
                children: [
                  // Date Picker
                  Expanded(
                    child: _PickerButton(
                      icon: Icons.calendar_today_rounded,
                      label: _selectedDate != null ? DateFormat('d MMM yyyy').format(_selectedDate!) : 'Select Date',
                      isDark: isDark,
                      onTap: () => _pickDate(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Start Time
                  Expanded(
                    child: _PickerButton(
                      icon: Icons.access_time_rounded,
                      label: _selectedStart != null ? _selectedStart!.format(context) : 'Start',
                      isDark: isDark,
                      onTap: () => _pickStartTime(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // End Time
                  Expanded(
                    child: _PickerButton(
                      icon: Icons.timer_off_outlined,
                      label: _selectedEnd != null ? _selectedEnd!.format(context) : 'End',
                      isDark: isDark,
                      onTap: () => _pickEndTime(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Priority + Add
              Row(
                children: [
                  // Priority chips
                  ...TaskPriority.values.map((p) {
                    final selected = _selectedPriority == p;
                    final color = p == TaskPriority.high
                        ? const Color(0xFFEF4444)
                        : p == TaskPriority.medium
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF22C55E);
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedPriority = p),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: selected ? color.withValues(alpha: 0.2) : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: selected ? color : textColor.withValues(alpha: 0.15)),
                          ),
                          child: Text(p.name.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: selected ? color : textColor.withValues(alpha: 0.4), letterSpacing: 0.5)),
                        ),
                      ),
                    );
                  }),
                  const Spacer(),
                  // Add button
                  Material(
                    color: Colors.blueAccent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _addTask,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 4),
                            Text('Add', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickStartTime(BuildContext context) async {
    final picked = await showTimePicker(context: context, initialTime: _selectedStart ?? TimeOfDay.now());
    if (picked != null) setState(() => _selectedStart = picked);
  }

  Future<void> _pickEndTime(BuildContext context) async {
    final picked = await showTimePicker(context: context, initialTime: _selectedEnd ?? const TimeOfDay(hour: 17, minute: 0));
    if (picked != null) setState(() => _selectedEnd = picked);
  }

  void _addTask() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;

    ref.read(updatesProvider.notifier).addTask(UserTask(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      priority: _selectedPriority,
      date: _selectedDate,
      startTime: _selectedStart,
      endTime: _selectedEnd,
    ));

    _titleCtrl.clear();
    setState(() {
      _selectedDate = null;
      _selectedStart = null;
      _selectedEnd = null;
      _selectedPriority = TaskPriority.medium;
    });
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DYNAMIC WEATHER BACKGROUND PAINTER
// ═══════════════════════════════════════════════════════════════════════════════

class _WeatherBackgroundPainter extends CustomPainter {
  final List<Color> gradients;
  final double phase;
  final int weatherCode;
  final bool isDark;

  _WeatherBackgroundPainter({required this.gradients, required this.phase, required this.weatherCode, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    // Animated gradient background
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final gradientPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: gradients.length >= 2 ? gradients : [gradients.first, gradients.first.withValues(alpha: 0.5)],
        transform: GradientRotation(phase * math.pi * 0.3),
      ).createShader(rect);
    canvas.drawRect(rect, gradientPaint);

    // Subtle animated overlay circles for atmosphere
    final overlayPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 4; i++) {
      final offset = Offset(
        size.width * (0.2 + 0.6 * math.sin(phase * 2 * math.pi + i * 1.5)),
        size.height * (0.1 + 0.7 * math.cos(phase * 2 * math.pi + i * 2.1)),
      );
      overlayPaint.color = (i % 2 == 0 ? Colors.white : gradients.last).withValues(alpha: 0.04);
      canvas.drawCircle(offset, 120 + 60 * math.sin(phase * 2 * math.pi + i), overlayPaint);
    }

    // Rain streaks for rain weather codes
    if ([51, 53, 55, 61, 63, 65, 80, 81, 82].contains(weatherCode)) {
      final rainPaint = Paint()
        ..color = Colors.lightBlueAccent.withValues(alpha: 0.15)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      final rng = math.Random(42);
      for (int i = 0; i < 40; i++) {
        final x = rng.nextDouble() * size.width;
        final baseY = (rng.nextDouble() + phase * 2) % 1.2 * size.height;
        canvas.drawLine(Offset(x, baseY), Offset(x - 3, baseY + 18), rainPaint);
      }
    }

    // Stars for night
    if (!isDark) return;
    if (weatherCode <= 3) {
      final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.35)..style = PaintingStyle.fill;
      final rng = math.Random(7);
      for (int i = 0; i < 25; i++) {
        final x = rng.nextDouble() * size.width;
        final y = rng.nextDouble() * size.height * 0.4;
        final r = 0.8 + rng.nextDouble() * 1.2;
        final twinkle = 0.5 + 0.5 * math.sin(phase * 2 * math.pi * 3 + i);
        starPaint.color = Colors.white.withValues(alpha: twinkle * 0.4);
        canvas.drawCircle(Offset(x, y), r, starPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_WeatherBackgroundPainter old) => true;
}

// ═══════════════════════════════════════════════════════════════════════════════
// SMALL COMPONENTS
// ═══════════════════════════════════════════════════════════════════════════════

class _PickerButton extends StatelessWidget {
  const _PickerButton({required this.icon, required this.label, required this.isDark, required this.onTap});
  final IconData icon;
  final String label;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isDark ? Colors.white : Colors.black87;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.1)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color.withValues(alpha: 0.5)),
            const SizedBox(width: 6),
            Flexible(child: Text(label, style: TextStyle(fontSize: 11, color: color.withValues(alpha: 0.7), fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

// ── Alert Card ───────────────────────────────────────────────────────────────

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert, required this.isDark});
  final WeatherAlert alert;
  final bool isDark;

  Color _color() => switch (alert.severity) {
    TaskPriority.high => const Color(0xFFEF4444),
    TaskPriority.medium => const Color(0xFFF59E0B),
    TaskPriority.low => const Color(0xFF22C55E),
  };

  @override
  Widget build(BuildContext context) {
    final c = _color();
    return _GlassCard(
      isDark: isDark,
      borderColor: c.withValues(alpha: 0.3),
      bgColor: c.withValues(alpha: 0.08),
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: Icon(Icons.warning_amber_rounded, color: c, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(alert.title, style: TextStyle(fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black87, fontSize: 13)),
              const SizedBox(height: 3),
              Text(alert.message, style: TextStyle(color: (isDark ? Colors.white : Colors.black87).withValues(alpha: 0.6), fontSize: 11)),
            ]),
          ),
          _Badge(priority: alert.severity),
        ],
      ),
    );
  }
}

// ── Suggestion Card ──────────────────────────────────────────────────────────

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.suggestion, required this.isDark});
  final SmartSuggestion suggestion;
  final bool isDark;

  IconData _icon() => switch (suggestion.icon) {
    'home_work' => Icons.home_work_rounded,
    'event_busy' => Icons.event_busy_rounded,
    'wb_sunny' => Icons.wb_sunny_rounded,
    'logout' => Icons.logout_rounded,
    'park' => Icons.park_rounded,
    'water_drop' => Icons.water_drop_rounded,
    _ => Icons.lightbulb_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      isDark: isDark,
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(_icon(), color: Colors.blueAccent, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(suggestion.title, style: TextStyle(fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black87, fontSize: 13)),
              const SizedBox(height: 3),
              Text(suggestion.description, style: TextStyle(color: (isDark ? Colors.white : Colors.black87).withValues(alpha: 0.6), fontSize: 11)),
            ]),
          ),
          _Badge(priority: suggestion.priority),
        ],
      ),
    );
  }
}

// ── Task Card ────────────────────────────────────────────────────────────────

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, required this.isDark, required this.onToggle, required this.onDelete});
  final UserTask task;
  final bool isDark;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    final dateStr = task.date != null ? DateFormat('d MMM').format(task.date!) : '';
    final timeStr = task.startTime != null
        ? (task.endTime != null ? '${task.startTime!.format(context)} - ${task.endTime!.format(context)}' : task.startTime!.format(context))
        : '';
    final subtitle = [dateStr, timeStr].where((s) => s.isNotEmpty).join(' | ');

    return _GlassCard(
      isDark: isDark,
      margin: const EdgeInsets.only(bottom: 8),
      bgColor: task.isDone ? Colors.greenAccent.withValues(alpha: 0.04) : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 22, height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.isDone ? Colors.greenAccent.withValues(alpha: 0.3) : Colors.transparent,
                border: Border.all(color: task.isDone ? Colors.greenAccent : textColor.withValues(alpha: 0.25), width: 2),
              ),
              child: task.isDone ? const Icon(Icons.check, size: 13, color: Colors.greenAccent) : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(task.title, style: TextStyle(
                color: task.isDone ? textColor.withValues(alpha: 0.4) : textColor,
                fontWeight: FontWeight.w600, fontSize: 14,
                decoration: task.isDone ? TextDecoration.lineThrough : null,
              )),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 11)),
              ],
            ]),
          ),
          _Badge(priority: task.priority),
          const SizedBox(width: 8),
          GestureDetector(onTap: onDelete, child: Icon(Icons.close_rounded, size: 15, color: textColor.withValues(alpha: 0.25))),
        ],
      ),
    );
  }
}

// ── AI Recommendation Card ───────────────────────────────────────────────────

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.rec, required this.isDark});
  final AiRecommendation rec;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final urgencyColor = switch (rec.urgency) {
      TaskPriority.high => const Color(0xFFEF4444),
      TaskPriority.medium => const Color(0xFFF59E0B),
      TaskPriority.low => const Color(0xFF22C55E),
    };

    return _GlassCard(
      isDark: isDark,
      margin: const EdgeInsets.only(bottom: 10),
      borderColor: Colors.deepPurpleAccent.withValues(alpha: 0.2),
      bgColor: Colors.deepPurpleAccent.withValues(alpha: 0.06),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.deepPurpleAccent.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.deepPurpleAccent, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(rec.message, style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.85) : Colors.black87, fontSize: 12, fontWeight: FontWeight.w500))),
          const SizedBox(width: 8),
          Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: urgencyColor)),
        ],
      ),
    );
  }
}

// ── Glassmorphism Card ───────────────────────────────────────────────────────

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child, required this.isDark, this.margin, this.bgColor, this.borderColor, this.padding});
  final Widget child;
  final bool isDark;
  final EdgeInsets? margin;
  final Color? bgColor;
  final Color? borderColor;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: padding ?? const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bgColor ?? (isDark ? Colors.white : Colors.black).withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor ?? (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// ── Priority Badge ───────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  const _Badge({required this.priority});
  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (priority) {
      TaskPriority.high => (const Color(0xFFEF4444), 'HIGH'),
      TaskPriority.medium => (const Color(0xFFF59E0B), 'MED'),
      TaskPriority.low => (const Color(0xFF22C55E), 'LOW'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
    );
  }
}
