import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/user_service.dart';
import '../services/social_oauth_service.dart';
import '../services/theme_service.dart';
import '../routes/app_routes.dart';

/// Clean real-world social authentication buttons (Google, Facebook, Apple)
/// for Customer Login and Signup screens.
class SocialAuthSection extends StatefulWidget {
  final bool isSignUp;
  final VoidCallback? onSuccess;

  const SocialAuthSection({
    super.key,
    this.isSignUp = false,
    this.onSuccess,
  });

  @override
  State<SocialAuthSection> createState() => _SocialAuthSectionState();
}

class _SocialAuthSectionState extends State<SocialAuthSection> {
  bool _isLoading = false;
  String? _loadingProvider;

  Future<void> _handleSocialAuth(String provider) async {
    HapticFeedback.lightImpact();

    setState(() {
      _isLoading = true;
      _loadingProvider = provider;
    });

    final result = await SocialOAuthService.instance.authenticate(
      context,
      provider: provider,
      isSignUp: widget.isSignUp,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _loadingProvider = null;
    });

    if (!result.success) {
      if (result.error != null && !result.error!.contains('cancelled')) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(child: Text(result.error ?? 'Authentication failed', style: const TextStyle(fontSize: 13))),
              ],
            ),
            backgroundColor: const Color(0xFFE53935),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
      return;
    }

    // Success
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.isSignUp
                    ? 'Account created successfully with ${provider.toUpperCase()}!'
                    : 'Welcome back, ${UserService.instance.profile.fullName}!',
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF2D6A4F),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    if (widget.onSuccess != null) {
      widget.onSuccess!();
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.home,
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ThemeService.instance;
    final isDark = t.isDarkMode;
    return Column(
      children: [
        // ── OR Divider ──
        Row(
          children: [
            Expanded(child: Divider(color: t.border, thickness: 1.2)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                widget.isSignUp ? 'OR SIGN UP WITH' : 'OR CONTINUE WITH',
                style: TextStyle(
                  color: t.subtext,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            Expanded(child: Divider(color: t.border, thickness: 1.2)),
          ],
        ),

        const SizedBox(height: 18),

        // ── 3 Social Buttons Row ──
        Row(
          children: [
            // Google Button
            Expanded(
              child: _buildSocialButton(
                provider: 'google',
                label: 'Google',
                icon: _buildGoogleIcon(),
                backgroundColor: t.card,
                borderColor: t.border,
                textColor: t.text,
              ),
            ),

            const SizedBox(width: 12),

            // Facebook Button
            Expanded(
              child: _buildSocialButton(
                provider: 'facebook',
                label: 'Facebook',
                icon: const Icon(
                  Icons.facebook_rounded,
                  color: Color(0xFF1877F2),
                  size: 22,
                ),
                backgroundColor: isDark ? const Color(0xFF1877F2).withValues(alpha: 0.16) : const Color(0xFFF0F5FF),
                borderColor: isDark ? const Color(0xFF1877F2).withValues(alpha: 0.35) : const Color(0xFFD6E4FF),
                textColor: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1877F2),
              ),
            ),

            const SizedBox(width: 12),

            // Apple Button
            Expanded(
              child: _buildSocialButton(
                provider: 'apple',
                label: 'Apple',
                icon: const Icon(
                  Icons.apple_rounded,
                  color: Colors.black,
                  size: 24,
                ),
                backgroundColor: Colors.black,
                borderColor: Colors.black,
                textColor: Colors.white,
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Security / Real-World Trust Tag
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              size: 13,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(width: 5),
            Text(
              'Secure OAuth 2.0 & OpenID Connect Authentication',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoogleIcon() {
    return SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(
        painter: _GoogleLogoPainter(),
      ),
    );
  }

  Widget _buildSocialButton({
    required String provider,
    required String label,
    required Widget icon,
    required Color backgroundColor,
    required Color borderColor,
    required Color textColor,
  }) {
    final isThisLoading = _isLoading && _loadingProvider == provider;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isLoading ? null : () => _handleSocialAuth(provider),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: isThisLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2D6A4F)),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      icon,
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Official Google 4-color Vector "G" Logo
class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final paintBlue = Paint()..color = const Color(0xFF4285F4)..style = PaintingStyle.fill;
    final paintGreen = Paint()..color = const Color(0xFF34A853)..style = PaintingStyle.fill;
    final paintYellow = Paint()..color = const Color(0xFFFBBC05)..style = PaintingStyle.fill;
    final paintRed = Paint()..color = const Color(0xFFEA4335)..style = PaintingStyle.fill;

    final center = Offset(w / 2, h / 2);
    final radius = w / 2;

    // Red arc (top)
    final redPath = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(Rect.fromCircle(center: center, radius: radius), -2.356, 1.571, false)
      ..close();
    canvas.drawPath(redPath, paintRed);

    // Yellow arc (left)
    final yellowPath = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(Rect.fromCircle(center: center, radius: radius), -3.927, 1.571, false)
      ..close();
    canvas.drawPath(yellowPath, paintYellow);

    // Green arc (bottom)
    final greenPath = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(Rect.fromCircle(center: center, radius: radius), -5.498, 1.571, false)
      ..close();
    canvas.drawPath(greenPath, paintGreen);

    // Blue arc + bar (right)
    final bluePath = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(Rect.fromCircle(center: center, radius: radius), -0.785, 1.571, false)
      ..close();
    canvas.drawPath(bluePath, paintBlue);

    // Inner cutout for donut
    final cutoutPaint = Paint()..color = Colors.white..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.58, cutoutPaint);

    // Horizontal blue bar
    final barPaint = Paint()..color = const Color(0xFF4285F4)..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(center.dx, center.dy - (radius * 0.22), radius, radius * 0.44),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
