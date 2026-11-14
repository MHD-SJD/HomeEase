import 'package:flutter/material.dart';

import '../services/language_service.dart';
import '../theme/app_colors.dart';

class _NavItemData {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavItemData({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  List<_NavItemData> get _items => [
    _NavItemData(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: LanguageService.tr('nav_home'),
    ),
    _NavItemData(
      icon: Icons.work_outline_rounded,
      selectedIcon: Icons.work_rounded,
      label: LanguageService.tr('nav_jobs'),
    ),
    _NavItemData(
      icon: Icons.home_repair_service_outlined,
      selectedIcon: Icons.home_repair_service_rounded,
      label: LanguageService.tr('nav_services'),
    ),
    _NavItemData(
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
      label: LanguageService.tr('nav_earnings'),
    ),
    _NavItemData(
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      label: LanguageService.tr('nav_profile'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final selectedIndex = currentIndex.clamp(0, items.length - 1);
    const inactiveColor = Color(0xFF53656D);
    const duration = Duration(milliseconds: 280);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFA),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
            boxShadow: [
              BoxShadow(
                color: AppColors.darkForest.withValues(alpha: 0.09),
                blurRadius: 24,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / items.length;
                return SizedBox(
                  height: 48,
                  child: Stack(
                    children: [
                      AnimatedPositionedDirectional(
                        duration: duration,
                        curve: Curves.easeInOutCubic,
                        start: selectedIndex * itemWidth,
                        top: 0,
                        bottom: 0,
                        width: itemWidth,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF00B878),
                                Color(0xFF14604C),
                                AppColors.richForest,
                              ],
                              stops: [0, 0.48, 1],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryGreen.withValues(
                                  alpha: 0.28,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        children: List.generate(items.length, (index) {
                          final item = items[index];
                          final isSelected = index == selectedIndex;
                          final color = isSelected
                              ? Colors.white
                              : inactiveColor;
                          return Expanded(
                            child: Semantics(
                              selected: isSelected,
                              button: true,
                              label: item.label,
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => onTap(index),
                                  borderRadius: BorderRadius.circular(28),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          isSelected
                                              ? item.selectedIcon
                                              : item.icon,
                                          size: 21,
                                          color: color,
                                        ),
                                        const SizedBox(height: 3),
                                        Flexible(
                                          child: Text(
                                            item.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 10,
                                              height: 1.2,
                                              fontWeight: isSelected
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                              color: color,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
