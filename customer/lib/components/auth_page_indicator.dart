import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
//  AuthPageIndicator — Animated Sliding Pill & Dot Bar
// ─────────────────────────────────────────────
class AuthPageIndicator extends StatelessWidget {
  final int activeIndex;
  final int itemCount;
  final Color activeColor;
  final Color inactiveColor;
  final ValueChanged<int>? onTap;

  const AuthPageIndicator({
    super.key,
    required this.activeIndex,
    this.itemCount = 4,
    this.activeColor = Colors.white,
    this.inactiveColor = const Color(0x55FFFFFF),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(itemCount, (index) {
        final isActive = activeIndex == index;
        return GestureDetector(
          onTap: onTap != null ? () => onTap!(index) : null,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 6.0),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              width: isActive ? 26 : 6,
              height: 5.5,
              decoration: BoxDecoration(
                color: isActive ? activeColor : inactiveColor,
                borderRadius: BorderRadius.circular(3),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: activeColor.withValues(alpha: 0.35),
                          blurRadius: 6,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        );
      }),
    );
  }
}
