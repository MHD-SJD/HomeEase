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

class CustomBottomNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<CustomBottomNavBar> createState() => _CustomBottomNavBarState();
}

class _CustomBottomNavBarState extends State<CustomBottomNavBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  int _previousIndex = 0;

  List<_NavItemData> get _items => [
    _NavItemData(
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view_rounded,
      label: LanguageService.tr('nav_home'),
    ),
    _NavItemData(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
      label: LanguageService.tr('nav_requests'),
    ),
    _NavItemData(
      icon: Icons.handyman_outlined,
      selectedIcon: Icons.handyman_rounded,
      label: LanguageService.tr('nav_jobs'),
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
  void initState() {
    super.initState();
    _previousIndex = widget.currentIndex;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _animation =
        Tween<double>(
          begin: widget.currentIndex.toDouble(),
          end: widget.currentIndex.toDouble(),
        ).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
        );
  }

  @override
  void didUpdateWidget(covariant CustomBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _animation =
          Tween<double>(
            begin: _previousIndex.toDouble(),
            end: widget.currentIndex.toDouble(),
          ).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
          );
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double barHeight = 80.0;
    const double baselineY = 18.0;
    const double circleDiameter = 44.0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(left: 12, right: 12, bottom: 10),
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, _) {
            final double currentPos = _animation.value;

            return LayoutBuilder(
              builder: (context, constraints) {
                final double totalWidth = constraints.maxWidth;
                final double itemWidth = totalWidth / _items.length;
                final double activeCenterX = (currentPos + 0.5) * itemWidth;

                final safeIndex = widget.currentIndex.clamp(
                  0,
                  _items.length - 1,
                );

                return SizedBox(
                  height: barHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Custom Curved Background with Wave
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _CurvedNavPainter(
                            activeCenterX: activeCenterX,
                            baselineY: baselineY,
                            fillColor: Colors.white,
                            shadowColor: Colors.black.withValues(alpha: 0.12),
                          ),
                        ),
                      ),

                      // 2. Active Tab Floating Circle Icon
                      Positioned(
                        left: activeCenterX - (circleDiameter / 2),
                        top: 2,
                        child: Container(
                          width: circleDiameter,
                          height: circleDiameter,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.lightMint,
                            border: Border.all(
                              color: AppColors.primaryGreen,
                              width: 3.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryGreen.withValues(
                                  alpha: 0.32,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(
                            _items[safeIndex].selectedIcon,
                            color: AppColors.primaryGreen,
                            size: 22,
                          ),
                        ),
                      ),

                      // 3. Tab Items & Labels
                      Positioned(
                        top: baselineY,
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Row(
                          children: List.generate(_items.length, (index) {
                            final item = _items[index];
                            final bool isSelected =
                                index == widget.currentIndex;

                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => widget.onTap(index),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (isSelected) ...[
                                      // Active state: Space for raised circle + bold label below
                                      const SizedBox(height: 24),
                                      Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10.0,
                                          color: AppColors.darkForest,
                                        ),
                                      ),
                                    ] else ...[
                                      // Inactive state: Modern outlined icon + label
                                      Icon(
                                        item.icon,
                                        color: const Color(0xFF628277),
                                        size: 21,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 10.0,
                                          color: Color(0xFF628277),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _CurvedNavPainter extends CustomPainter {
  final double activeCenterX;
  final double baselineY;
  final Color fillColor;
  final Color shadowColor;

  _CurvedNavPainter({
    required this.activeCenterX,
    required this.baselineY,
    required this.fillColor,
    required this.shadowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double radius = 24.0;
    const double waveWidthHalf = 31.0;
    const double crestWidthHalf = 14.0;
    const double topY = 0.0;

    final double xLeft = (activeCenterX - waveWidthHalf).clamp(
      radius,
      size.width - radius,
    );
    final double xRight = (activeCenterX + waveWidthHalf).clamp(
      radius,
      size.width - radius,
    );
    final double xCrestLeft = activeCenterX - crestWidthHalf;
    final double xCrestRight = activeCenterX + crestWidthHalf;

    final path = Path();

    // Top-left corner
    path.moveTo(0, baselineY + radius);
    path.quadraticBezierTo(0, baselineY, radius, baselineY);

    // Flat line leading up to the wave
    if (xLeft > radius) {
      path.lineTo(xLeft, baselineY);
    }

    // Smooth upward wave around active button
    path.cubicTo(xLeft + 10, baselineY, xCrestLeft - 8, topY, xCrestLeft, topY);

    path.lineTo(xCrestRight, topY);

    // Smooth downward curve back to baseline
    path.cubicTo(
      xCrestRight + 8,
      topY,
      xRight - 10,
      baselineY,
      xRight,
      baselineY,
    );

    // Flat line to top-right corner
    path.lineTo(size.width - radius, baselineY);
    path.quadraticBezierTo(
      size.width,
      baselineY,
      size.width,
      baselineY + radius,
    );

    // Bottom-right corner
    path.lineTo(size.width, size.height - radius);
    path.quadraticBezierTo(
      size.width,
      size.height,
      size.width - radius,
      size.height,
    );

    // Bottom-left corner
    path.lineTo(radius, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - radius);

    path.close();

    // Draw soft drop shadow
    canvas.drawShadow(path, shadowColor, 8.0, false);

    // Fill white navigation body
    final paint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CurvedNavPainter oldDelegate) {
    return oldDelegate.activeCenterX != activeCenterX ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.baselineY != baselineY;
  }
}
