import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

class WeatherMiniWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  const WeatherMiniWidget({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.isDark = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
        border: Border.all(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: isDark ? Colors.white70 : Colors.blueGrey),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.white60 : Colors.black54),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class HydrationReminderWidget extends StatelessWidget {
  final double temperature;
  final bool isDark;

  const HydrationReminderWidget({super.key, required this.temperature, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [Colors.blue.withValues(alpha: 0.3), Colors.cyan.withValues(alpha: 0.1)],
        ),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.4)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.water_drop, size: 32, color: Colors.cyanAccent),
          const SizedBox(height: 12),
          Text(
            temperature > 25 ? 'High Heat!' : 'Stay Hydrated',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
          ),
          const SizedBox(height: 4),
          Text(
            temperature > 25 ? 'Drink 2L today' : '1.5L daily avg',
            style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black54),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─── Realistic Gyroscope Water Widget ───────────────────────────────────────

class GyroWaterWidget extends StatefulWidget {
  final bool isDark;
  const GyroWaterWidget({super.key, required this.isDark});

  @override
  State<GyroWaterWidget> createState() => _GyroWaterWidgetState();
}

class _GyroWaterWidgetState extends State<GyroWaterWidget>
    with SingleTickerProviderStateMixin {
  double _consumedMl = 0;
  final double _goalMl = 2000;
  double _tiltX = 0;  // accelerometer X axis controls wave offset
  late AnimationController _waveController;
  StreamSubscription<AccelerometerEvent>? _accelSub;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _accelSub = accelerometerEventStream().listen((event) {
      if (mounted) {
        setState(() {
          _tiltX = event.x.clamp(-10, 10); // clamp to safe range
        });
      }
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
    _accelSub?.cancel();
    super.dispose();
  }

  void _addWater() {
    setState(() {
      _consumedMl += 100;
      if (_consumedMl > _goalMl) _consumedMl = _goalMl;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fillRatio = _consumedMl / _goalMl;

    return GestureDetector(
      onTap: _addWater,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: (widget.isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
          border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.4)),
        ),
        clipBehavior: Clip.hardEdge,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Animated wave fill – responds to device tilt
            AnimatedBuilder(
              animation: _waveController,
              builder: (context, _) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: _WavePainter(
                    fillRatio: fillRatio,
                    wavePhase: _waveController.value * 2 * math.pi,
                    tiltX: _tiltX,
                    color: Colors.blueAccent.withValues(alpha: 0.55),
                    secondaryColor: Colors.lightBlueAccent.withValues(alpha: 0.35),
                  ),
                );
              },
            ),
            // Foreground info
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.water_drop, size: 32, color: Colors.blueAccent),
                const SizedBox(height: 8),
                Text(
                  'TAP +100ml',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: widget.isDark ? Colors.white70 : Colors.black54,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_consumedMl.toInt()} ml',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: widget.isDark ? Colors.white : Colors.black87,
                  ),
                ),
                Text(
                  '/ ${_goalMl.toInt()} ml',
                  style: TextStyle(
                    fontSize: 12,
                    color: widget.isDark ? Colors.white60 : Colors.black54,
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

// ─── Custom Wave Painter ────────────────────────────────────────────────────

class _WavePainter extends CustomPainter {
  final double fillRatio;
  final double wavePhase;
  final double tiltX;
  final Color color;
  final Color secondaryColor;

  _WavePainter({
    required this.fillRatio,
    required this.wavePhase,
    required this.tiltX,
    required this.color,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (fillRatio <= 0) return;

    // Base water level (from bottom)
    final baseY = size.height * (1.0 - fillRatio);
    // Tilt offset: tilting phone shifts water left/right
    final tiltOffset = tiltX * 3.0;

    // Draw two overlapping sine waves for texture
    _drawWave(canvas, size, baseY, wavePhase, 8.0, tiltOffset, color);
    _drawWave(canvas, size, baseY, wavePhase + 1.2, 6.0, tiltOffset * 0.7, secondaryColor);
  }

  void _drawWave(Canvas canvas, Size size, double baseY, double phase,
      double amplitude, double offset, Color waveColor) {
    final paint = Paint()
      ..color = waveColor
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);

    for (double x = 0; x <= size.width; x += 2) {
      // Sine wave with tilt-based horizontal shift
      final y = baseY +
          math.sin((x / size.width * 2 * math.pi) + phase + (offset * 0.1)) *
              amplitude +
          (offset * (x / size.width - 0.5) * 2); // tilt slope
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) => true;
}
