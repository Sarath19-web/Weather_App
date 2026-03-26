import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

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
        // Base Background Color
        Container(
          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB),
        ),
        
        // Custom Particle Engine Background
        DynamicWeatherBackground(theme: theme),
        
        // Scrollable Body
        SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopHeader(location: locationData, isDark: isDark),
                const SizedBox(height: 16),
                _MainCard(weather: weatherData.current, theme: theme),
                const SizedBox(height: 32),
                Padding(
                  padding: const EdgeInsets.only(left: 24, bottom: 12),
                  child: Text('Data Charts', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: isDark ? Colors.white : Colors.black87)),
                ),
                WeatherChartsGallery(weatherData: weatherData, isDark: isDark),
                const SizedBox(height: 32),
                Padding(
                  padding: const EdgeInsets.only(left: 24, bottom: 12),
                  child: Text('Dashboard Widgets', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: isDark ? Colors.white : Colors.black87)),
                ),
                _EnhancedDashboardGrid(weather: weatherData.current, isDark: isDark),
                const SizedBox(height: 120), // Padding to scroll past BottomNavBar
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopHeader extends StatelessWidget {
  const _TopHeader({required this.location, required this.isDark});
  final LocationData location;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr = DateFormat('EE, d MMMM yyyy').format(now);
    final greeting = now.hour < 12 ? 'Good Morning' : (now.hour < 18 ? 'Good Afternoon' : 'Good Evening');
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            greeting,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: textColor.withValues(alpha: 0.6),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            location.address ?? 'Unknown Location',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            dateStr,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: textColor.withValues(alpha: 0.5),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MainCard extends StatelessWidget {
  const _MainCard({required this.weather, required this.theme});
  final CurrentWeather weather;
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

  @override
  Widget build(BuildContext context) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: theme.backgroundGradients, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: theme.backgroundGradients.first.withValues(alpha: 0.3),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.1 : 0.3),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _weatherIcon(weather.weatherCode),
                size: 72,
                color: Colors.white,
              ),
              Text(
                '${weather.temperature.toStringAsFixed(0)}°',
                style: const TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.0,
                  letterSpacing: -2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _weatherLabel(weather.weatherCode),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  'Now',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}

class _EnhancedDashboardGrid extends StatelessWidget {
  const _EnhancedDashboardGrid({required this.weather, required this.isDark});
  final CurrentWeather weather;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    // Generate the gamified widgets array
    final List<Widget> widgets = [
      WeatherMiniWidget(
        icon: Icons.water_drop_outlined,
        label: 'HUMIDITY',
        value: '${weather.humidity}%',
        isDark: isDark,
      ),
      WeatherMiniWidget(
        icon: Icons.air,
        label: 'WIND',
        value: '${weather.windSpeed.toStringAsFixed(1)}km/h',
        isDark: isDark,
      ),
      HydrationReminderWidget(temperature: weather.temperature, isDark: isDark),
      GyroWaterWidget(isDark: isDark),
      WeatherMiniWidget(
        icon: Icons.thermostat_auto_rounded,
        label: 'FEELS LIKE',
        value: '${(weather.temperature + 2).toStringAsFixed(0)}°',
        isDark: isDark,
      ),
      WeatherMiniWidget(
        icon: Icons.cloud_outlined,
        label: 'CLOUDS',
        value: '${weather.cloudCover}%',
        isDark: isDark,
      ),
      WeatherMiniWidget(
        icon: Icons.wb_sunny_outlined,
        label: 'UV INDEX',
        value: '7.0',
        isDark: isDark,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.0,
        ),
        itemCount: widgets.length,
        itemBuilder: (context, index) {
          return widgets[index];
        },
      ),
    );
  }
}
