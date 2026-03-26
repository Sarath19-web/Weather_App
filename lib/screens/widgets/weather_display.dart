import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../../../models/weather_data.dart';
import '../../../models/location_data.dart';
import '../../../theme/weather_theme_manager.dart';
import '../../../theme/weather_theme.dart';
import 'dynamic_weather_background.dart';
import 'weather_charts.dart';
import 'enhanced_widgets.dart';

class WeatherDisplay extends StatelessWidget {
  const WeatherDisplay({
    super.key,
    required this.weatherData,
    required this.locationData,
    required this.isDay,
  });

  final WeatherData weatherData;
  final LocationData locationData;
  final bool isDay;

  @override
  Widget build(BuildContext context) {
    final theme = WeatherThemeManager.getThemeFromCode(weatherData.current.weatherCode, isDay);
    final isDark = theme.brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF0F4FA)),
        DynamicWeatherBackground(theme: theme),
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header with location + share
                _TopHeader(location: locationData, isDark: isDark),
                const SizedBox(height: 12),
                // Main weather card (shareable)
                _ShareableWeatherCard(
                  weatherData: weatherData,
                  location: locationData,
                  theme: theme,
                  isDay: isDay,
                ),
                const SizedBox(height: 20),
                // AQI + Info row
                _QuickInfoRow(weather: weatherData.current, isDark: isDark),
                const SizedBox(height: 28),
                // Charts
                Padding(
                  padding: const EdgeInsets.only(left: 24, bottom: 12),
                  child: Text('Data Charts', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isDark ? Colors.white : Colors.black87)),
                ),
                WeatherChartsGallery(weatherData: weatherData, isDark: isDark),
                const SizedBox(height: 28),
                // Dashboard widgets
                Padding(
                  padding: const EdgeInsets.only(left: 24, bottom: 12),
                  child: Text('Dashboard Widgets', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isDark ? Colors.white : Colors.black87)),
                ),
                _EnhancedDashboardGrid(weather: weatherData.current, isDark: isDark),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TOP HEADER
// ═══════════════════════════════════════════════════════════════════════════════

class _TopHeader extends StatelessWidget {
  const _TopHeader({required this.location, required this.isDark});
  final LocationData location;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Row(
        children: [
          Icon(Icons.menu_rounded, color: textColor.withValues(alpha: 0.6), size: 24),
          const Spacer(),
          Text(
            location.address ?? 'Weather',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: textColor, letterSpacing: -0.3),
          ),
          const Spacer(),
          const SizedBox(width: 24), // balance
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SHAREABLE WEATHER CARD (dark navy reference style)
// ═══════════════════════════════════════════════════════════════════════════════

class _ShareableWeatherCard extends StatefulWidget {
  const _ShareableWeatherCard({required this.weatherData, required this.location, required this.theme, required this.isDay});
  final WeatherData weatherData;
  final LocationData location;
  final WeatherTheme theme;
  final bool isDay;

  @override
  State<_ShareableWeatherCard> createState() => _ShareableWeatherCardState();
}

class _ShareableWeatherCardState extends State<_ShareableWeatherCard> {
  final ScreenshotController _screenshotCtrl = ScreenshotController();

  Future<void> _shareCard() async {
    final Uint8List? imageBytes = await _screenshotCtrl.capture(pixelRatio: 3.0);
    if (imageBytes == null) return;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/weather_card.png');
    await file.writeAsBytes(imageBytes);
    await SharePlus.instance.share(ShareParams(
      text: '${widget.weatherData.current.temperature.toStringAsFixed(0)}°C in ${widget.location.address ?? "my location"}',
      files: [XFile(file.path)],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Share button
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: _shareCard,
              child: Container(
                padding: const EdgeInsets.all(8),
                margin: const EdgeInsets.only(bottom: 8, right: 4),
                decoration: BoxDecoration(
                  color: (widget.theme.brightness == Brightness.dark ? Colors.white : Colors.black).withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.share_rounded, size: 18, color: widget.theme.brightness == Brightness.dark ? Colors.white60 : Colors.black54),
              ),
            ),
          ),
          // Screenshottable card
          Screenshot(
            controller: _screenshotCtrl,
            child: _DarkWeatherCard(weatherData: widget.weatherData, location: widget.location, theme: widget.theme, isDay: widget.isDay),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DARK WEATHER CARD (reference design)
// ═══════════════════════════════════════════════════════════════════════════════

class _DarkWeatherCard extends StatelessWidget {
  const _DarkWeatherCard({required this.weatherData, required this.location, required this.theme, required this.isDay});
  final WeatherData weatherData;
  final LocationData location;
  final WeatherTheme theme;
  final bool isDay;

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
    if (code == 0) return 'Clear sky';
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

  @override
  Widget build(BuildContext context) {
    final c = weatherData.current;
    final now = DateTime.now();

    // Card uses a deep navy gradient regardless of light/dark mode for premium look
    final cardGradient = [const Color(0xFF0F172A), const Color(0xFF1E293B), const Color(0xFF334155)];

    // Upcoming 4 hourly forecasts
    final upcomingHours = weatherData.hourly
        .where((h) => h.time.isAfter(now))
        .take(4)
        .toList();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: cardGradient),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.5), blurRadius: 28, offset: const Offset(0, 14)),
        ],
      ),
      child: Column(
        children: [
          // ── Top section: Location, Temp, Icon ──────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Location row
                Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.white70, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        location.address ?? 'Current Location',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Weather icon (right side like reference)
                    Icon(theme.mainIcon, color: Colors.white.withValues(alpha: 0.7), size: 28),
                  ],
                ),
                const SizedBox(height: 20),
                // Temperature
                Text(
                  '${c.temperature.toStringAsFixed(0)}°',
                  style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w800, color: Colors.white, height: 1.0, letterSpacing: -3),
                ),
                const SizedBox(height: 4),
                // Feels like + condition
                Row(
                  children: [
                    Text(
                      'Feels like ${c.apparentTemperature.toStringAsFixed(0)}°',
                      style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.6)),
                    ),
                    const Spacer(),
                    Text(
                      _weatherLabel(c.weatherCode),
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.7)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Divider line ───────────────────────────────────────────────
          Divider(color: Colors.white.withValues(alpha: 0.08), height: 1, indent: 24, endIndent: 24),

          // ── Bottom: quick stats + hourly forecast ─────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Row(
              children: [
                // Wind + Pressure + Humidity chips
                _MiniStat(icon: Icons.air_rounded, value: '${c.windSpeed.toStringAsFixed(0)} km/h'),
                const SizedBox(width: 12),
                _MiniStat(icon: Icons.water_drop_outlined, value: '${c.humidity}%'),
                const Spacer(),
                // Hourly temps
                ...upcomingHours.map((h) => Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Column(
                    children: [
                      Icon(_weatherIcon(h.weatherCode), size: 16, color: Colors.white54),
                      const SizedBox(height: 2),
                      Text('${h.temperature.toStringAsFixed(0)}°', style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                      Text(DateFormat('ha').format(h.time).toLowerCase(), style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 9)),
                    ],
                  ),
                )),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.value});
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white54),
        const SizedBox(width: 4),
        Text(value, style: const TextStyle(color: Colors.white60, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// QUICK INFO ROW (AQI + extras)
// ═══════════════════════════════════════════════════════════════════════════════

class _QuickInfoRow extends StatelessWidget {
  const _QuickInfoRow({required this.weather, required this.isDark});
  final CurrentWeather weather;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          // AQI card
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08)),
              ),
              child: Row(
                children: [
                  Text('AQI', style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Text('38', style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.greenAccent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                    child: const Text('Good', style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Cloud cover
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08)),
              ),
              child: Row(
                children: [
                  Icon(Icons.cloud_outlined, size: 16, color: textColor.withValues(alpha: 0.5)),
                  const SizedBox(width: 8),
                  Text('${weather.cloudCover}%', style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 6),
                  Text('Clouds', style: TextStyle(color: textColor.withValues(alpha: 0.4), fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DASHBOARD GRID
// ═══════════════════════════════════════════════════════════════════════════════

class _EnhancedDashboardGrid extends StatelessWidget {
  const _EnhancedDashboardGrid({required this.weather, required this.isDark});
  final CurrentWeather weather;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final List<Widget> widgets = [
      WeatherMiniWidget(icon: Icons.water_drop_outlined, label: 'HUMIDITY', value: '${weather.humidity}%', isDark: isDark),
      WeatherMiniWidget(icon: Icons.air, label: 'WIND', value: '${weather.windSpeed.toStringAsFixed(1)}km/h', isDark: isDark),
      HydrationReminderWidget(temperature: weather.temperature, isDark: isDark),
      GyroWaterWidget(isDark: isDark),
      WeatherMiniWidget(icon: Icons.thermostat_auto_rounded, label: 'FEELS LIKE', value: '${weather.apparentTemperature.toStringAsFixed(0)}°', isDark: isDark),
      WeatherMiniWidget(icon: Icons.cloud_outlined, label: 'CLOUDS', value: '${weather.cloudCover}%', isDark: isDark),
      WeatherMiniWidget(icon: Icons.wb_sunny_outlined, label: 'UV INDEX', value: '7.0', isDark: isDark),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 1.0),
        itemCount: widgets.length,
        itemBuilder: (context, index) => widgets[index],
      ),
    );
  }
}
