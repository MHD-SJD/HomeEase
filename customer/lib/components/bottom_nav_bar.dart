import 'dart:math';
import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  WaterDropNavBar — floating dark-pill bottom navigation bar
//  with a smooth curved notch / cradle cutout around the center "+" button.
//  The navbar and green "+" button have a dedicated gap so they never touch.
// ─────────────────────────────────────────────────────────────────────────────

const _kPillColor       = Color(0xFF0B132B); // Deep Midnight Navy
const _kPlusAmberTop    = Color(0xFFF59E0B); // Warm Amber highlight
const _kPlusAmberBottom = Color(0xFFD97706); // Rich Amber Orange
const _kBubbleSkyTop    = Color(0xFFD4F1FA); // Soft Bright Sky Cyan tint
const _kBubbleSkyBottom = Color(0xFFA7E3F5); // Bright Sky Cyan tint
const _kBubbleSize      = 56.0;
const _kPillTop         = 14.0;
const _kPillHeight      = 68.0;
const _kTotalHeight     = 86.0;
const _kBtnRadius       = 27.0; // 54x54 button
const _kNotchGap        = 7.5;  // 7.5px gap so button and navbar never touch

class WaterDropNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  /// Called when the centre "+" button is tapped.
  final VoidCallback? onPlusTap;

  const WaterDropNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onPlusTap,
  });

  // 4 original nav items (2 left, 2 right of the center "+")
  static const _activeIcons = [
    Icons.home_rounded,
    Icons.groups_rounded,
    Icons.calendar_month_rounded,
    Icons.person_rounded,
  ];

  static const _inactiveIcons = [
    Icons.home_outlined,
    Icons.groups_outlined,
    Icons.calendar_month_outlined,
    Icons.person_outline_rounded,
  ];

  static const _labels = [
    'Home',
    'Providers',
    'Bookings',
    'Profile',
  ];

  @override
  State<WaterDropNavBar> createState() => _WaterDropNavBarState();
}

class _WaterDropNavBarState extends State<WaterDropNavBar> {
  bool _plusPressed = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.transparent,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
          child: SizedBox(
            height: _kTotalHeight,
            child: LayoutBuilder(
              builder: (ctx, box) {
                final totalW = box.maxWidth;
                final slotW = totalW / 5;

                // Map currentIndex (0..3) across the 4 real tabs (skipping center slot 2)
                final slotIndex = widget.currentIndex < 2
                    ? widget.currentIndex
                    : widget.currentIndex + 1;
                final bubbleX =
                    slotW * slotIndex + (slotW - _kBubbleSize) / 2;

                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    // ── 1. Notched Pill Background ─────────────────────────────
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _NotchedPillPainter(
                          color: _kPillColor,
                          pillTop: _kPillTop,
                          pillHeight: _kPillHeight,
                          btnRadius: _kBtnRadius,
                          gap: _kNotchGap,
                          rCorner: 32.0,
                        ),
                      ),
                    ),

                    // ── 2. Animated White Active Bubble ─────────────────────────
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.elasticOut,
                      left: bubbleX,
                      top: _kPillTop + (_kPillHeight - _kBubbleSize) / 2,
                      child: Container(
                        width: _kBubbleSize,
                        height: _kBubbleSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(
                            colors: [
                              _kBubbleSkyTop,
                              _kBubbleSkyBottom,
                            ],
                            center: Alignment(-0.3, -0.4),
                            radius: 0.85,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF5BC0DE).withValues(alpha: 0.35),
                              blurRadius: 12,
                              spreadRadius: 1,
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── 3. 5-Slot Nav Items Row (Center slot 2 is transparent) ──
                    Positioned(
                      left: 0,
                      right: 0,
                      top: _kPillTop,
                      height: _kPillHeight,
                      child: Row(
                        children: List.generate(5, (slotIdx) {
                          if (slotIdx == 2) {
                            // Center slot — space for the cutout notch & button
                            return const Expanded(child: SizedBox.shrink());
                          }

                          final navIdx = slotIdx < 2 ? slotIdx : slotIdx - 1;
                          final on = widget.currentIndex == navIdx;

                          return Expanded(
                            child: GestureDetector(
                              onTap: () => widget.onTap(navIdx),
                              behavior: HitTestBehavior.opaque,
                              child: SizedBox(
                                height: _kPillHeight,
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 260),
                                        switchInCurve: Curves.easeOutBack,
                                        switchOutCurve: Curves.easeIn,
                                        transitionBuilder: (child, anim) =>
                                            ScaleTransition(
                                                scale: anim, child: child),
                                        child: Icon(
                                          on
                                              ? WaterDropNavBar._activeIcons[navIdx]
                                              : WaterDropNavBar._inactiveIcons[navIdx],
                                          key: ValueKey('nav_icon_${navIdx}_$on'),
                                          size: 21,
                                          color: on
                                              ? _kPillColor
                                              : Colors.white.withValues(alpha: 0.72),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        WaterDropNavBar._labels[navIdx],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          height: 1.0,
                                          fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                                          color: on
                                              ? _kPillColor
                                              : Colors.white.withValues(alpha: 0.72),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                    // ── 4. Rich Amber Orange "+" Button Floating Inside the Notch ──
                    Positioned(
                      top: 4,
                      child: GestureDetector(
                        onTapDown: (_) => setState(() => _plusPressed = true),
                        onTapUp: (_) => setState(() => _plusPressed = false),
                        onTapCancel: () => setState(() => _plusPressed = false),
                        onTap: widget.onPlusTap,
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedScale(
                          scale: _plusPressed ? 0.90 : 1.0,
                          duration: const Duration(milliseconds: 120),
                          curve: Curves.easeInOut,
                          child: Container(
                            width: _kBtnRadius * 2,
                            height: _kBtnRadius * 2,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [
                                  _kPlusAmberTop,
                                  _kPlusAmberBottom,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _kPlusAmberBottom.withValues(alpha: 0.45),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.22),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ),
                        ),
                      ),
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

// ─────────────────────────────────────────────────────────────────────────────
//  Custom Painter that draws the pill with a smooth concave cradle notch
// ─────────────────────────────────────────────────────────────────────────────
class _NotchedPillPainter extends CustomPainter {
  final Color color;
  final double pillTop;
  final double pillHeight;
  final double btnRadius;
  final double gap;
  final double rCorner;

  _NotchedPillPainter({
    required this.color,
    required this.pillTop,
    required this.pillHeight,
    required this.btnRadius,
    required this.gap,
    this.rCorner = 32.0,
  });

  Path _buildNotchedPath(Size size) {
    final double w = size.width;
    final double cx = w / 2;
    // Button top is at 4.0, radius is btnRadius => cy is 4.0 + btnRadius (31.0)
    final double cy = 4.0 + btnRadius;
    final double rCutout = btnRadius + gap;
    const double rLip = 10.0;

    final double cyLip = pillTop + rLip;
    final double d = rCutout + rLip;
    final double dy = cy - cyLip;
    final double dx = sqrt(max(0.0, d * d - dy * dy));
    final double alpha = atan2(dy, dx);

    final Path path = Path();
    path.moveTo(rCorner, pillTop);
    path.lineTo(cx - dx, pillTop);

    // Left lip: convex curve down into notch
    path.arcTo(
      Rect.fromCircle(center: Offset(cx - dx, cyLip), radius: rLip),
      -pi / 2,
      pi / 2 + alpha,
      false,
    );

    // Center cutout: concave cradle sweeping around the button
    path.arcTo(
      Rect.fromCircle(center: Offset(cx, cy), radius: rCutout),
      pi - alpha,
      -(pi - 2 * alpha),
      false,
    );

    // Right lip: convex curve back up to horizontal edge
    path.arcTo(
      Rect.fromCircle(center: Offset(cx + dx, cyLip), radius: rLip),
      pi - alpha,
      pi / 2 + alpha,
      false,
    );

    // Top-right corner
    path.lineTo(w - rCorner, pillTop);
    path.arcTo(
      Rect.fromCircle(
          center: Offset(w - rCorner, pillTop + rCorner), radius: rCorner),
      -pi / 2,
      pi / 2,
      false,
    );

    // Right edge & bottom-right corner
    path.lineTo(w, pillTop + pillHeight - rCorner);
    path.arcTo(
      Rect.fromCircle(
          center: Offset(w - rCorner, pillTop + pillHeight - rCorner),
          radius: rCorner),
      0,
      pi / 2,
      false,
    );

    // Bottom edge & bottom-left corner
    path.lineTo(rCorner, pillTop + pillHeight);
    path.arcTo(
      Rect.fromCircle(
          center: Offset(rCorner, pillTop + pillHeight - rCorner),
          radius: rCorner),
      pi / 2,
      pi / 2,
      false,
    );

    // Left edge & top-left corner
    path.lineTo(0, pillTop + rCorner);
    path.arcTo(
      Rect.fromCircle(
          center: Offset(rCorner, pillTop + rCorner), radius: rCorner),
      pi,
      pi / 2,
      false,
    );

    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildNotchedPath(size);

    // Soft drop shadow
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.30), 16.0, true);

    // Fill with dark green pill color
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Subtle edge highlight stroke for premium look
    final strokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _NotchedPillPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.pillTop != pillTop ||
        oldDelegate.pillHeight != pillHeight ||
        oldDelegate.btnRadius != btnRadius ||
        oldDelegate.gap != gap;
  }
}
