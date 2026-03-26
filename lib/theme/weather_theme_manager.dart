import 'package:flutter/material.dart';
import 'weather_theme.dart';

class WeatherThemeManager {
  static WeatherTheme getThemeFromCode(int code, bool isDay) {
    // 0 = Clear sky
    if (code == 0) {
      return isDay ? sunnyTheme : clearNightTheme;
    }
    // 1 = Mainly clear → treat as sunny
    if (code == 1) {
      return isDay ? sunnyTheme : clearNightTheme;
    }
    // 2 = Partly cloudy → gentle warm/cool blend
    if (code == 2) {
      return isDay ? partlyCloudyTheme : cloudyNightTheme;
    }
    // 3 = Overcast, 45/48 = Fog
    if ([3, 45, 48].contains(code)) {
      return isDay ? cloudyTheme : cloudyNightTheme;
    }
    if ([51, 53, 55, 56, 57].contains(code)) {
      return drizzleTheme;
    }
    if ([61, 63, 65, 66, 67, 80, 81, 82].contains(code)) {
      return rainTheme;
    }
    if ([71, 73, 75, 77, 85, 86].contains(code)) {
      return snowTheme;
    }
    if ([95, 96, 99].contains(code)) {
      return thunderstormTheme;
    }
    return isDay ? sunnyTheme : clearNightTheme;
  }

  static const partlyCloudyTheme = WeatherTheme(
    condition: WeatherCondition.cloudy,
    conditionName: 'Partly Cloudy',
    backgroundGradients: [Color(0xFF64B5F6), Color(0xFF42A5F5), Color(0xFF1E88E5)],
    mainIcon: Icons.wb_cloudy_rounded,
    brightness: Brightness.light,
  );

  static const sunnyTheme = WeatherTheme(
    condition: WeatherCondition.sunny,
    conditionName: 'Sunny',
    backgroundGradients: [Color(0xFFFFEE58), Color(0xFFFFA726), Color(0xFFFF7043)],
    mainIcon: Icons.wb_sunny_rounded,
    brightness: Brightness.light,
  );

  static const clearNightTheme = WeatherTheme(
    condition: WeatherCondition.sunny,
    conditionName: 'Clear',
    backgroundGradients: [Color(0xFF0D1B2A), Color(0xFF1B263B), Color(0xFF415A77)],
    mainIcon: Icons.nightlight_round,
    brightness: Brightness.dark,
  );

  static const cloudyTheme = WeatherTheme(
    condition: WeatherCondition.cloudy,
    conditionName: 'Cloudy',
    backgroundGradients: [Color(0xFF90A4AE), Color(0xFF78909C), Color(0xFF546E7A)],
    mainIcon: Icons.cloud_rounded,
    brightness: Brightness.dark,
  );

  static const cloudyNightTheme = WeatherTheme(
    condition: WeatherCondition.cloudy,
    conditionName: 'Cloudy',
    backgroundGradients: [Color(0xFF263238), Color(0xFF37474F), Color(0xFF455A64)],
    mainIcon: Icons.cloud_rounded,
    brightness: Brightness.dark,
  );

  static const rainTheme = WeatherTheme(
    condition: WeatherCondition.rain,
    conditionName: 'Rain',
    backgroundGradients: [Color(0xFF1A237E), Color(0xFF283593), Color(0xFF303F9F)],
    mainIcon: Icons.water_drop_rounded,
    brightness: Brightness.dark,
  );

  static const thunderstormTheme = WeatherTheme(
    condition: WeatherCondition.thunderstorm,
    conditionName: 'Thunderstorm',
    backgroundGradients: [Color(0xFF311B92), Color(0xFF4527A0), Color(0xFF512DA8)],
    mainIcon: Icons.flash_on_rounded,
    brightness: Brightness.dark,
  );

  static const drizzleTheme = WeatherTheme(
    condition: WeatherCondition.drizzle,
    conditionName: 'Drizzle',
    backgroundGradients: [Color(0xFFB0BEC5), Color(0xFF90A4AE), Color(0xFF78909C)],
    mainIcon: Icons.grain_rounded,
    brightness: Brightness.light,
  );

  static const snowTheme = WeatherTheme(
    condition: WeatherCondition.snow,
    conditionName: 'Snow',
    backgroundGradients: [Color(0xFF81D4FA), Color(0xFF4FC3F7), Color(0xFF29B6F6)],
    mainIcon: Icons.ac_unit_rounded,
    brightness: Brightness.light,
  );
}
