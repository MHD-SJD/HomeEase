import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routers/app_routes.dart';
import '../services/social_oauth_service.dart';
import '../theme/app_colors.dart';

/// Clean real-world social authentication buttons (Google, Facebook, Apple)
/// for Service Provider Login and Signup screens.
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

    // Check if new registration pending Admin approval
    if (result.requiresApproval || result.approvalStatus == 'pending') {
      final msg = result.message ??
          'Registration via ${provider.toUpperCase()} submitted successfully! Your account is pending Administrator approval. You will receive access once approved by an administrator.';
      _showPendingApprovalDialog(msg, provider);
      return;
    }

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
                Expanded(
                  child: Text(
                    result.error ?? 'Authentication failed.',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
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

    // Success & Approved -> Home Dashboard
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
                'Welcome, ${result.fullName?.isNotEmpty == true ? result.fullName! : "Partner"}! Partner verified.',
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primaryGreen,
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

  void _showPendingApprovalDialog(String message, String provider) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.pending_actions_rounded, color: Color(0xFFD97706), size: 28),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Approval Pending',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: const TextStyle(fontSize: 13.5, height: 1.5, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield_outlined, size: 20, color: AppColors.primaryGreen),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Admin will verify your application. You will be able to log in once approved.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryGreen,
              textStyle: const TextStyle(fontWeight: FontWeight.bold),
            ),
            child: const Text('OK, Understood'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── OR Divider ──
        Row(
          children: [
            const Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 1.2)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                widget.isSignUp ? 'OR REGISTER WITH' : 'OR CONTINUE WITH',
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 1.2)),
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
                backgroundColor: Colors.white,
                borderColor: const Color(0xFFE2E8F0),
                textColor: const Color(0xFF1E293B),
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
                backgroundColor: const Color(0xFFF0F5FF),
                borderColor: const Color(0xFFD6E4FF),
                textColor: const Color(0xFF1877F2),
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

        // Provider Note
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.verified_user_outlined,
              size: 13,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(width: 5),
            Text(
              widget.isSignUp
                  ? 'New provider accounts are verified by Administrator'
                  : 'Fast & Secure Provider Single Sign-On',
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
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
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
    final paintGreen = Paint()..color = const Color(0xFF5BC0DE)..style = PaintingStyle.fill;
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
