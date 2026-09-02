import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
//  AuthPageIndicator — Animated Pill & Dot Bar
// ─────────────────────────────────────────────
class AuthPageIndicator extends StatelessWidget {
  final int activeIndex; // 0 = Welcome, 1 = Login, 2 = Signup
  final Color activeColor;
  final Color inactiveColor;
  final ValueChanged<int>? onTap;

  const AuthPageIndicator({
    super.key,
    required this.activeIndex,
    this.activeColor = Colors.white,
    this.inactiveColor = const Color(0x66FFFFFF),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final isActive = activeIndex == index;
        return GestureDetector(
          onTap: onTap != null ? () => onTap!(index) : null,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 6.0),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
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
