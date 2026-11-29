import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class GroundSenseBottomBarItem {
  final IconData icon;
  final IconData? activeIcon;
  final String label;

  const GroundSenseBottomBarItem({
    required this.icon,
    this.activeIcon,
    required this.label,
  });
}

class GroundSenseBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<GroundSenseBottomBarItem>? items;

  const GroundSenseBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.items,
  });

  static const defaultItems = [
    GroundSenseBottomBarItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    GroundSenseBottomBarItem(
      icon: Icons.location_on_outlined,
      activeIcon: Icons.location_on_rounded,
      label: 'Field Map',
    ),
    GroundSenseBottomBarItem(
      icon: Icons.water_drop_outlined,
      activeIcon: Icons.water_drop_rounded,
      label: 'Readings',
    ),
    GroundSenseBottomBarItem(
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
      label: 'Criteria',
    ),
    GroundSenseBottomBarItem(
      icon: Icons.menu_rounded,
      activeIcon: Icons.menu_rounded,
      label: 'Menu',
    ),
  ];

  static const viewerItems = [
    GroundSenseBottomBarItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    GroundSenseBottomBarItem(
      icon: Icons.location_on_outlined,
      activeIcon: Icons.location_on_rounded,
      label: 'Field Map',
    ),
    GroundSenseBottomBarItem(
      icon: Icons.water_drop_outlined,
      activeIcon: Icons.water_drop_rounded,
      label: 'Readings',
    ),
    GroundSenseBottomBarItem(
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
      label: 'Criteria',
    ),
  ];

  static const operatorItems = defaultItems;

  @override
  Widget build(BuildContext context) {
    final navItems = items ?? defaultItems;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.bottomBarBg,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [
              BoxShadow(
                color: Color(0x35033323),
                blurRadius: 22,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(navItems.length, (index) {
              final isSelected = index == currentIndex;
              final item = navItems[index];

              return InkWell(
                onTap: () => onTap(index),
                borderRadius: BorderRadius.circular(24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: isSelected ? 46 : 42,
                  height: isSelected ? 46 : 42,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.bottomBarActive
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isSelected ? (item.activeIcon ?? item.icon) : item.icon,
                    size: isSelected ? 22 : 21,
                    color: isSelected
                        ? Colors.white
                        : AppColors.bottomBarInactive,
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
