import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/weather_theme.dart';

class DynamicWeatherBackground extends StatelessWidget {
  const DynamicWeatherBackground({super.key, required this.theme});
  final WeatherTheme theme;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: theme.backgroundGradients,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (theme.condition == WeatherCondition.sunny)
            ..._buildSunnyEffects(screenWidth),
          if (theme.condition == WeatherCondition.cloudy)
            _buildCloudyEffects(screenWidth),
          if (theme.condition == WeatherCondition.rain || theme.condition == WeatherCondition.drizzle || theme.condition == WeatherCondition.thunderstorm)
            _buildRainEffects(screenWidth, isHeavy: theme.condition == WeatherCondition.thunderstorm),
          if (theme.condition == WeatherCondition.snow)
            _buildSnowEffects(screenWidth),
          if (theme.condition == WeatherCondition.thunderstorm)
            _buildLightningEffects(),
        ],
      ),
    );
  }

  List<Widget> _buildSunnyEffects(double width) {
    final random = Random();
    final particles = List.generate(20, (index) {
      final startX = random.nextDouble() * width;
      final startY = random.nextDouble() * 800;
      final delay = random.nextInt(3000).milliseconds;
      final duration = (4000 + random.nextInt(4000)).milliseconds;
      
      return Positioned(
        left: startX,
        top: startY,
        child: Container(
          width: 4,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.5),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Colors.white.withValues(alpha: 0.8), blurRadius: 4),
            ],
          ),
        )
            .animate(onPlay: (c) => c.repeat(), delay: delay)
            .moveY(begin: 0, end: -100, duration: duration, curve: Curves.easeInOutSine)
            .moveX(begin: 0, end: random.nextBool() ? 30 : -30, duration: duration)
            .fadeIn(duration: 500.ms)
            .then(delay: duration - 1000.ms)
            .fadeOut(duration: 500.ms),
      );
    });

    return [
      Positioned(
        top: -50,
        right: -50,
        child: Icon(
          Icons.wb_sunny,
          size: 300,
          color: Colors.white.withValues(alpha: 0.25),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .rotate(duration: 60.seconds, begin: 0, end: 1),
      ),
      ...particles,
    ];
  }

  Widget _buildCloudyEffects(double width) {
    return Stack(
      children: [
        Positioned(
          top: 80,
          left: -100,
          child: Icon(Icons.cloud, size: 220, color: Colors.white.withValues(alpha: 0.1))
              .animate(onPlay: (c) => c.repeat())
              .moveX(duration: 40.seconds, begin: 0, end: width + 200),
        ),
        Positioned(
          top: 250,
          right: -150,
          child: Icon(Icons.cloud, size: 300, color: Colors.white.withValues(alpha: 0.08))
              .animate(onPlay: (c) => c.repeat())
              .moveX(duration: 55.seconds, begin: 0, end: -(width + 300)),
        ),
      ],
    );
  }

  Widget _buildRainEffects(double width, {required bool isHeavy}) {
    final random = Random();
    return Stack(
      children: List.generate(isHeavy ? 80 : 40, (index) {
        final startX = random.nextDouble() * (width + 200) - 100;
        final delay = random.nextInt(2000).milliseconds;
        final duration = (isHeavy ? 500 : 800 + random.nextInt(400)).milliseconds;

        return Positioned(
          left: startX,
          top: -50,
          child: Container(
            width: isHeavy ? 3 : 2,
            height: isHeavy ? 50 : 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: isHeavy ? 0.4 : 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
          )
              .animate(onPlay: (c) => c.repeat(), delay: delay)
              .moveY(begin: 0, end: 1000, duration: duration)
              .moveX(begin: 0, end: 120, duration: duration), // Slanted rain
        );
      }),
    );
  }

  Widget _buildSnowEffects(double width) {
    final random = Random();
    return Stack(
      children: List.generate(50, (index) {
        final startX = random.nextDouble() * width;
        final delay = random.nextInt(4000).milliseconds;
        final duration = (3000 + random.nextInt(3000)).milliseconds;
        final size = random.nextDouble() * 5 + 3;

        return Positioned(
          left: startX,
          top: -20,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              shape: BoxShape.circle,
            ),
          )
              .animate(onPlay: (c) => c.repeat(), delay: delay)
              .moveY(begin: 0, end: 1000, duration: duration)
              .moveX(begin: 0, end: (random.nextBool() ? 100 : -100).toDouble(), duration: duration, curve: Curves.easeInOutSine),
        );
      }),
    );
  }

  Widget _buildLightningEffects() {
    return Container(
      color: Colors.white,
    )
        .animate(onPlay: (c) => c.repeat())
        .fadeIn(duration: 50.ms, delay: 4.seconds)
        .fadeOut(duration: 150.ms)
        .then(delay: 100.ms)
        .fadeIn(duration: 50.ms)
        .fadeOut(duration: 300.ms)
        .then(delay: 6.seconds);
  }
}
