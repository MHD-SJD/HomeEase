import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../components/auth_page_indicator.dart';

// ─────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────
const _kThemeGreen  = Color(0xFF1B4D3E);
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kLightGreen  = Color(0xFF40916C);

class WelcomePage extends StatefulWidget {
  final bool isEmbedded;
  final VoidCallback? onBack;
  final VoidCallback? onSignUp;
  final VoidCallback? onLogin;

  const WelcomePage({
    super.key,
    this.isEmbedded = false,
    this.onBack,
    this.onSignUp,
    this.onLogin,
  });

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kThemeGreen,
      body: Stack(
        children: [
          // ── 1. Top Wave Art Background Painter ─────
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_kThemeGreen, _kHeaderGreen, Color(0xFF173D2F)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: CustomPaint(
                painter: _OrganicWavePatternPainter(),
              ),
            ),
          ),

          // ── 2. Content Column ──────────────────────
          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                  child: Column(
                    children: [
                      // Top Bar: Back button + Brand Pill
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () {
                              if (widget.onBack != null) {
                                widget.onBack!();
                              } else if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              } else {
                                Navigator.pushReplacementNamed(context, AppRoutes.veryFirst);
                              }
                            },
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: Image.asset(
                                    'lib/images/logo.png',
                                    width: 16,
                                    height: 16,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.home_rounded,
                                      size: 16,
                                      color: Color(0xFF3ED8B4),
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
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const Spacer(flex: 2),

                      // Center Hero Emblem (Home Ease Logo in Circle)
                      Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                          child: ClipOval(
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: Image.asset(
                                'lib/images/logo.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.home_rounded,
                                  size: 42,
                                  color: _kThemeGreen,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Center Branding Text
                      const Text(
                        'Home Ease',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Your Trusted Home Service Partner',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),

                      const Spacer(flex: 3),

                      // ── Action Buttons ──
                      // 1. Join Button (Solid White Pill)
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () {
                            if (widget.onSignUp != null) {
                              widget.onSignUp!();
                            } else {
                              Navigator.pushNamed(context, AppRoutes.signup);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: _kThemeGreen,
                            elevation: 4,
                            shadowColor: Colors.black.withValues(alpha: 0.25),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.person_add_alt_1_rounded, size: 20, color: _kThemeGreen),
                              SizedBox(width: 10),
                              Text(
                                'Join',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: _kThemeGreen,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // 2. Log In with Account Button (Frosted Pill with White Border)
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: OutlinedButton(
                          onPressed: () {
                            if (widget.onLogin != null) {
                              widget.onLogin!();
                            } else {
                              Navigator.pushNamed(context, AppRoutes.login);
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.12),
                            side: const BorderSide(color: Colors.white, width: 1.8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.login_rounded, size: 20, color: Colors.white),
                              SizedBox(width: 10),
                              Text(
                                'Log In with Account',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Spacing for persistent indicator or standalone indicator
                      if (!widget.isEmbedded) ...[
                        const SizedBox(height: 20),
                        AuthPageIndicator(
                          activeIndex: 1,
                          itemCount: 2,
                          activeColor: Colors.white,
                          inactiveColor: Colors.white.withValues(alpha: 0.4),
                          onTap: (i) {
                            if (i == 0) Navigator.pushNamed(context, AppRoutes.veryFirst);
                          },
                        ),
                        const SizedBox(height: 10),
                      ] else
                        const SizedBox(height: 48),
                    ],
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
//  Organic Ribbon Wave Pattern Painter
// ─────────────────────────────────────────────
class _OrganicWavePatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ribbonPaint1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final ribbonPaint2 = Paint()
      ..color = _kLightGreen.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    final path1 = Path()
      ..moveTo(-size.width * 0.2, size.height * 0.25)
      ..cubicTo(
        size.width * 0.3, size.height * 0.15,
        size.width * 0.7, size.height * 0.45,
        size.width * 1.2, size.height * 0.30,
      );

    final path2 = Path()
      ..moveTo(-size.width * 0.1, size.height * 0.55)
      ..cubicTo(
        size.width * 0.4, size.height * 0.40,
        size.width * 0.6, size.height * 0.70,
        size.width * 1.1, size.height * 0.60,
      );

    canvas.drawPath(path1, ribbonPaint2);
    canvas.drawPath(path1, ribbonPaint1);
    canvas.drawPath(path2, ribbonPaint2);
    canvas.drawPath(path2, ribbonPaint1);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
