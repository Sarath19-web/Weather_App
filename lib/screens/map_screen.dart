import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../models/weather_data.dart';
import '../../models/location_data.dart';
import '../../theme/weather_theme_manager.dart';
import '../../providers/map_layer_provider.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, required this.weatherData, required this.locationData});

  final WeatherData weatherData;
  final LocationData locationData;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  bool _isPanelOpen = false;

  IconData _weatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny_rounded;
    if (code <= 2) return Icons.wb_cloudy_rounded;
    if (code == 3) return Icons.cloud_rounded;
    if (code <= 48) return Icons.foggy;
    if (code <= 55) return Icons.grain_rounded;
    if (code <= 67) return Icons.water_drop_rounded;
    if (code <= 77) return Icons.ac_unit_rounded;
    if (code <= 82) return Icons.thunderstorm_rounded;
    if (code <= 86) return Icons.ac_unit_rounded;
    return Icons.thunderstorm_rounded;
  }

  String _weatherLabel(int code) {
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

  String _getBaseMapUrl(BaseMapType type) {
    switch (type) {
      case BaseMapType.satellite:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
      case BaseMapType.street:
        return 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png';
      case BaseMapType.normal:
        return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = LatLng(widget.locationData.latitude, widget.locationData.longitude);
    final isDay = DateTime.now().hour > 6 && DateTime.now().hour < 18;
    final theme = WeatherThemeManager.getThemeFromCode(
        widget.weatherData.current.weatherCode, isDay);
    final isDark = theme.brightness == Brightness.dark;
    final layerState = ref.watch(mapLayerProvider);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Base Map ────────────────────────────────────────────────────
          FlutterMap(
            options: MapOptions(initialCenter: location, initialZoom: 12.0),
            children: [
              TileLayer(
                urlTemplate: _getBaseMapUrl(layerState.baseMap),
                userAgentPackageName: 'com.weather.weather_app',
                tileBuilder: (isDark && layerState.baseMap == BaseMapType.normal)
                    ? _darkModeTileBuilder
                    : null,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: location,
                    width: 80,
                    height: 80,
                    child: _AnimatedPulseMarker(
                        color: isDark ? Colors.blue[300]! : Colors.blue[600]!),
                  ),
                ],
              ),
            ],
          ),

          // ── Weather Overlays ─────────────────────────────────────────────
          if (layerState.activeOverlays.contains('temperature'))
            Positioned.fill(
              child: _TemperatureHeatmapOverlay(
                temperature: widget.weatherData.current.temperature,
              ),
            ),

          if (layerState.activeOverlays.contains('rain'))
            Positioned.fill(
              child: _RainOverlay(
                windDirection: widget.weatherData.current.windDirection,
                weatherCode: widget.weatherData.current.weatherCode,
              ),
            ),

          if (layerState.activeOverlays.contains('wind'))
            Positioned.fill(
              child: _WindStreamlineOverlay(
                windSpeed: widget.weatherData.current.windSpeed,
                windDirection: widget.weatherData.current.windDirection,
                isDark: isDark,
              ),
            ),

          if (layerState.activeOverlays.contains('clouds'))
            Positioned.fill(
              child: _CloudOverlay(cloudCover: widget.weatherData.current.cloudCover),
            ),

          if (layerState.activeOverlays.contains('pressure'))
            Positioned.fill(
              child: _PressureOverlay(isDark: isDark),
            ),

          if (layerState.activeOverlays.contains('aqi'))
            const Positioned.fill(
              child: _AQIOverlay(),
            ),

          // ── Info card ────────────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 20,
            left: 24,
            right: 24,
            child: _buildMainInfoCard(isDark),
          ),

          // ── Layer panel ──────────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 130,
            right: 24,
            child: _buildLayerControlPanel(isDark, layerState),
          ),
        ],
      ),
    );
  }

  // ── Main info card ─────────────────────────────────────────────────────────

  Widget _buildMainInfoCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF1E293B) : Colors.white)
            .withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 24,
              offset: const Offset(0, 8)),
        ],
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (isDark ? Colors.blue[600]! : Colors.blue[100]!)
                  .withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _weatherIcon(widget.weatherData.current.weatherCode),
              size: 32,
              color: isDark ? Colors.blue[200] : Colors.blue[600],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.locationData.address ?? 'Current Location',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF1E293B),
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.air,
                        size: 12,
                        color: (isDark ? Colors.white : const Color(0xFF1E293B))
                            .withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.weatherData.current.windSpeed.toStringAsFixed(1)} km/h  '
                      '${_weatherLabel(widget.weatherData.current.weatherCode)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: (isDark
                                    ? Colors.white
                                    : const Color(0xFF1E293B))
                                .withValues(alpha: 0.6),
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '${widget.weatherData.current.temperature.toStringAsFixed(0)}°',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
          ),
        ],
      ),
    );
  }

  // ── Layer control panel ────────────────────────────────────────────────────

  Widget _buildLayerControlPanel(bool isDark, MapLayerState layerState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FloatingActionButton(
          heroTag: 'map_layers_fab',
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          onPressed: () => setState(() => _isPanelOpen = !_isPanelOpen),
          child: Icon(Icons.layers_rounded,
              color: isDark ? Colors.white : const Color(0xFF1E293B)),
        ),
        if (_isPanelOpen)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutExpo,
            margin: const EdgeInsets.only(top: 16),
            width: 260,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: (isDark ? const Color(0xFF1E293B) : Colors.white)
                  .withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 8)),
              ],
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Base map selector
                Text('Base Map',
                    style: TextStyle(
                        color:
                            isDark ? Colors.white : const Color(0xFF1E293B),
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: BaseMapType.values.map((type) {
                    final selected = layerState.baseMap == type;
                    return ChoiceChip(
                      label: Text(type.name.capitalize()),
                      selected: selected,
                      onSelected: (v) {
                        if (v) {
                          ref.read(mapLayerProvider.notifier).setBaseMap(type);
                        }
                      },
                      selectedColor: Colors.blue.withValues(alpha: 0.2),
                      backgroundColor: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.05),
                      labelStyle: TextStyle(
                          color: selected
                              ? Colors.blue
                              : (isDark ? Colors.white70 : Colors.black87),
                          fontSize: 12),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 12),
                // Weather layers
                Text('Weather Layers',
                    style: TextStyle(
                        color:
                            isDark ? Colors.white : const Color(0xFF1E293B),
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _LayerChip(
                        id: 'temperature',
                        label: 'Temp',
                        icon: Icons.thermostat,
                        color: Colors.orangeAccent,
                        layerState: layerState),
                    _LayerChip(
                        id: 'rain',
                        label: 'Rain',
                        icon: Icons.water_drop,
                        color: Colors.blueAccent,
                        layerState: layerState),
                    _LayerChip(
                        id: 'wind',
                        label: 'Wind',
                        icon: Icons.air,
                        color: Colors.tealAccent,
                        layerState: layerState),
                    _LayerChip(
                        id: 'clouds',
                        label: 'Clouds',
                        icon: Icons.cloud,
                        color: Colors.white70,
                        layerState: layerState),
                    _LayerChip(
                        id: 'pressure',
                        label: 'Pressure',
                        icon: Icons.compress,
                        color: Colors.purpleAccent,
                        layerState: layerState),
                    _LayerChip(
                        id: 'aqi',
                        label: 'AQI',
                        icon: Icons.masks,
                        color: Colors.greenAccent,
                        layerState: layerState),
                  ],
                ),
              ],
            ),
          ).animate().fade().slideY(begin: -0.1, end: 0),
      ],
    );
  }

  Widget _darkModeTileBuilder(
      BuildContext context, Widget tileWidget, dynamic tile) {
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        -1, 0, 0, 0, 255,
        0, -1, 0, 0, 255,
        0, 0, -1, 0, 255,
        0, 0, 0, 1, 0,
      ]),
      child: tileWidget,
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// LAYER CHIP
// ══════════════════════════════════════════════════════════════════════════════

class _LayerChip extends ConsumerWidget {
  const _LayerChip({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.layerState,
  });
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final MapLayerState layerState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = layerState.activeOverlays.contains(id);
    return FilterChip(
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: selected ? color : Colors.grey),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: selected ? color : null,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
        ],
      ),
      selected: selected,
      onSelected: (_) =>
          ref.read(mapLayerProvider.notifier).toggleOverlay(id),
      selectedColor: color.withValues(alpha: 0.12),
      checkmarkColor: color,
    );
  }
}

extension _StringCap on String {
  String capitalize() => '${this[0].toUpperCase()}${substring(1)}';
}

// ══════════════════════════════════════════════════════════════════════════════
// WIND STREAMLINE OVERLAY  (animated particle system)
// ══════════════════════════════════════════════════════════════════════════════

class _WPart {
  double x, y, life;
  _WPart(this.x, this.y, this.life);

  static _WPart random(Random rng) =>
      _WPart(rng.nextDouble(), rng.nextDouble(), 0.2 + rng.nextDouble() * 0.8);

  void reset(Random rng) {
    x = rng.nextDouble();
    y = rng.nextDouble();
    life = 0.5 + rng.nextDouble() * 0.5;
  }
}

class _WindStreamlineOverlay extends StatefulWidget {
  const _WindStreamlineOverlay({
    required this.windSpeed,
    required this.windDirection,
    required this.isDark,
  });
  final double windSpeed;
  final double windDirection;
  final bool isDark;

  @override
  State<_WindStreamlineOverlay> createState() => _WindStreamlineOverlayState();
}

class _WindStreamlineOverlayState extends State<_WindStreamlineOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final Random _rng = Random(42);
  late final List<_WPart> _particles;
  static const int _count = 200;

  @override
  void initState() {
    super.initState();
    _particles = List.generate(_count, (_) => _WPart.random(_rng));
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..addListener(_tick)
      ..repeat();
  }

  void _tick() {
    // Clamp speed so particles are always visible even when wind is calm.
    final speed = (widget.windSpeed / 100.0).clamp(0.004, 0.025);
    // Meteorological convention: wind direction is FROM where wind originates.
    // Movement direction = windDirection + 180°.
    final angleRad = (widget.windDirection + 180) * pi / 180;
    final dx = cos(angleRad) * speed;
    final dy = sin(angleRad) * speed;

    for (final p in _particles) {
      p.x += dx;
      p.y += dy;
      p.life -= 0.007;
      if (p.life <= 0 ||
          p.x < -0.12 ||
          p.x > 1.12 ||
          p.y < -0.12 ||
          p.y > 1.12) {
        p.reset(_rng);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => CustomPaint(
          painter: _WindPainter(
            particles: _particles,
            windDirection: widget.windDirection,
            windSpeed: widget.windSpeed,
            isDark: widget.isDark,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _WindPainter extends CustomPainter {
  final List<_WPart> particles;
  final double windDirection;
  final double windSpeed;
  final bool isDark;

  const _WindPainter({
    required this.particles,
    required this.windDirection,
    required this.windSpeed,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final angleRad = (windDirection + 180) * pi / 180;
    final trailLen = (windSpeed / 100.0 * 90 + 18).clamp(18.0, 90.0);
    final baseColor = isDark ? Colors.white : const Color(0xFF38BDF8);
    final arrowColor =
        isDark ? Colors.white70 : const Color(0xFF0EA5E9);

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final arrowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    for (final p in particles) {
      final alpha = (p.life * (isDark ? 0.7 : 0.55)).clamp(0.0, 0.8);
      linePaint.color = baseColor.withValues(alpha: alpha);

      final px = p.x * size.width;
      final py = p.y * size.height;

      // Trail (behind the particle head)
      final tx = px - cos(angleRad) * trailLen;
      final ty = py - sin(angleRad) * trailLen;
      canvas.drawLine(Offset(tx, ty), Offset(px, py), linePaint);

      // Arrow-head at the tip
      if (trailLen > 25) {
        arrowPaint.color = arrowColor.withValues(alpha: alpha * 0.9);
        const headSize = 5.0;
        canvas.drawLine(
          Offset(px, py),
          Offset(px - cos(angleRad + 2.5) * headSize,
              py - sin(angleRad + 2.5) * headSize),
          arrowPaint,
        );
        canvas.drawLine(
          Offset(px, py),
          Offset(px - cos(angleRad - 2.5) * headSize,
              py - sin(angleRad - 2.5) * headSize),
          arrowPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_WindPainter old) => true;
}

// ══════════════════════════════════════════════════════════════════════════════
// TEMPERATURE HEATMAP OVERLAY
// ══════════════════════════════════════════════════════════════════════════════

class _TemperatureHeatmapOverlay extends StatelessWidget {
  const _TemperatureHeatmapOverlay({required this.temperature});
  final double temperature;

  Color _tempColor(double t) {
    if (t < -20) return const Color(0xFF1E3A8A);
    if (t < -10) return const Color(0xFF1D4ED8);
    if (t < 0) return const Color(0xFF3B82F6);
    if (t < 5) return const Color(0xFF22D3EE);
    if (t < 10) return const Color(0xFF34D399);
    if (t < 15) return const Color(0xFF86EFAC);
    if (t < 20) return const Color(0xFFFDE68A);
    if (t < 25) return const Color(0xFFFBBF24);
    if (t < 30) return const Color(0xFFF97316);
    if (t < 35) return const Color(0xFFEF4444);
    return const Color(0xFF991B1B);
  }

  @override
  Widget build(BuildContext context) {
    final c = _tempColor(temperature);
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              c.withValues(alpha: 0.30),
              c.withValues(alpha: 0.18),
              c.withValues(alpha: 0.06),
              Colors.transparent,
            ],
            stops: const [0.0, 0.35, 0.65, 1.0],
            radius: 1.3,
          ),
        ),
      ).animate().fade(duration: const Duration(milliseconds: 700)),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// RAIN / SNOW OVERLAY  (direction-aware animated drops)
// ══════════════════════════════════════════════════════════════════════════════

class _RainDrop {
  double x, y, len;
  _RainDrop(this.x, this.y, this.len);

  static _RainDrop random(Random rng) =>
      _RainDrop(rng.nextDouble(), rng.nextDouble(), 0.006 + rng.nextDouble() * 0.014);

  void reset(Random rng) {
    x = rng.nextDouble();
    y = -0.06;
    len = 0.006 + rng.nextDouble() * 0.014;
  }
}

class _RainOverlay extends StatefulWidget {
  const _RainOverlay({required this.windDirection, required this.weatherCode});
  final double windDirection;
  final int weatherCode;

  @override
  State<_RainOverlay> createState() => _RainOverlayState();
}

class _RainOverlayState extends State<_RainOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final Random _rng = Random(17);
  late final List<_RainDrop> _drops;
  static const int _count = 130;

  @override
  void initState() {
    super.initState();
    _drops = List.generate(_count, (_) => _RainDrop.random(_rng));
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..addListener(_tick)
      ..repeat();
  }

  void _tick() {
    // East wind (from East) blows westward → negative x
    final windHorizontal =
        -sin(widget.windDirection * pi / 180) * 0.004;
    const fallSpeed = 0.014;

    for (final d in _drops) {
      d.x += windHorizontal;
      d.y += fallSpeed;
      if (d.y > 1.1 || d.x < -0.12 || d.x > 1.12) {
        d.reset(_rng);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSnow = widget.weatherCode >= 70 && widget.weatherCode <= 77;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => CustomPaint(
          painter: _RainPainter(
            drops: _drops,
            windDirection: widget.windDirection,
            isSnow: isSnow,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _RainPainter extends CustomPainter {
  final List<_RainDrop> drops;
  final double windDirection;
  final bool isSnow;

  const _RainPainter({
    required this.drops,
    required this.windDirection,
    required this.isSnow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Lean direction: horizontal component of wind
    final windH = -sin(windDirection * pi / 180);
    final magnitude = sqrt(windH * windH + 1.0); // 1.0 = vertical component
    final leanX = windH / magnitude;
    final leanY = 1.0 / magnitude;

    if (isSnow) {
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..style = PaintingStyle.fill;
      for (final d in drops) {
        canvas.drawCircle(
            Offset(d.x * size.width, d.y * size.height), 2.5, paint);
      }
    } else {
      final paint = Paint()
        ..color = Colors.lightBlueAccent.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      for (final d in drops) {
        final px = d.x * size.width;
        final py = d.y * size.height;
        final len = d.len * size.height;
        canvas.drawLine(
          Offset(px - leanX * len, py - leanY * len),
          Offset(px, py),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RainPainter old) => true;
}

// ══════════════════════════════════════════════════════════════════════════════
// CLOUD OVERLAY  (animated drifting puffs)
// ══════════════════════════════════════════════════════════════════════════════

class _CloudPuff {
  double x, y, size;
  _CloudPuff(this.x, this.y, this.size);

  static _CloudPuff random(Random rng) =>
      _CloudPuff(rng.nextDouble(), rng.nextDouble() * 0.65,
          55 + rng.nextDouble() * 110);

  void reset(Random rng) {
    x = -0.15;
    y = rng.nextDouble() * 0.65;
    size = 55 + rng.nextDouble() * 110;
  }
}

class _CloudOverlay extends StatefulWidget {
  const _CloudOverlay({required this.cloudCover});
  final int cloudCover;

  @override
  State<_CloudOverlay> createState() => _CloudOverlayState();
}

class _CloudOverlayState extends State<_CloudOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final Random _rng = Random(99);
  late final List<_CloudPuff> _clouds;
  static const int _count = 9;

  @override
  void initState() {
    super.initState();
    _clouds = List.generate(_count, (_) => _CloudPuff.random(_rng));
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..addListener(_tick)
      ..repeat();
  }

  void _tick() {
    for (final c in _clouds) {
      c.x += 0.0002;
      if (c.x > 1.2) {
        c.reset(_rng);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alpha = (widget.cloudCover / 100.0 * 0.28).clamp(0.05, 0.32);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => CustomPaint(
          painter: _CloudPainter(clouds: _clouds, alpha: alpha),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _CloudPainter extends CustomPainter {
  final List<_CloudPuff> clouds;
  final double alpha;
  const _CloudPainter({required this.clouds, required this.alpha});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: alpha)
      ..style = PaintingStyle.fill;

    for (final c in clouds) {
      final cx = c.x * size.width;
      final cy = c.y * size.height;
      final r = c.size;
      canvas.drawCircle(Offset(cx, cy), r * 0.40, paint);
      canvas.drawCircle(Offset(cx + r * 0.30, cy - r * 0.10), r * 0.35, paint);
      canvas.drawCircle(Offset(cx - r * 0.30, cy - r * 0.05), r * 0.30, paint);
      canvas.drawCircle(Offset(cx + r * 0.60, cy + r * 0.05), r * 0.28, paint);
      canvas.drawCircle(Offset(cx - r * 0.52, cy + r * 0.10), r * 0.25, paint);
    }
  }

  @override
  bool shouldRepaint(_CloudPainter old) => true;
}

// ══════════════════════════════════════════════════════════════════════════════
// PRESSURE ISOBARS OVERLAY  (static, simulated)
// ══════════════════════════════════════════════════════════════════════════════

class _PressureOverlay extends StatelessWidget {
  const _PressureOverlay({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _PressurePainter(isDark: isDark),
        child: const SizedBox.expand(),
      ).animate().fade(duration: const Duration(milliseconds: 500)),
    );
  }
}

class _PressurePainter extends CustomPainter {
  final bool isDark;
  const _PressurePainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final lineColor = (isDark
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF4B5563))
        .withValues(alpha: 0.22);
    final labelColor = isDark ? Colors.white54 : Colors.black38;

    final cx = size.width * 0.5;
    final cy = size.height * 0.48;

    // 5 isobars at increasing radii
    const pressures = [1008.0, 1010.0, 1012.0, 1014.0, 1016.0];
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = lineColor;

    for (int i = 0; i < pressures.length; i++) {
      final rx = size.width * (0.13 + i * 0.11);
      final ry = size.height * (0.10 + i * 0.08);

      final path = ui.Path();
      for (int deg = 0; deg <= 360; deg += 3) {
        final rad = deg * pi / 180;
        // Slight noise distortion for realism
        final n = sin(rad * 3) * 0.06 + cos(rad * 7) * 0.03;
        final x = cx + cos(rad) * rx * (1 + n);
        final y = cy + sin(rad) * ry * (1 + n);
        if (deg == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, linePaint);

      // Label at 45° position
      const labelRad = pi / 4;
      final lx = cx + cos(labelRad) * rx * 1.05;
      final ly = cy + sin(labelRad) * ry * 1.05;
      _paintText(canvas, '${pressures[i].toInt()}', lx, ly, labelColor, 9);
    }

    // H (high pressure) at center
    _drawMarker(canvas, cx, cy, 'H', const Color(0xFFEF4444));
    // L (low pressure) offset
    _drawMarker(canvas, cx + size.width * 0.28, cy - size.height * 0.18, 'L',
        const Color(0xFF3B82F6));
  }

  void _drawMarker(Canvas canvas, double x, double y, String label, Color c) {
    canvas.drawCircle(
        Offset(x, y), 14, Paint()..color = c.withValues(alpha: 0.75));
    _paintText(canvas, label, x, y, Colors.white, 13, bold: true);
  }

  void _paintText(Canvas canvas, String text, double x, double y, Color color,
      double size,
      {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
            color: color,
            fontSize: size,
            fontWeight: bold ? FontWeight.bold : FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
  }

  @override
  bool shouldRepaint(_PressurePainter old) => false;
}

// ══════════════════════════════════════════════════════════════════════════════
// AQI OVERLAY
// ══════════════════════════════════════════════════════════════════════════════

class _AQIOverlay extends StatelessWidget {
  const _AQIOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        color: Colors.green.withValues(alpha: 0.12),
        child: const Center(
          child: DefaultTextStyle(
            style: TextStyle(
                color: Colors.greenAccent,
                fontSize: 26,
                fontWeight: FontWeight.bold,
                letterSpacing: 3),
            child: Text('AQI: GOOD  32'),
          ),
        ),
      ).animate().fade(),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// ANIMATED PULSE MARKER
// ══════════════════════════════════════════════════════════════════════════════

class _AnimatedPulseMarker extends StatefulWidget {
  const _AnimatedPulseMarker({required this.color});
  final Color color;

  @override
  State<_AnimatedPulseMarker> createState() =>
      _AnimatedPulseMarkerState();
}

class _AnimatedPulseMarkerState extends State<_AnimatedPulseMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))
        ..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 24 + _ctrl.value * 40,
            height: 24 + _ctrl.value * 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color.withValues(alpha: (1.0 - _ctrl.value) * 0.5),
            ),
          ),
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 6)
              ],
            ),
          ),
        ],
      ),
    );
  }
}
