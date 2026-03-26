import 'package:flutter/material.dart';

enum WeatherCondition {
  sunny,
  cloudy,
  rain,
  thunderstorm,
  drizzle,
  snow,
}

class WeatherTheme {
  final WeatherCondition condition;
  final String conditionName;
  final List<Color> backgroundGradients;
  final IconData mainIcon;
  final Brightness brightness;

  const WeatherTheme({
    required this.condition,
    required this.conditionName,
    required this.backgroundGradients,
    required this.mainIcon,
    this.brightness = Brightness.dark,
  });
}
