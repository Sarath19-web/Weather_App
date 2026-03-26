import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import '../../models/weather_data.dart';
import '../../providers/gamification_provider.dart';

// Base Widget Container with Gamification XP Hook
class DashboardWidgetContainer extends ConsumerStatefulWidget {
  const DashboardWidgetContainer({
    super.key,
    required this.child,
    required this.isDark,
  });

  final Widget child;
  final bool isDark;

  @override
  ConsumerState<DashboardWidgetContainer> createState() => _DashboardWidgetContainerState();
}

class _DashboardWidgetContainerState extends ConsumerState<DashboardWidgetContainer> {
  bool isPressed = false;

  void _tap() {
    // Award 1 XP per interaction, max 50 times per day? For this prototype, just 1 XP per tap.
    ref.read(gamificationProvider.notifier).awardXp(1);
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.03);
    final borderColor = widget.isDark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.08);

    return GestureDetector(
      onTapDown: (_) => setState(() => isPressed = true),
      onTapUp: (_) {
        setState(() => isPressed = false);
        _tap();
      },
      onTapCancel: () => setState(() => isPressed = false),
      child: AnimatedScale(
        scale: isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor),
            boxShadow: [
              if (!widget.isDark)
                BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: widget.child,
        ),
      ),
    );
  }
}

class CurrentWeatherWidget extends StatelessWidget {
  const CurrentWeatherWidget({super.key, required this.weather, required this.isDark});
  final CurrentWeather weather;
  final bool isDark;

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

  @override
  Widget build(BuildContext context) {
    return _Base(isDark: isDark, child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(_weatherIcon(weather.weatherCode), size: 48, color: isDark ? Colors.white : Colors.blueGrey[800]),
        const SizedBox(height: 8),
        Text('${weather.temperature.toStringAsFixed(0)}°', style: TextStyle(fontSize: 42, fontWeight: FontWeight.w800, color: isDark ? Colors.white : Colors.black87)),
        Text('Mainly Clear', style: TextStyle(color: (isDark ? Colors.white : Colors.black87).withValues(alpha:0.7), fontWeight: FontWeight.w600)),
      ],
    ));
  }
}

class HourlyMiniWidget extends StatelessWidget {
  const HourlyMiniWidget({super.key, required this.hourly, required this.isDark});
  final List<HourlyForecast> hourly;
  final bool isDark;
  
  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    // Just showing a mini graph/text
    return _Base(isDark: isDark, child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.access_time_rounded, size: 16, color: textColor.withValues(alpha:0.5)),
            const SizedBox(width: 8),
            Text('NEXT 4 HOURS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor.withValues(alpha:0.5))),
          ],
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: hourly.take(4).map((h) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(DateFormat('jm').format(h.time).replaceAll(' AM', 'a').replaceAll(' PM', 'p'), style: TextStyle(fontSize: 10, color: textColor.withValues(alpha:0.7))),
              const SizedBox(height: 4),
              Text('${h.temperature.toStringAsFixed(0)}°', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor)),
            ],
          )).toList(),
        ),
      ],
    ));
  }
}

class WeeklyPreviewWidget extends StatelessWidget {
  const WeeklyPreviewWidget({super.key, required this.daily, required this.isDark});
  final List<DailyForecast> daily;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    return _Base(isDark: isDark, child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 16, color: textColor.withValues(alpha:0.5)),
            const SizedBox(width: 8),
            Text('WEEKLY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor.withValues(alpha:0.5))),
          ],
        ),
        const Spacer(),
        Column(
          children: daily.take(3).map((d) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(DateFormat('E').format(d.date), style: TextStyle(fontSize: 12, color: textColor, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    Text('${d.minTemp.toStringAsFixed(0)}°', style: TextStyle(fontSize: 12, color: textColor.withValues(alpha:0.5))),
                    const SizedBox(width: 4),
                    Text('${d.maxTemp.toStringAsFixed(0)}°', style: TextStyle(fontSize: 12, color: textColor, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          )).toList(),
        ),
      ],
    ));
  }
}

class RainProbabilityWidget extends StatelessWidget {
  const RainProbabilityWidget({super.key, required this.chance, required this.isDark});
  final double chance;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    return _Base(isDark: isDark, child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 60,
              height: 60,
              child: CircularProgressIndicator(
                value: chance / 100,
                strokeWidth: 6,
                backgroundColor: (isDark ? Colors.white : Colors.black).withValues(alpha:0.1),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blueAccent),
              ),
            ),
            const Icon(Icons.umbrella_rounded, color: Colors.blueAccent, size: 24),
          ],
        ),
        const SizedBox(height: 12),
        Text('${chance.toStringAsFixed(0)}%', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
        Text('Rain Chance', style: TextStyle(fontSize: 10, color: textColor.withValues(alpha:0.6))),
      ],
    ));
  }
}

class WindCompassWidget extends StatelessWidget {
  const WindCompassWidget({super.key, required this.speed, required this.direction, required this.isDark});
  final double speed;
  final int direction;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    return _Base(isDark: isDark, child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Transform.rotate(
          angle: direction * math.pi / 180,
          child: const Icon(Icons.navigation_rounded, size: 40, color: Colors.tealAccent),
        ),
        const SizedBox(height: 12),
        Text(speed.toStringAsFixed(1), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
        Text('km/h Wind', style: TextStyle(fontSize: 10, color: textColor.withValues(alpha:0.6))),
      ],
    ));
  }
}

class FeelsLikeWidget extends StatelessWidget {
  const FeelsLikeWidget({super.key, required this.actual, required this.feelsLike, required this.isDark});
  final double actual;
  final double feelsLike;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    return _Base(isDark: isDark, child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.thermostat_outlined, size: 16, color: textColor.withValues(alpha:0.5)),
            const SizedBox(width: 8),
            Text('FEELS LIKE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor.withValues(alpha:0.5))),
          ],
        ),
        const Spacer(),
        Text('${feelsLike.toStringAsFixed(0)}°', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: textColor)),
        const SizedBox(height: 4),
        Text(feelsLike < actual ? 'Wind is making it feel colder.' : (feelsLike > actual ? 'Humidity is making it feel warmer.' : 'Similar to actual temperature.'), 
             style: TextStyle(fontSize: 10, color: textColor.withValues(alpha:0.7))),
      ],
    ));
  }
}

class SunArcWidget extends StatelessWidget {
  const SunArcWidget({super.key, required this.sunrise, required this.sunset, required this.isDark});
  final DateTime sunrise;
  final DateTime sunset;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    return _Base(isDark: isDark, child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.wb_twilight_rounded, size: 16, color: textColor.withValues(alpha:0.5)),
            const SizedBox(width: 8),
            Text('SUNRISE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor.withValues(alpha:0.5))),
          ],
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormat('jm').format(sunrise), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                Text('Sunrise', style: TextStyle(fontSize: 10, color: textColor.withValues(alpha:0.6))),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(DateFormat('jm').format(sunset), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                Text('Sunset', style: TextStyle(fontSize: 10, color: textColor.withValues(alpha:0.6))),
              ],
            ),
          ],
        ),
      ],
    ));
  }
}

class AQIWidget extends StatelessWidget {
  const AQIWidget({super.key, required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    return _Base(isDark: isDark, child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.air_rounded, size: 16, color: textColor.withValues(alpha:0.5)),
            const SizedBox(width: 8),
            Text('AIR QUALITY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor.withValues(alpha:0.5))),
          ],
        ),
        const Spacer(),
        const Text('32', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.greenAccent)),
        Text('Good - Safe to go outside.', style: TextStyle(fontSize: 10, color: textColor.withValues(alpha:0.7))),
      ],
    ));
  }
}

// Wrapper to prevent repeating DashboardWidgetContainer typing
class _Base extends StatelessWidget {
  const _Base({required this.isDark, required this.child});
  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DashboardWidgetContainer(isDark: isDark, child: child);
  }
}
