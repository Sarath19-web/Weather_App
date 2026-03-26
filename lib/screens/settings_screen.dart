import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/settings_provider.dart';
import '../../providers/location_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final isDark = settings.isDarkMode;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FB);
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Scaffold(
      backgroundColor: bgColor,
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 64, 24, 16),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Settings',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: textColor,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _SettingsSection(
              title: 'Preferences',
              textColor: textColor,
              isDark: isDark,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Time of Day Theme', style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
                      Text('Force Morning or Night theme', style: TextStyle(color: textColor.withValues(alpha: 0.6), fontSize: 13)),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeOverride>(
                          segments: const [
                            ButtonSegment(value: ThemeOverride.auto, label: Text('Auto')),
                            ButtonSegment(value: ThemeOverride.morning, label: Text('Day')),
                            ButtonSegment(value: ThemeOverride.night, label: Text('Night')),
                          ],
                          selected: {settings.themeOverride},
                          onSelectionChanged: (Set<ThemeOverride> selected) {
                            ref.read(settingsProvider.notifier).setThemeOverride(selected.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, indent: 16, endIndent: 16, color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05)),
                _buildSwitchTile(
                  context,
                  title: 'Dark Mode',
                  subtitle: 'Use dark theme globally',
                  icon: Icons.dark_mode_rounded,
                  value: settings.isDarkMode,
                  onChanged: (val) => ref.read(settingsProvider.notifier).toggleTheme(val),
                  isDark: isDark,
                  textColor: textColor,
                ),
                _buildSwitchTile(
                  context,
                  title: 'Temperature Unit (°C)',
                  subtitle: settings.isCelsius ? 'Celsius is selected' : 'Fahrenheit is selected',
                  icon: Icons.thermostat_rounded,
                  value: settings.isCelsius,
                  onChanged: (val) => ref.read(settingsProvider.notifier).toggleUnit(val),
                  isDark: isDark,
                  textColor: textColor,
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: _SettingsSection(
              title: 'Location & Data',
              textColor: textColor,
              isDark: isDark,
              children: [
                ListTile(
                  leading: Icon(Icons.location_on_rounded, color: isDark ? Colors.blue[300] : Colors.blue[600]),
                  title: Text('Location Permissions', style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
                  subtitle: Text('Manage app tracking', style: TextStyle(color: textColor.withValues(alpha: 0.6))),
                  trailing: Icon(Icons.chevron_right_rounded, color: textColor.withValues(alpha: 0.3)),
                  onTap: () => ref.read(locationProvider.notifier).openAppSettings(),
                ),
                Divider(height: 1, indent: 56, endIndent: 16, color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.sync_rounded, color: isDark ? Colors.blue[300] : Colors.blue[600]),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Auto-refresh Interval', style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
                            Text('Sync weather automatically', style: TextStyle(color: textColor.withValues(alpha: 0.6), fontSize: 13)),
                          ],
                        ),
                      ),
                      DropdownButton<int>(
                        value: settings.refreshInterval,
                        dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                        underline: const SizedBox(),
                        icon: Icon(Icons.arrow_drop_down_rounded, color: textColor.withValues(alpha: 0.5)),
                        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                        items: const [
                          DropdownMenuItem(value: 15, child: Text('15m')),
                          DropdownMenuItem(value: 30, child: Text('30m')),
                          DropdownMenuItem(value: 60, child: Text('1h')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            ref.read(settingsProvider.notifier).setRefreshInterval(val);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }

  Widget _buildSwitchTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isDark,
    required Color textColor,
  }) {
    return Column(
      children: [
        SwitchListTile(
          value: value,
          onChanged: onChanged,
          activeColor: Colors.blue[400],
          secondary: Icon(icon, color: isDark ? Colors.blue[300] : Colors.blue[600]),
          title: Text(title, style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle, style: TextStyle(color: textColor.withValues(alpha: 0.6))),
        ),
        Divider(
          height: 1,
          indent: 56,
          endIndent: 16,
          color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
        ),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children, required this.textColor, required this.isDark});
  final String title;
  final List<Widget> children;
  final Color textColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 12),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: textColor.withValues(alpha: 0.5),
                letterSpacing: 1.0,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05)),
              boxShadow: [
                if (!isDark)
                  BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}
