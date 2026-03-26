import 'package:flutter/material.dart';

class CustomBottomNavBar extends StatelessWidget {
  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.activeColor = Colors.blue,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 32,
      left: 32,
      right: 32,
      child: SafeArea(
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                isActive: currentIndex == 0,
                onTap: () => onTap(0),
                activeColor: activeColor,
              ),
              _NavItem(
                icon: Icons.calendar_today_rounded,
                isActive: currentIndex == 1,
                onTap: () => onTap(1),
                activeColor: activeColor,
              ),
              _NavItem(
                icon: Icons.map_rounded,
                isActive: currentIndex == 2,
                onTap: () => onTap(2),
                activeColor: activeColor,
              ),
              _NavItem(
                icon: Icons.auto_awesome_rounded,
                isActive: currentIndex == 3,
                onTap: () => onTap(3),
                activeColor: activeColor,
              ),
              _NavItem(
                icon: Icons.settings_rounded,
                isActive: currentIndex == 4,
                onTap: () => onTap(4),
                activeColor: activeColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.isActive,
    required this.onTap,
    required this.activeColor,
  });

  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final bgColor = isActive ? activeColor : Colors.transparent;
    final iconColor = isActive ? Colors.white : Colors.white54;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
        ),
        child: AnimatedScale(
          scale: isActive ? 1.1 : 1.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          child: Icon(icon, color: iconColor, size: 24),
        ),
      ),
    );
  }
}
