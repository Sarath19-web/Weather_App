import 'package:flutter/material.dart';

enum PermissionViewType { denied, permanentlyDenied, serviceDisabled }

class PermissionView extends StatelessWidget {
  const PermissionView({
    super.key,
    required this.type,
    required this.onPrimaryAction,
    required this.onRetry,
  });

  final PermissionViewType type;

  /// Primary CTA: opens settings or requests permission.
  final VoidCallback onPrimaryAction;

  /// Re-runs the location resolution flow.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme  = Theme.of(context);
    final colors = theme.colorScheme;

    final config = _config(type);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(config.icon, size: 72, color: colors.primary),
            const SizedBox(height: 24),
            Text(
              config.title,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              config.body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: onPrimaryAction,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(config.primaryLabel),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  _PermissionConfig _config(PermissionViewType type) => switch (type) {
        PermissionViewType.denied => const _PermissionConfig(
            icon: Icons.location_off_outlined,
            title: 'Location Access Required',
            body:
                'Weather needs your location to show current conditions. '
                'Tap below to grant access.',
            primaryLabel: 'Allow Location',
          ),
        PermissionViewType.permanentlyDenied => const _PermissionConfig(
            icon: Icons.lock_outline,
            title: 'Permission Permanently Denied',
            body:
                'Location permission has been permanently denied. '
                'Open app settings to enable it manually.',
            primaryLabel: 'Open Settings',
          ),
        PermissionViewType.serviceDisabled => const _PermissionConfig(
            icon: Icons.gps_off_outlined,
            title: 'Location Services Off',
            body:
                'Location services are disabled on your device. '
                'Enable GPS to continue.',
            primaryLabel: 'Open Location Settings',
          ),
      };
}

final class _PermissionConfig {
  const _PermissionConfig({
    required this.icon,
    required this.title,
    required this.body,
    required this.primaryLabel,
  });

  final IconData icon;
  final String title;
  final String body;
  final String primaryLabel;
}
