import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../models/weather_data.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;

class WeatherChartsGallery extends StatefulWidget {
  const WeatherChartsGallery({super.key, required this.weatherData, required this.isDark});
  final WeatherData weatherData;
  final bool isDark;

  @override
  State<WeatherChartsGallery> createState() => _WeatherChartsGalleryState();
}

class _WeatherChartsGalleryState extends State<WeatherChartsGallery> {
  final PageController _pageController = PageController(viewportFraction: 0.9);
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.weatherData.hourly.isEmpty) return const SizedBox.shrink();
    
    // Use next 24 hours of data
    final data = widget.weatherData.hourly.take(24).toList();

    final charts = [
      _ChartCard(
        title: 'Hourly Temperature',
        icon: Icons.thermostat_rounded,
        isDark: widget.isDark,
        child: _buildTempChart(data),
      ),
      _ChartCard(
        title: 'Precipitation Prob',
        icon: Icons.water_drop_outlined,
        isDark: widget.isDark,
        child: _buildPrecipChart(data),
      ),
      _ChartCard(
        title: 'Humidity Trend',
        icon: Icons.water_drop_rounded,
        isDark: widget.isDark,
        child: _buildHumidityChart(data),
      ),
      _ChartCard(
        title: 'Wind Speed',
        icon: Icons.air_rounded,
        isDark: widget.isDark,
        child: _buildWindChart(data),
      ),
      _ChartCard(
        title: 'UV Index',
        icon: Icons.wb_sunny_rounded,
        isDark: widget.isDark,
        child: _buildUVGauge(),
      ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 260,
          child: PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            itemCount: charts.length,
            itemBuilder: (context, index) {
              // Add a slight scale effect for unselected cards
              return AnimatedScale(
                scale: _currentPage == index ? 1.0 : 0.9,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: charts[index],
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        // Dots Indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(charts.length, (index) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              height: 8,
              width: _currentPage == index ? 24 : 8,
              decoration: BoxDecoration(
                color: _currentPage == index 
                    ? (widget.isDark ? Colors.white : Colors.black87) 
                    : (widget.isDark ? Colors.white24 : Colors.black26),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildTempChart(List<HourlyForecast> data) {
    final spots = data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.temperature)).toList();
    final minT = data.map((e) => e.temperature).reduce(math.min) - 2;
    final maxT = data.map((e) => e.temperature).reduce(math.max) + 2;

    return LineChart(
      LineChartData(
        minY: minT,
        maxY: maxT,
        minX: 0,
        maxX: 23,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, meta) {
                if (val.toInt() % 4 != 0) return const SizedBox.shrink();
                if (val.toInt() >= data.length) return const SizedBox.shrink();
                final t = data[val.toInt()].time;
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(DateFormat('ha').format(t).toLowerCase(), style: TextStyle(color: widget.isDark ? Colors.white70 : Colors.black54, fontSize: 10)),
                );
              },
              reservedSize: 24,
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.orangeAccent,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [Colors.orangeAccent.withValues(alpha: 0.3), Colors.orangeAccent.withValues(alpha: 0.0)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrecipChart(List<HourlyForecast> data) {
    final groups = data.asMap().entries.map((e) {
      final prob = e.value.precipitationProbability.toDouble();
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: prob,
            color: Colors.blueAccent,
            width: 8,
            borderRadius: BorderRadius.circular(4),
          )
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        minY: 0,
        maxY: 100,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, meta) {
                if (val.toInt() % 4 != 0) return const SizedBox.shrink();
                if (val.toInt() >= data.length) return const SizedBox.shrink();
                final t = data[val.toInt()].time;
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(DateFormat('ha').format(t).toLowerCase(), style: TextStyle(color: widget.isDark ? Colors.white70 : Colors.black54, fontSize: 10)),
                );
              },
            ),
          ),
        ),
        barGroups: groups,
      ),
    );
  }

  Widget _buildHumidityChart(List<HourlyForecast> data) {
    final spots = data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.precipitationProbability.toDouble())).toList();

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 100,
        minX: 0,
        maxX: 23,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (val, meta) {
                if (val.toInt() % 4 != 0) return const SizedBox.shrink();
                if (val.toInt() >= data.length) return const SizedBox.shrink();
                final t = data[val.toInt()].time;
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(DateFormat('ha').format(t).toLowerCase(), style: TextStyle(color: widget.isDark ? Colors.white70 : Colors.black54, fontSize: 10)),
                );
              },
              reservedSize: 24,
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.tealAccent,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [Colors.tealAccent.withValues(alpha: 0.3), Colors.tealAccent.withValues(alpha: 0.0)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWindChart(List<HourlyForecast> data) {
    return Container(
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.air, size: 48, color: Colors.blueGrey[300]),
          const SizedBox(height: 16),
          Text('${widget.weatherData.current.windSpeed.toStringAsFixed(1)} km/h', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: widget.isDark ? Colors.white : Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildUVGauge() {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 100,
            height: 100,
            child: CircularProgressIndicator(
              value: 0.7,
              strokeWidth: 12,
              backgroundColor: widget.isDark ? Colors.white12 : Colors.black12,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.purpleAccent),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('7', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: widget.isDark ? Colors.white : Colors.black87)),
              Text('HIGH', style: TextStyle(fontSize: 10, color: widget.isDark ? Colors.white70 : Colors.black54)),
            ],
          )
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.icon, required this.child, required this.isDark});
  final String title;
  final IconData icon;
  final Widget child;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05);
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.1);

    return Container(
      width: 300,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: isDark ? Colors.white70 : Colors.black54),
              const SizedBox(width: 8),
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white70 : Colors.black54,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(child: child),
        ],
      ),
    );
  }
}
