import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ThemeOverride { auto, morning, night }

class SettingsState {
  final bool isDarkMode;
  final bool isCelsius;
  final int refreshInterval;
  final ThemeOverride themeOverride;

  const SettingsState({
    this.isDarkMode = true,
    this.isCelsius = true,
    this.refreshInterval = 30,
    this.themeOverride = ThemeOverride.auto,
  });

  SettingsState copyWith({
    bool? isDarkMode,
    bool? isCelsius,
    int? refreshInterval,
    ThemeOverride? themeOverride,
  }) {
    return SettingsState(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      isCelsius: isCelsius ?? this.isCelsius,
      refreshInterval: refreshInterval ?? this.refreshInterval,
      themeOverride: themeOverride ?? this.themeOverride,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(const SettingsState()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final overrideIndex = prefs.getInt('themeOverride') ?? 0;
    
    state = state.copyWith(
      isDarkMode: prefs.getBool('isDarkMode') ?? true,
      isCelsius: prefs.getBool('isCelsius') ?? true,
      refreshInterval: prefs.getInt('refreshInterval') ?? 30,
      themeOverride: ThemeOverride.values[overrideIndex],
    );
  }

  Future<void> toggleTheme(bool isDark) async {
    state = state.copyWith(isDarkMode: isDark);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', isDark);
  }

  Future<void> toggleUnit(bool celsius) async {
    state = state.copyWith(isCelsius: celsius);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isCelsius', celsius);
  }

  Future<void> setRefreshInterval(int minutes) async {
    state = state.copyWith(refreshInterval: minutes);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('refreshInterval', minutes);
  }

  Future<void> setThemeOverride(ThemeOverride override) async {
    state = state.copyWith(themeOverride: override);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeOverride', override.index);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});
