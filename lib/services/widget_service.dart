import 'package:home_widget/home_widget.dart';
import '../models/weather_data.dart';
import '../models/location_data.dart';
import '../theme/weather_theme_manager.dart';

class WidgetService {
  static const String androidWidgetName = 'WeatherWidgetProvider';
  static const String iosWidgetName = 'WeatherWidget';

  static Future<void> init() async {
    await HomeWidget.setAppGroupId('group.weatherapp'); // Replace for real iOS app group
  }

  static Future<void> updateWidgetData(LocationData location, WeatherData weather) async {
    final conditionCode = weather.current.weatherCode;
    final isDay = DateTime.now().hour > 6 && DateTime.now().hour < 18;
    final theme = WeatherThemeManager.getThemeFromCode(conditionCode, isDay);

    await HomeWidget.saveWidgetData<String>('location_name', location.address ?? 'Unknown Location');
    await HomeWidget.saveWidgetData<String>('temperature', '${weather.current.temperature.round()}°');
    await HomeWidget.saveWidgetData<String>('condition', theme.conditionName);
    await HomeWidget.saveWidgetData<String>('icon', theme.condition.name);

    await HomeWidget.updateWidget(
      name: androidWidgetName,
      iOSName: iosWidgetName,
    );
  }
}
