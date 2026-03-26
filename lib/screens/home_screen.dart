import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/location_provider.dart';
import '../providers/weather_provider.dart';
import '../providers/settings_provider.dart';
import 'widgets/error_view.dart';
import 'widgets/loading_view.dart';
import 'widgets/permission_view.dart';
import 'widgets/weather_display.dart';
import 'widgets/custom_bottom_nav_bar.dart';
import '../theme/weather_theme_manager.dart';
import 'forecast_screen.dart';
import 'map_screen.dart';
import 'updates_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(locationProvider.notifier).resolve();
    });
  }

  @override
  Widget build(BuildContext context) {
    final locationState = ref.watch(locationProvider);
    final weatherState  = ref.watch(weatherProvider);

    ref.listen<LocationState>(locationProvider, (_, next) {
      if (next is LocationSuccess) {
        ref.read(weatherProvider.notifier).fetch(next.data);
      }
    });

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: Colors.black, 
      body: _buildBody(locationState, weatherState),
    );
  }

  Widget _buildBody(LocationState locationState, WeatherState weatherState) {
    if (locationState is LocationInitial || locationState is LocationLoading) {
      return const LoadingView(message: 'Detecting your location...');
    }

    if (locationState is LocationServiceOff) {
      return PermissionView(
        type: PermissionViewType.serviceDisabled,
        onPrimaryAction: () => ref.read(locationProvider.notifier).openLocationSettings(),
        onRetry: () => ref.read(locationProvider.notifier).resolve(),
      );
    }

    if (locationState is LocationPermissionDenied) {
      return PermissionView(
        type: PermissionViewType.denied,
        onPrimaryAction: () => ref.read(locationProvider.notifier).refresh(),
        onRetry:         () => ref.read(locationProvider.notifier).resolve(),
      );
    }

    if (locationState is LocationPermissionPermanentDenied) {
      return PermissionView(
        type: PermissionViewType.permanentlyDenied,
        onPrimaryAction: () => ref.read(locationProvider.notifier).openAppSettings(),
        onRetry: () => ref.read(locationProvider.notifier).resolve(),
      );
    }

    if (locationState is LocationFailedState) {
      return ErrorView(
        failure: locationState.failure,
        onRetry: () => ref.read(locationProvider.notifier).resolve(),
      );
    }

    if (weatherState is WeatherInitial || weatherState is WeatherLoading) {
      return const LoadingView(message: 'Fetching weather data...');
    }

    if (weatherState is WeatherFailedState) {
      return ErrorView(
        failure: weatherState.failure,
        onRetry: () {
          if (locationState is LocationSuccess) {
            ref.read(weatherProvider.notifier).fetch(locationState.data);
          }
        },
      );
    }

    if (weatherState is WeatherSuccess && locationState is LocationSuccess) {
      final settings = ref.watch(settingsProvider);
      final isDay = settings.themeOverride == ThemeOverride.morning 
          ? true 
          : (settings.themeOverride == ThemeOverride.night 
              ? false 
              : DateTime.now().hour > 6 && DateTime.now().hour < 18);
              
      final theme = WeatherThemeManager.getThemeFromCode(weatherState.data.current.weatherCode, isDay);
      final activeColor = theme.backgroundGradients.first;

      return Stack(
        fit: StackFit.expand,
        children: [
          IndexedStack(
            index: _currentIndex,
            children: [
              WeatherDisplay(weatherData: weatherState.data, locationData: locationState.data, isDay: isDay),
              ForecastScreen(weatherData: weatherState.data, locationData: locationState.data),
              MapScreen(weatherData: weatherState.data, locationData: locationState.data),
              UpdatesScreen(weatherData: weatherState.data),
              const SettingsScreen(),
            ],
          ),
          CustomBottomNavBar(
            currentIndex: _currentIndex,
            activeColor: activeColor,
            onTap: (idx) {
              HapticFeedback.lightImpact();
              if (idx == 0 && _currentIndex == 0) {
                ref.read(locationProvider.notifier).refresh();
              }
              setState(() => _currentIndex = idx);
            },
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }
}
