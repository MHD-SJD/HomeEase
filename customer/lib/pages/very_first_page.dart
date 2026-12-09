import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../services/theme_service.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens via ThemeService
// ─────────────────────────────────────────────
const _kThemeGreen  = Color(0xFF0B132B);
const _kHeaderGreen = Color(0xFF1C2541);
const _kLightGreen  = Color(0xFF3A506B);
Color get _kTextDark => ThemeService.instance.text;
Color get _kSubtext  => ThemeService.instance.subtext;
Color get _kCardBg   => ThemeService.instance.bg;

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
      duration: const Duration(milliseconds: 750),
    )..forward();
    _fade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.85, curve: Curves.easeOut),
    );
    _slide = Tween<Offset>(begin: const Offset(0, 0.35), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutQuart));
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
    final heroHeight = size.height * 0.60;

    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) => Scaffold(
        backgroundColor: _kCardBg,
        body: Stack(
        children: [
          // ── 1. Top Hero Image with Curved Cave/Wave Bottom ──
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: heroHeight,
            child: ClipPath(
              clipper: _SmoothCaveClipper(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Hero Team Image
                  Image.asset(
                    'lib/images/team.png',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -0.2),
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_kThemeGreen, _kHeaderGreen, _kLightGreen],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.groups_rounded,
                            size: 80,
                            color: Colors.white24,
                          ),
                        ),
                      );
                    },
                  ),

                  // Soft Gradient Vignette at Bottom
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 80,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            _kThemeGreen.withValues(alpha: 0.6),
                            _kThemeGreen,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Flow Ribbon Lines Overlay
                  CustomPaint(
                    painter: _SmoothWavePainter(),
                  ),

                  // Top CareConnect Pill Badge
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.32),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.asset(
                                  'lib/images/logoNew.jpeg',
                                  width: 16,
                                  height: 16,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.home_rounded,
                                    color: Color(0xFF3ECFCF),
                                    size: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Home Ease',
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
                      ),
                    ),
                  ),
                ],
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
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 38),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Title: Welcome
                        Text(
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
                        Text(
                          'Find verified professional caregivers, nurses, and healthcare specialists for your loved ones.',
                          style: TextStyle(
                            color: _kSubtext,
                            fontSize: 14,
                            height: 1.45,
                            fontWeight: FontWeight.w400,
                          ),
                        ),

                        const SizedBox(height: 32),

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
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Smooth Cave Bottom Clipper
// ─────────────────────────────────────────────
class _SmoothCaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.90);

    final firstControlPoint = Offset(size.width * 0.28, size.height * 0.82);
    final firstEndPoint     = Offset(size.width * 0.54, size.height * 0.93);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    final secondControlPoint = Offset(size.width * 0.82, size.height * 1.04);
    final secondEndPoint     = Offset(size.width, size.height * 0.88);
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
//  Smooth Wave Ribbon Lines Painter
// ─────────────────────────────────────────────
class _SmoothWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ribbonPaint1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final ribbonPaint2 = Paint()
      ..color = const Color(0xFF3A506B).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    final path1 = Path()
      ..moveTo(-size.width * 0.1, size.height * 0.82)
      ..cubicTo(
        size.width * 0.3, size.height * 0.74,
        size.width * 0.65, size.height * 0.96,
        size.width * 1.1, size.height * 0.85,
      );
    canvas.drawPath(path1, ribbonPaint2);
    canvas.drawPath(path1, ribbonPaint1);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
