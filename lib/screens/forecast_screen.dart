import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../models/weather_data.dart';
import '../../models/location_data.dart';
import '../../theme/weather_theme_manager.dart';
import '../../theme/weather_theme.dart';
import 'widgets/dynamic_weather_background.dart';

class ForecastScreen extends StatelessWidget {
  const ForecastScreen({super.key, required this.weatherData, required this.locationData});

  final WeatherData weatherData;
  final LocationData locationData;

  @override
  Widget build(BuildContext context) {
    final isDay = DateTime.now().hour > 6 && DateTime.now().hour < 18;
    final theme = WeatherThemeManager.getThemeFromCode(weatherData.current.weatherCode, isDay);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: bgColor),
        DynamicWeatherBackground(theme: theme),
        SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Extended Forecast',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: textColor,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
              
              // 7-Day Forecast section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Text('7-Day Overview', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: textColor)),
                ),
              ),
              SliverToBoxAdapter(
                child: _ForecastList(daily: weatherData.daily, theme: theme),
              ),
              
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
              
              // Hourly Scroll section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Text('Hourly', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: textColor)),
                ),
              ),
              SliverToBoxAdapter(
                child: _HourlyScroll(hourly: weatherData.hourly, theme: theme),
              ),
              
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
              
              // Temperature Graph section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Text('Temperature Trend', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: textColor)),
                ),
              ),
              SliverToBoxAdapter(
                child: _TemperatureGraph(hourly: weatherData.hourly, theme: theme),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Components ───────────────────────────────────────────────────────────────

class _ForecastList extends StatelessWidget {
  const _ForecastList({required this.daily, required this.theme});
  final List<DailyForecast> daily;
  final WeatherTheme theme;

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
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: daily.asMap().entries.map((entry) {
          final i = entry.key;
          final day = entry.value;
          final isToday = i == 0;
          final dayLabel = isToday ? 'Today' : DateFormat('EEEE').format(day.date);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 90,
                      child: Text(
                        dayLabel,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                          color: isToday ? Colors.blue : textColor,
                        ),
                      ),
                    ),
                    Icon(_weatherIcon(day.weatherCode), size: 24, color: textColor.withValues(alpha: 0.8)),
                    const Spacer(),
                    if (day.precipitationSum > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text(
                          '${day.precipitationSum.toStringAsFixed(0)}mm',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Colors.blue[400],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    Text(
                      '${day.maxTemp.toStringAsFixed(0)}°',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${day.minTemp.toStringAsFixed(0)}°',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: textColor.withValues(alpha: 0.5),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (i != daily.length - 1)
                Divider(
                  height: 1,
                  indent: 20,
                  endIndent: 20,
                  color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _HourlyScroll extends StatelessWidget {
  const _HourlyScroll({required this.hourly, required this.theme});
  final List<HourlyForecast> hourly;
  final WeatherTheme theme;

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
    final now = DateTime.now();
    final visible = hourly.where((h) => h.time.isAfter(now.subtract(const Duration(hours: 1)))).take(24).toList();
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return SizedBox(
      height: 110,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final isNow = i == 0;
          final forecast = visible[i];
          final bgColor = isNow ? Colors.blue.withValues(alpha: 0.2) : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03));
          
          return Container(
            width: 70,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isNow ? Colors.blue : (isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05))),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isNow ? 'Now' : DateFormat('HH:mm').format(forecast.time),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: textColor.withValues(alpha: 0.7),
                    fontWeight: isNow ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                Icon(_weatherIcon(forecast.weatherCode), size: 24, color: textColor),
                Text(
                  '${forecast.temperature.toStringAsFixed(0)}°',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TemperatureGraph extends StatelessWidget {
  const _TemperatureGraph({required this.hourly, required this.theme});
  final List<HourlyForecast> hourly;
  final WeatherTheme theme;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final data = hourly.where((h) => h.time.isAfter(now.subtract(const Duration(hours: 1)))).take(24).toList();
    if (data.isEmpty) return const SizedBox.shrink();

    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    final spots = data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.temperature)).toList();
    
    // Calculate min and max with padding so chart lines don't hit edge
    final minTemp = data.map((e) => e.temperature).reduce((a, b) => a < b ? a : b);
    final maxTemp = data.map((e) => e.temperature).reduce((a, b) => a > b ? a : b);

    return Container(
      height: 220,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05)),
      ),
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: spots.length.toDouble() - 1,
          minY: minTemp - 2,
          maxY: maxTemp + 2,
          gridData: const FlGridData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, meta) {
                  final int index = val.toInt();
                  if (index % 4 != 0 || index >= data.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      DateFormat('HH:mm').format(data[index].time), 
                      style: TextStyle(color: textColor.withValues(alpha: 0.5), fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  );
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: Colors.blue,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    Colors.blue.withValues(alpha: 0.3),
                    Colors.blue.withValues(alpha: 0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
