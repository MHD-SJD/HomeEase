import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';

// ─────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────
const _kThemeGreen  = Color(0xFF0B132B);
const _kHeaderGreen = Color(0xFF0B132B);
const _kAccentGreen = Color(0xFF5BC0DE); // Bright mint/lime green for Ease & icons
const _kLightGreen  = Color(0xFF3A506B);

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
    _slide = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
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
                  colors: [_kThemeGreen, _kHeaderGreen, Color(0xFF0B132B)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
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
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.home_rounded, size: 16, color: _kAccentGreen),
                                SizedBox(width: 6),
                                Text(
                                  'HomeEase',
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

                      const Spacer(flex: 3),

                      // Center Hero Logo Squircle Card
                      Container(
                        width: 106,
                        height: 106,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 26,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Image.asset(
                              'lib/images/logoNew.jpeg',
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.home_rounded,
                                size: 48,
                                color: _kHeaderGreen,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Center Branding Text: "Home" (White) + "Ease" (Lime Green)
                      RichText(
                        textAlign: TextAlign.center,
                        text: const TextSpan(
                          children: [
                            TextSpan(
                              text: 'Home',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.2,
                              ),
                            ),
                            TextSpan(
                              text: 'Ease',
                              style: TextStyle(
                                color: _kAccentGreen,
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Your Trusted Home Service Partner',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Green Accent Pill Underline
                      Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _kAccentGreen,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),

                      const Spacer(flex: 3),

                      // ── 3 Feature Badges Row ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildFeatureItem(
                            icon: Icons.verified_user_rounded,
                            title: 'Trusted\nProviders',
                          ),
                          Container(
                            width: 1,
                            height: 36,
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          _buildFeatureItem(
                            icon: Icons.bolt_rounded,
                            title: 'Quick\nBooking',
                          ),
                          Container(
                            width: 1,
                            height: 36,
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          _buildFeatureItem(
                            icon: Icons.headset_mic_rounded,
                            title: 'Reliable\nSupport',
                          ),
                        ],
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
                              SizedBox(width: 8),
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

                      // 2. Log In with Account Button (Outlined Pill)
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
                            backgroundColor: Colors.transparent,
                            side: const BorderSide(color: Colors.white, width: 1.6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.login_rounded, size: 20, color: Colors.white),
                              SizedBox(width: 8),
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

                      const SizedBox(height: 20),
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

  Widget _buildFeatureItem({
    required IconData icon,
    required String title,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _kAccentGreen, size: 28),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
      ],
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
