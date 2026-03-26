import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import 'share_preview_screen.dart';

import '../../models/weather_data.dart';
import '../../providers/updates_provider.dart';
import '../theme/weather_theme_manager.dart';
import '../features/updates/grouped_tasks/grouped_card.dart';

class UpdatesScreen extends ConsumerStatefulWidget {
  const UpdatesScreen({super.key, required this.weatherData});
  final WeatherData weatherData;

  @override
  ConsumerState<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends ConsumerState<UpdatesScreen> with SingleTickerProviderStateMixin {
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
          // Dynamic Background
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

          // Content
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Header
              SliverPadding(
                padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 20, 24, 8),
                sliver: SliverToBoxAdapter(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Updates', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: textColor, letterSpacing: -0.5)),
                    const SizedBox(height: 4),
                    Text(DateFormat('EEEE, d MMMM yyyy').format(now), style: TextStyle(fontSize: 13, color: textColor.withValues(alpha: 0.5), fontWeight: FontWeight.w500)),
                  ]),
                ),
              ),

              // Weather Alerts
              if (state.alerts.isNotEmpty) ...[
                _sectionTitle('WEATHER ALERTS', textColor),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverList(delegate: SliverChildBuilderDelegate((_, i) => _AlertCard(alert: state.alerts[i], isDark: isDark), childCount: state.alerts.length)),
                ),
              ],

              // Smart Suggestions
              if (state.suggestions.isNotEmpty) ...[
                _sectionTitle('SMART SUGGESTIONS', textColor),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverList(delegate: SliverChildBuilderDelegate((_, i) => _SuggestionCard(suggestion: state.suggestions[i], isDark: isDark), childCount: state.suggestions.length)),
                ),
              ],

              // Task Input
              _sectionTitle('SCHEDULE TASK / MEETING', textColor),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                sliver: SliverToBoxAdapter(child: _buildTaskInput(isDark, textColor, context)),
              ),

              // ── Grouped Date Cards ─────────────────────────────────────
              if (state.tasks.isNotEmpty) ...[
                // Header with Select / Share
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  sliver: SliverToBoxAdapter(
                    child: Row(children: [
                      Text(state.isSelectMode ? '${state.selectedTaskIds.length} SELECTED' : 'YOUR TASKS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: textColor.withValues(alpha: 0.4), letterSpacing: 1.5)),
                      const Spacer(),
                      if (!state.isSelectMode)
                        GestureDetector(
                          onTap: () { if (state.tasks.isNotEmpty) ref.read(updatesProvider.notifier).toggleSelectTask(state.tasks.first.id); },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1))),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.checklist_rounded, size: 14, color: textColor.withValues(alpha: 0.5)), const SizedBox(width: 4), Text('Select', style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 11, fontWeight: FontWeight.w700))]),
                          ),
                        ),
                      if (state.isSelectMode) ...[
                        GestureDetector(onTap: () => ref.read(updatesProvider.notifier).clearSelection(), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Text('Cancel', style: TextStyle(color: textColor.withValues(alpha: 0.6), fontSize: 11, fontWeight: FontWeight.w600)))),
                        const SizedBox(width: 8),
                        Material(color: Colors.blueAccent, borderRadius: BorderRadius.circular(12), child: InkWell(borderRadius: BorderRadius.circular(12), onTap: () { final s = state.selectedTasks; if (s.isEmpty) return; Navigator.push(context, MaterialPageRoute(builder: (_) => SharePreviewScreen(tasks: s))); }, child: const Padding(padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.share_rounded, color: Colors.white, size: 14), SizedBox(width: 4), Text('Preview & Share', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11))])))),
                      ],
                    ]),
                  ),
                ),
                // Grouped day cards
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverToBoxAdapter(
                    child: GroupedDayCards(
                      tasks: state.tasks,
                      weatherData: widget.weatherData,
                      selectedIds: state.selectedTaskIds,
                      isSelectMode: state.isSelectMode,
                      onToggleTask: (id) => ref.read(updatesProvider.notifier).toggleTask(id),
                      onDeleteTask: (id) => ref.read(updatesProvider.notifier).removeTask(id),
                      onSelectTask: (id) => ref.read(updatesProvider.notifier).toggleSelectTask(id),
                    ),
                  ),
                ),
              ],

              // AI Recommendations
              if (state.recommendations.isNotEmpty) ...[
                _sectionTitle('AI RECOMMENDATIONS', textColor),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                  sliver: SliverList(delegate: SliverChildBuilderDelegate((_, i) => _RecommendationCard(rec: state.recommendations[i], isDark: isDark), childCount: state.recommendations.length)),
                ),
              ],

              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
        ],
      ),
    );
  }

  SliverPadding _sectionTitle(String title, Color color) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
    sliver: SliverToBoxAdapter(child: Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color.withValues(alpha: 0.4), letterSpacing: 1.5))),
  );

  // ── Task Input ─────────────────────────────────────────────────────────────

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
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: _titleCtrl,
              style: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Meeting or task title...',
                hintStyle: TextStyle(color: textColor.withValues(alpha: 0.3)),
                border: InputBorder.none, isDense: true,
                prefixIcon: Icon(Icons.edit_note_rounded, color: textColor.withValues(alpha: 0.3), size: 20),
              ),
            ),
            Divider(color: textColor.withValues(alpha: 0.08)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _PickerButton(icon: Icons.calendar_today_rounded, label: _selectedDate != null ? DateFormat('d MMM yyyy').format(_selectedDate!) : 'Select Date', isDark: isDark, onTap: () => _pickDate(context))),
              const SizedBox(width: 8),
              Expanded(child: _PickerButton(icon: Icons.access_time_rounded, label: _selectedStart != null ? _selectedStart!.format(context) : 'Start', isDark: isDark, onTap: () => _pickStartTime(context))),
              const SizedBox(width: 8),
              Expanded(child: _PickerButton(icon: Icons.timer_off_outlined, label: _selectedEnd != null ? _selectedEnd!.format(context) : 'End', isDark: isDark, onTap: () => _pickEndTime(context))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              ...TaskPriority.values.map((p) {
                final sel = _selectedPriority == p;
                final c = p == TaskPriority.high ? const Color(0xFFEF4444) : p == TaskPriority.medium ? const Color(0xFFF59E0B) : const Color(0xFF22C55E);
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedPriority = p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: sel ? c.withValues(alpha: 0.2) : Colors.transparent, borderRadius: BorderRadius.circular(8), border: Border.all(color: sel ? c : textColor.withValues(alpha: 0.15))),
                      child: Text(p.name.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: sel ? c : textColor.withValues(alpha: 0.4), letterSpacing: 0.5)),
                    ),
                  ),
                );
              }),
              const Spacer(),
              Material(
                color: Colors.blueAccent,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14), onTap: _addTask,
                  child: const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add_rounded, color: Colors.white, size: 18), SizedBox(width: 4), Text('Add', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))])),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(context: context, initialDate: _selectedDate ?? DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 365)));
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
      title: title, priority: _selectedPriority,
      date: _selectedDate, startTime: _selectedStart, endTime: _selectedEnd,
    ));
    _titleCtrl.clear();
    setState(() { _selectedDate = null; _selectedStart = null; _selectedEnd = null; _selectedPriority = TaskPriority.medium; });
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DYNAMIC WEATHER TASK CARD (the main deliverable)
// ═══════════════════════════════════════════════════════════════════════════════

class _DynamicWeatherTaskCard extends StatefulWidget {
  const _DynamicWeatherTaskCard({required this.task, required this.location, required this.onToggle, required this.onDelete, this.isSelected = false, this.isSelectMode = false, this.onLongPress, this.onTapInSelectMode});
  final UserTask task;
  final WeatherData location;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final bool isSelected;
  final bool isSelectMode;
  final VoidCallback? onLongPress;
  final VoidCallback? onTapInSelectMode;

  @override
  State<_DynamicWeatherTaskCard> createState() => _DynamicWeatherTaskCardState();
}

class _DynamicWeatherTaskCardState extends State<_DynamicWeatherTaskCard> {
  final ScreenshotController _ssCtrl = ScreenshotController();

  Future<void> _shareCard() async {
    final t = widget.task;
    final w = t.weatherData;
    final Uint8List? img = await _ssCtrl.capture(pixelRatio: 3.0);

    // Build share text
    final sb = StringBuffer();
    sb.writeln('Meeting: ${t.title}');
    if (t.date != null) sb.writeln('Date: ${DateFormat('d MMM yyyy').format(t.date!)}');
    if (t.startTime != null) {
      final start = '${t.startTime!.hour.toString().padLeft(2, '0')}:${t.startTime!.minute.toString().padLeft(2, '0')}';
      final end = t.endTime != null ? ' - ${t.endTime!.hour.toString().padLeft(2, '0')}:${t.endTime!.minute.toString().padLeft(2, '0')}' : '';
      sb.writeln('Time: $start$end');
    }
    if (w != null) {
      sb.writeln('');
      sb.writeln('Weather Forecast:');
      sb.writeln('Temperature: ${w.temperature.toStringAsFixed(0)}C');
      sb.writeln('Condition: ${w.condition}');
      sb.writeln('Rain: ${w.precipitationProbability}%');
      sb.writeln('Wind: ${w.windSpeed.toStringAsFixed(0)} km/h');
      sb.writeln('Humidity: ${w.humidity}%');
      sb.writeln('');
      final safe = w.precipitationProbability < 30 && w.weatherCode < 50;
      sb.writeln('Suggested Action: ${safe ? "Safe to proceed" : "Consider rescheduling"}');
    }

    if (img != null) {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/task_weather_${t.id}.png');
      await file.writeAsBytes(img);
      await SharePlus.instance.share(ShareParams(text: sb.toString(), files: [XFile(file.path)]));
    } else {
      await SharePlus.instance.share(ShareParams(text: sb.toString()));
    }
  }

  IconData _weatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny_rounded;
    if (code <= 2) return Icons.wb_cloudy_rounded;
    if (code == 3) return Icons.cloud_rounded;
    if (code <= 48) return Icons.foggy;
    if (code <= 55) return Icons.grain_rounded;
    if (code <= 67) return Icons.water_drop_rounded;
    if (code <= 77) return Icons.ac_unit_rounded;
    if (code <= 82) return Icons.thunderstorm_rounded;
    return Icons.thunderstorm_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final w = task.weatherData;
    final hasWeather = w != null;

    // Dynamic gradient from weather
    final gradients = hasWeather ? w.gradientColors : [const Color(0xFF0F172A), const Color(0xFF1E293B), const Color(0xFF334155)];
    final whiteText = hasWeather ? !w.useWhiteText : true;
    final textColor = whiteText ? const Color(0xFF1E293B) : Colors.white;

    final dateStr = task.date != null ? DateFormat('d MMM yyyy').format(task.date!) : '';
    final timeStr = task.startTime != null
        ? (task.endTime != null ? '${task.startTime!.format(context)} - ${task.endTime!.format(context)}' : task.startTime!.format(context))
        : '';

    return GestureDetector(
      onLongPress: widget.onLongPress,
      onTap: widget.isSelectMode ? widget.onTapInSelectMode : null,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Screenshot(
          controller: _ssCtrl,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gradients),
              borderRadius: BorderRadius.circular(24),
              border: widget.isSelected ? Border.all(color: Colors.blueAccent, width: 2.5) : null,
              boxShadow: [BoxShadow(color: gradients.first.withValues(alpha: widget.isSelected ? 0.5 : 0.35), blurRadius: 20, offset: const Offset(0, 10))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top: Task info + actions ─────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 14, 0),
                child: Row(
                  children: [
                    // Checkbox
                    GestureDetector(
                      onTap: widget.onToggle,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 22, height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: task.isDone ? Colors.white.withValues(alpha: 0.3) : Colors.transparent,
                          border: Border.all(color: task.isDone ? Colors.white : textColor.withValues(alpha: 0.4), width: 2),
                        ),
                        child: task.isDone ? Icon(Icons.check, size: 13, color: textColor) : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Title + time
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(task.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textColor, decoration: task.isDone ? TextDecoration.lineThrough : null)),
                        if (dateStr.isNotEmpty || timeStr.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text([dateStr, timeStr].where((s) => s.isNotEmpty).join(' | '), style: TextStyle(fontSize: 12, color: textColor.withValues(alpha: 0.6))),
                          ),
                      ]),
                    ),
                    // Priority badge
                    _Badge(priority: task.priority),
                    const SizedBox(width: 6),
                    // Share button
                    GestureDetector(
                      onTap: _shareCard,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: textColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                        child: Icon(Icons.share_rounded, size: 14, color: textColor.withValues(alpha: 0.6)),
                      ),
                    ),
                    const SizedBox(width: 4),
                    // Delete
                    GestureDetector(
                      onTap: widget.onDelete,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: textColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                        child: Icon(Icons.close_rounded, size: 14, color: textColor.withValues(alpha: 0.5)),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Weather details section ─────────────────────────────────
              if (hasWeather) ...[
                Divider(color: textColor.withValues(alpha: 0.1), height: 24, indent: 20, endIndent: 20),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  child: Row(
                    children: [
                      Icon(_weatherIcon(w.weatherCode), size: 20, color: textColor.withValues(alpha: 0.7)),
                      const SizedBox(width: 8),
                      Text('Weather at that time', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: textColor.withValues(alpha: 0.5), letterSpacing: 0.5)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Big temperature
                      Text('${w.temperature.toStringAsFixed(0)}°C', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: textColor, height: 1.0, letterSpacing: -1)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(w.condition, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor.withValues(alpha: 0.7))),
                          Text('Feels like ${w.apparentTemperature.toStringAsFixed(0)}°C', style: TextStyle(fontSize: 11, color: textColor.withValues(alpha: 0.5))),
                        ]),
                      ),
                      Icon(_weatherIcon(w.weatherCode), size: 38, color: textColor.withValues(alpha: 0.25)),
                    ],
                  ),
                ),
                // Stats row
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Row(
                    children: [
                      _WeatherStat(icon: Icons.water_drop_rounded, label: 'Rain', value: '${w.precipitationProbability}%', textColor: textColor),
                      _WeatherStat(icon: Icons.air_rounded, label: 'Wind', value: '${w.windSpeed.toStringAsFixed(0)} km/h', textColor: textColor),
                      _WeatherStat(icon: Icons.opacity_rounded, label: 'Humidity', value: '${w.humidity}%', textColor: textColor),
                    ],
                  ),
                ),
              ] else
                const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _WeatherStat extends StatelessWidget {
  const _WeatherStat({required this.icon, required this.label, required this.value, required this.textColor});
  final IconData icon;
  final String label;
  final String value;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: textColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(children: [
          Icon(icon, size: 16, color: textColor.withValues(alpha: 0.5)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: textColor.withValues(alpha: 0.45))),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: textColor)),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// BACKGROUND / SUPPORTING WIDGETS (unchanged logic)
// ═══════════════════════════════════════════════════════════════════════════════

class _WeatherBackgroundPainter extends CustomPainter {
  final List<Color> gradients;
  final double phase;
  final int weatherCode;
  final bool isDark;
  _WeatherBackgroundPainter({required this.gradients, required this.phase, required this.weatherCode, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(rect, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gradients.length >= 2 ? gradients : [gradients.first, gradients.first.withValues(alpha: 0.5)], transform: GradientRotation(phase * math.pi * 0.3)).createShader(rect));
    final op = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 4; i++) {
      op.color = (i % 2 == 0 ? Colors.white : gradients.last).withValues(alpha: 0.04);
      canvas.drawCircle(Offset(size.width * (0.2 + 0.6 * math.sin(phase * 2 * math.pi + i * 1.5)), size.height * (0.1 + 0.7 * math.cos(phase * 2 * math.pi + i * 2.1))), 120 + 60 * math.sin(phase * 2 * math.pi + i), op);
    }
    if ([51, 53, 55, 61, 63, 65, 80, 81, 82].contains(weatherCode)) {
      final rp = Paint()..color = Colors.lightBlueAccent.withValues(alpha: 0.15)..strokeWidth = 1.2..strokeCap = StrokeCap.round;
      final rng = math.Random(42);
      for (int i = 0; i < 40; i++) { final x = rng.nextDouble() * size.width; final y = (rng.nextDouble() + phase * 2) % 1.2 * size.height; canvas.drawLine(Offset(x, y), Offset(x - 3, y + 18), rp); }
    }
    if (isDark && weatherCode <= 3) {
      final sp = Paint()..style = PaintingStyle.fill;
      final rng = math.Random(7);
      for (int i = 0; i < 25; i++) { final tw = 0.5 + 0.5 * math.sin(phase * 2 * math.pi * 3 + i); sp.color = Colors.white.withValues(alpha: tw * 0.4); canvas.drawCircle(Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height * 0.4), 0.8 + rng.nextDouble() * 1.2, sp); }
    }
  }

  @override
  bool shouldRepaint(_WeatherBackgroundPainter old) => true;
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({required this.icon, required this.label, required this.isDark, required this.onTap});
  final IconData icon; final String label; final bool isDark; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = isDark ? Colors.white : Colors.black87;
    return GestureDetector(onTap: onTap, child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withValues(alpha: 0.1))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 14, color: c.withValues(alpha: 0.5)), const SizedBox(width: 6), Flexible(child: Text(label, style: TextStyle(fontSize: 11, color: c.withValues(alpha: 0.7), fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis))]),
    ));
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert, required this.isDark});
  final WeatherAlert alert; final bool isDark;
  Color _c() => switch (alert.severity) { TaskPriority.high => const Color(0xFFEF4444), TaskPriority.medium => const Color(0xFFF59E0B), TaskPriority.low => const Color(0xFF22C55E) };
  @override
  Widget build(BuildContext context) {
    final c = _c();
    return _GlassCard(isDark: isDark, borderColor: c.withValues(alpha: 0.3), bgColor: c.withValues(alpha: 0.08), margin: const EdgeInsets.only(bottom: 10), child: Row(children: [
      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: c.withValues(alpha: 0.2), shape: BoxShape.circle), child: Icon(Icons.warning_amber_rounded, color: c, size: 18)),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(alert.title, style: TextStyle(fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black87, fontSize: 13)), const SizedBox(height: 3), Text(alert.message, style: TextStyle(color: (isDark ? Colors.white : Colors.black87).withValues(alpha: 0.6), fontSize: 11))])),
      _Badge(priority: alert.severity),
    ]));
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.suggestion, required this.isDark});
  final SmartSuggestion suggestion; final bool isDark;
  IconData _icon() => switch (suggestion.icon) { 'home_work' => Icons.home_work_rounded, 'event_busy' => Icons.event_busy_rounded, 'wb_sunny' => Icons.wb_sunny_rounded, 'logout' => Icons.logout_rounded, 'park' => Icons.park_rounded, 'water_drop' => Icons.water_drop_rounded, _ => Icons.lightbulb_outline_rounded };
  @override
  Widget build(BuildContext context) {
    return _GlassCard(isDark: isDark, margin: const EdgeInsets.only(bottom: 10), child: Row(children: [
      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.15), shape: BoxShape.circle), child: Icon(_icon(), color: Colors.blueAccent, size: 18)),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(suggestion.title, style: TextStyle(fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black87, fontSize: 13)), const SizedBox(height: 3), Text(suggestion.description, style: TextStyle(color: (isDark ? Colors.white : Colors.black87).withValues(alpha: 0.6), fontSize: 11))])),
      _Badge(priority: suggestion.priority),
    ]));
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.rec, required this.isDark});
  final AiRecommendation rec; final bool isDark;
  @override
  Widget build(BuildContext context) {
    final uc = switch (rec.urgency) { TaskPriority.high => const Color(0xFFEF4444), TaskPriority.medium => const Color(0xFFF59E0B), TaskPriority.low => const Color(0xFF22C55E) };
    return _GlassCard(isDark: isDark, margin: const EdgeInsets.only(bottom: 10), borderColor: Colors.deepPurpleAccent.withValues(alpha: 0.2), bgColor: Colors.deepPurpleAccent.withValues(alpha: 0.06), child: Row(children: [
      Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.deepPurpleAccent.withValues(alpha: 0.15), shape: BoxShape.circle), child: const Icon(Icons.auto_awesome_rounded, color: Colors.deepPurpleAccent, size: 16)),
      const SizedBox(width: 12),
      Expanded(child: Text(rec.message, style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.85) : Colors.black87, fontSize: 12, fontWeight: FontWeight.w500))),
      const SizedBox(width: 8),
      Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: uc)),
    ]));
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child, required this.isDark, this.margin, this.bgColor, this.borderColor});
  final Widget child; final bool isDark; final EdgeInsets? margin; final Color? bgColor; final Color? borderColor;
  @override
  Widget build(BuildContext context) {
    return Padding(padding: margin ?? EdgeInsets.zero, child: ClipRRect(borderRadius: BorderRadius.circular(20), child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: bgColor ?? (isDark ? Colors.white : Colors.black).withValues(alpha: 0.07), borderRadius: BorderRadius.circular(20), border: Border.all(color: borderColor ?? (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1))), child: child),
    )));
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.priority});
  final TaskPriority priority;
  @override
  Widget build(BuildContext context) {
    final (c, l) = switch (priority) { TaskPriority.high => (const Color(0xFFEF4444), 'HIGH'), TaskPriority.medium => (const Color(0xFFF59E0B), 'MED'), TaskPriority.low => (const Color(0xFF22C55E), 'LOW') };
    return Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: c.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)), child: Text(l, style: TextStyle(color: c, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.5)));
  }
}
