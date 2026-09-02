<<<<<<< HEAD
<<<<<<< HEAD
import 'package:flutter/material.dart';
=======
﻿import 'package:flutter/material.dart';
>>>>>>> 33c4d7e (comit 3)
=======
import 'package:flutter/material.dart';
>>>>>>> fa88c79 (comit 4)

// ─────────────────────────────────────────────────────────────────────────────
//  WaterDropNavBar — floating dark-pill bottom navigation bar
//
//  Usage:
//    WaterDropNavBar(
//      currentIndex: _navIndex,
//      onTap: (i) => setState(() => _navIndex = i),
//    )
// ─────────────────────────────────────────────────────────────────────────────

const _kPillColor  = Color(0xFF1B3A2D);
const _kBubbleSize = 52.0;
const _kNavHeight  = 68.0;

class WaterDropNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const WaterDropNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _activeIcons = [
    Icons.home_rounded,
<<<<<<< HEAD
<<<<<<< HEAD
    Icons.groups_rounded,
=======
    Icons.grid_view_rounded,
>>>>>>> 33c4d7e (comit 3)
=======
    Icons.groups_rounded,
>>>>>>> fa88c79 (comit 4)
    Icons.calendar_month_rounded,
    Icons.person_rounded,
  ];

  static const _inactiveIcons = [
    Icons.home_outlined,
<<<<<<< HEAD
<<<<<<< HEAD
    Icons.groups_outlined,
=======
    Icons.grid_view_outlined,
>>>>>>> 33c4d7e (comit 3)
=======
    Icons.groups_outlined,
>>>>>>> fa88c79 (comit 4)
    Icons.calendar_month_outlined,
    Icons.person_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.transparent,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 6, 32, 14),
          child: Container(
            height: _kNavHeight,
            decoration: BoxDecoration(
              color:        _kPillColor,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color:      Colors.black.withValues(alpha: 0.28),
                  blurRadius: 24,
                  offset:     const Offset(0, 8),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (ctx, box) {
                final slotW   = box.maxWidth / _activeIcons.length;
                final bubbleX = slotW * currentIndex + (slotW - _kBubbleSize) / 2;

                return Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 380),
                      curve:    Curves.elasticOut,
                      left:     bubbleX,
                      top:      (_kNavHeight - _kBubbleSize) / 2,
                      child: Container(
                        width:  _kBubbleSize,
                        height: _kBubbleSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.95),
                              Colors.white.withValues(alpha: 0.75),
                            ],
                            center: const Alignment(-0.3, -0.4),
                            radius: 0.85,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:        Colors.white.withValues(alpha: 0.35),
                              blurRadius:   12,
                              spreadRadius: 1,
                            ),
                            BoxShadow(
                              color:      Colors.black.withValues(alpha: 0.18),
                              blurRadius: 8,
                              offset:     const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(_activeIcons.length, (i) {
                        final on = currentIndex == i;
                        return Expanded(
                          child: GestureDetector(
                            onTap:    () => onTap(i),
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox(
                              height: _kNavHeight,
                              child: Center(
                                child: AnimatedSwitcher(
                                  duration:       const Duration(milliseconds: 260),
                                  switchInCurve:  Curves.easeOutBack,
                                  switchOutCurve: Curves.easeIn,
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(scale: anim, child: child),
                                  child: Icon(
                                    on ? _activeIcons[i] : _inactiveIcons[i],
                                    key:   ValueKey('nav_icon_${i}_$on'),
                                    size:  24,
                                    color: on
                                        ? _kPillColor
                                        : Colors.white.withValues(alpha: 0.65),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
