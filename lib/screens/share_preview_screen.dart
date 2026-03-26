import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:ui' as ui;

import '../../providers/updates_provider.dart';

class SharePreviewScreen extends StatefulWidget {
  const SharePreviewScreen({super.key, required this.tasks});
  final List<UserTask> tasks;

  @override
  State<SharePreviewScreen> createState() => _SharePreviewScreenState();
}

class _SharePreviewScreenState extends State<SharePreviewScreen> {
  final GlobalKey _repaintKey = GlobalKey();
  bool _sharing = false;

  Future<void> _shareAsImage() async {
    setState(() => _sharing = true);
    try {
      final boundary = _repaintKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData!.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/schedule_share.png');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(
        text: _buildShareText(),
        files: [XFile(file.path)],
      ));
    } catch (_) {}
    if (mounted) setState(() => _sharing = false);
  }

  Future<void> _shareAsText() async {
    await SharePlus.instance.share(ShareParams(text: _buildShareText()));
  }

  String _buildShareText() {
    final sb = StringBuffer();
    sb.writeln("Today's Schedule - ${DateFormat('d MMM yyyy').format(DateTime.now())}");
    sb.writeln('');
    for (final t in widget.tasks) {
      final time = t.startTime != null
          ? (t.endTime != null ? '${_fmt(t.startTime!)} - ${_fmt(t.endTime!)}' : _fmt(t.startTime!))
          : '';
      final weather = t.weatherData != null ? '${t.weatherData!.condition} ${t.weatherData!.temperature.toStringAsFixed(0)}C' : '';
      sb.writeln('${t.title} | $time | $weather');
    }
    return sb.toString();
  }

  String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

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
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.close_rounded, color: Colors.white70), onPressed: () => Navigator.pop(context)),
        title: const Text('Share Preview', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17)),
        centerTitle: true,
        actions: [
          if (_sharing) const Padding(padding: EdgeInsets.all(16), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54))),
        ],
      ),
      body: Column(
        children: [
          // Preview area
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: RepaintBoundary(
                key: _repaintKey,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          gradient: LinearGradient(colors: [Color(0xFF1E293B), Color(0xFF334155)]),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text("Today's Schedule", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                          const SizedBox(height: 4),
                          Text(DateFormat('EEEE, d MMMM yyyy').format(now), style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 12, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          Text('${widget.tasks.length} tasks', style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 11)),
                        ]),
                      ),

                      // Compact task strips
                      ...widget.tasks.map((t) => _CompactTaskStrip(task: t, weatherIcon: t.weatherData != null ? _weatherIcon(t.weatherData!.weatherCode) : Icons.help_outline)),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Share buttons
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(children: [
                Expanded(
                  child: Material(
                    color: Colors.blueAccent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _sharing ? null : _shareAsImage,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.image_rounded, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Text('Share Image', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                        ]),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _shareAsText,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.text_snippet_rounded, color: Colors.white70, size: 18),
                          SizedBox(width: 8),
                          Text('Share Text', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 14)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Compact Task Strip ──────────────────────────────────────────────────────

class _CompactTaskStrip extends StatelessWidget {
  const _CompactTaskStrip({required this.task, required this.weatherIcon});
  final UserTask task;
  final IconData weatherIcon;

  @override
  Widget build(BuildContext context) {
    final w = task.weatherData;
    final gradients = w?.gradientColors ?? [const Color(0xFF334155), const Color(0xFF475569)];
    final whiteText = w != null ? !w.useWhiteText : true;
    final tc = whiteText ? const Color(0xFF1E293B) : Colors.white;

    final timeStr = task.startTime != null
        ? (task.endTime != null ? '${_fmt(task.startTime!)} - ${_fmt(task.endTime!)}' : _fmt(task.startTime!))
        : '';

    return Container(
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradients),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // Title + Time
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(task.title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tc), overflow: TextOverflow.ellipsis),
              if (timeStr.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(timeStr, style: TextStyle(fontSize: 10, color: tc.withValues(alpha: 0.6), fontWeight: FontWeight.w600)),
                ),
            ]),
          ),
          const SizedBox(width: 8),
          // Weather summary
          if (w != null) ...[
            Icon(weatherIcon, size: 16, color: tc.withValues(alpha: 0.6)),
            const SizedBox(width: 4),
            Text('${w.temperature.toStringAsFixed(0)}°', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: tc)),
            const SizedBox(width: 6),
            Text(w.condition, style: TextStyle(fontSize: 10, color: tc.withValues(alpha: 0.55), fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }

  String _fmt(TimeOfDay t) => '${t.hour > 12 ? t.hour - 12 : t.hour}:${t.minute.toString().padLeft(2, '0')} ${t.hour >= 12 ? 'PM' : 'AM'}';
}
