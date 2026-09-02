import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';

// ─────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────
const _kThemeGreen  = Color(0xFF1B4D3E);
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kLightGreen  = Color(0xFF40916C);
const _kTextDark    = Color(0xFF1A3C5E);
const _kSubtext     = Color(0xFF8FA3B1);
const _kCardBg      = Colors.white;

class VeryFirstPage extends StatefulWidget {
  final bool isEmbedded;
  final VoidCallback? onContinue;

  const VeryFirstPage({
    super.key,
    this.isEmbedded = false,
    this.onContinue,
  });

  @override
  State<VeryFirstPage> createState() => _VeryFirstPageState();
}

class _VeryFirstPageState extends State<VeryFirstPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _goToWelcome() {
    if (widget.onContinue != null) {
      widget.onContinue!();
    } else {
      Navigator.pushNamed(context, AppRoutes.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _kCardBg,
      body: Stack(
        children: [
          // ── 1. Top Wave Art Area ───────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height * 0.64,
            child: ClipPath(
              clipper: _LargeWaveClipper(),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_kThemeGreen, _kHeaderGreen, _kLightGreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: CustomPaint(
                  painter: _VeryFirstTopoPainter(),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.favorite_rounded, color: Colors.white, size: 16),
                                SizedBox(width: 6),
                                Text(
                                  'CareConnect',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── 2. Bottom Content (Welcome & Continue) ──
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: FadeTransition(
                opacity: _fade,
                child: SlideTransition(
                  position: _slide,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Title: Welcome
                        const Text(
                          'Welcome',
                          style: TextStyle(
                            color: _kTextDark,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Subtitle
                        const Text(
                          'Find verified professional caregivers, track vital health routines, and support your loved ones effortlessly.',
                          style: TextStyle(
                            color: _kSubtext,
                            fontSize: 14,
                            height: 1.45,
                            fontWeight: FontWeight.w400,
                          ),
                        ),

                        const SizedBox(height: 38),

                        // Continue Action (Text + Circular Arrow Button)
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: _goToWelcome,
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Continue',
                                  style: TextStyle(
                                    color: _kHeaderGreen,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: _kHeaderGreen,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: _kHeaderGreen.withValues(alpha: 0.35),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Large S-Curve Wave Clipper
// ─────────────────────────────────────────────
class _LargeWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.82);

    final firstControlPoint = Offset(size.width * 0.28, size.height * 0.76);
    final firstEndPoint     = Offset(size.width * 0.54, size.height * 0.90);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    final secondControlPoint = Offset(size.width * 0.82, size.height * 1.04);
    final secondEndPoint     = Offset(size.width, size.height * 0.78);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

// ─────────────────────────────────────────────
//  Topographic Wave Pattern Painter
// ─────────────────────────────────────────────
class _VeryFirstTopoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Ribbon Wave Flow Lines
    final ribbonPaint1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final ribbonPaint2 = Paint()
      ..color = const Color(0xFF40916C).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    final path1 = Path()
      ..moveTo(-size.width * 0.1, size.height * 0.25)
      ..cubicTo(
        size.width * 0.3, size.height * 0.08,
        size.width * 0.6, size.height * 0.75,
        size.width * 1.1, size.height * 0.40,
      );
    canvas.drawPath(path1, ribbonPaint2);
    canvas.drawPath(path1, ribbonPaint1);

    final path2 = Path()
      ..moveTo(-size.width * 0.05, size.height * 0.55)
      ..cubicTo(
        size.width * 0.35, size.height * 0.35,
        size.width * 0.7, size.height * 0.85,
        size.width * 1.15, size.height * 0.65,
      );
    canvas.drawPath(path2, ribbonPaint1);

    // Organic Topographic concentric rings
    final topoPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final center = Offset(size.width * 0.72, size.height * 0.38);
    for (int i = 1; i <= 8; i++) {
      final radiusX = i * 44.0;
      final radiusY = i * 30.0;
      final rect = Rect.fromCenter(center: center, width: radiusX * 2, height: radiusY * 2);
      canvas.drawOval(rect, topoPaint);
    }

    final center2 = Offset(size.width * 0.18, size.height * 0.22);
    for (int i = 1; i <= 5; i++) {
      final radiusX = i * 40.0;
      final radiusY = i * 26.0;
      final rect = Rect.fromCenter(center: center2, width: radiusX * 2, height: radiusY * 2);
      canvas.drawOval(rect, topoPaint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
