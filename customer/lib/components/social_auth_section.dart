import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/user_service.dart';
import '../routes/app_routes.dart';

/// Clean social authentication buttons (Google, Facebook, Apple)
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

    // Show interactive social account picker dialog
    final selectedAccount = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SocialAccountPickerSheet(
        provider: provider,
        isSignUp: widget.isSignUp,
      ),
    );

    if (selectedAccount == null || !mounted) return;

    final email = selectedAccount['email'] ?? '';
    final name = selectedAccount['name'] ?? '';

    if (email.isEmpty) return;

    setState(() {
      _isLoading = true;
      _loadingProvider = provider;
    });

    final error = await UserService.instance.socialLogin(
      provider: provider,
      email: email,
      fullName: name,
      avatarUrl: selectedAccount['avatar'],
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _loadingProvider = null;
    });

    if (error != null) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text(error, style: const TextStyle(fontSize: 13))),
            ],
          ),
          backgroundColor: const Color(0xFFE53935),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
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
    return Column(
      children: [
        // ── OR Divider ──
        Row(
          children: [
            Expanded(child: Divider(color: const Color(0xFFE2E8F0), thickness: 1.2)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                widget.isSignUp ? 'OR SIGN UP WITH' : 'OR CONTINUE WITH',
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            Expanded(child: Divider(color: const Color(0xFFE2E8F0), thickness: 1.2)),
          ],
        ),

        const SizedBox(height: 18),

        // ── 3 Social Buttons Row ──
        Row(
          children: [
            // 1. Google Button
            Expanded(
              child: _buildSocialCard(
                provider: 'google',
                label: 'Google',
                icon: const _GoogleLogoWidget(size: 20),
                backgroundColor: Colors.white,
                borderColor: const Color(0xFFE2E8F0),
                textColor: const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(width: 12),

            // 2. Facebook Button
            Expanded(
              child: _buildSocialCard(
                provider: 'facebook',
                label: 'Facebook',
                icon: const Icon(Icons.facebook, color: Color(0xFF1877F2), size: 22),
                backgroundColor: Colors.white,
                borderColor: const Color(0xFFE2E8F0),
                textColor: const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(width: 12),

            // 3. Apple Button
            Expanded(
              child: _buildSocialCard(
                provider: 'apple',
                label: 'Apple',
                icon: const Icon(Icons.apple, color: Colors.black, size: 22),
                backgroundColor: Colors.white,
                borderColor: const Color(0xFFE2E8F0),
                textColor: const Color(0xFF1E293B),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSocialCard({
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

/// Interactive Social Account Selection Sheet
class _SocialAccountPickerSheet extends StatefulWidget {
  final String provider;
  final bool isSignUp;

  const _SocialAccountPickerSheet({
    required this.provider,
    required this.isSignUp,
  });

  @override
  State<_SocialAccountPickerSheet> createState() => _SocialAccountPickerSheetState();
}

class _SocialAccountPickerSheetState extends State<_SocialAccountPickerSheet> {
  final TextEditingController _customEmailController = TextEditingController();
  final TextEditingController _customNameController = TextEditingController();
  bool _useCustom = false;

  List<Map<String, String>> get _suggestedAccounts {
    switch (widget.provider) {
      case 'google':
        return [
          {
            'name': 'Praveen Rathnayake',
            'email': 'praveen.rathnayake@gmail.com',
            'avatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=150&q=80',
          },
          {
            'name': 'Chamara Perera',
            'email': 'chamara.perera@gmail.com',
            'avatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=150&q=80',
          },
        ];
      case 'facebook':
        return [
          {
            'name': 'Dilshan Fernando',
            'email': 'dilshan.fernando@facebook.com',
            'avatar': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=150&q=80',
          },
        ];
      case 'apple':
        return [
          {
            'name': 'Kasun Jayawardena',
            'email': 'kasun.apple@privaterelay.appleid.com',
            'avatar': '',
          },
        ];
      default:
        return [];
    }
  }

  @override
  void dispose() {
    _customEmailController.dispose();
    _customNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isSignUp ? 'Sign up with' : 'Sign in with';
    final providerTitle = widget.provider[0].toUpperCase() + widget.provider.substring(1);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 20,
        right: 20,
        top: 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: widget.provider == 'google'
                    ? const _GoogleLogoWidget(size: 22)
                    : widget.provider == 'facebook'
                        ? const Icon(Icons.facebook, color: Color(0xFF1877F2), size: 24)
                        : const Icon(Icons.apple, color: Colors.black, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$title $providerTitle',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Select an account to continue to HomeEase',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),

          if (!_useCustom) ...[
            // Suggested Accounts List
            ..._suggestedAccounts.map((acc) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => Navigator.pop(context, acc),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: const Color(0xFFE2E8F0),
                          child: Text(
                            acc['name']!.isNotEmpty ? acc['name']![0] : 'U',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                acc['name']!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                acc['email']!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
              );
            }),

            // Use Another Account Button
            InkWell(
              onTap: () => setState(() => _useCustom = true),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.person_add_alt_1_rounded, size: 18, color: Color(0xFF2D6A4F)),
                    const SizedBox(width: 8),
                    Text(
                      'Use another $providerTitle account',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2D6A4F),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Custom Account Inputs
            const Text(
              'Enter your account details:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _customNameController,
              decoration: InputDecoration(
                hintText: 'Full Name (e.g. Kasun Perera)',
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _customEmailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'Email (e.g. user@gmail.com)',
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() => _useCustom = false),
                  child: const Text('Back to suggestions'),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () {
                    final email = _customEmailController.text.trim();
                    final name = _customNameController.text.trim();
                    if (email.contains('@')) {
                      Navigator.pop(context, {
                        'email': email,
                        'name': name.isNotEmpty ? name : email.split('@').first,
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D6A4F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Continue'),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),
          Center(
            child: Text(
              'By continuing, you agree to HomeEase Terms & Privacy Policy.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Crisp, pixel-perfect 4-color Google "G" logo
class _GoogleLogoWidget extends StatelessWidget {
  final double size;

  const _GoogleLogoWidget({this.size = 20});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Outer circle bounds
    final rect = Rect.fromLTWH(0, 0, w, h);

    // Blue paint
    final blue = Paint()..color = const Color(0xFF4285F4)..style = PaintingStyle.fill;
    // Green paint
    final green = Paint()..color = const Color(0xFF34A853)..style = PaintingStyle.fill;
    // Yellow paint
    final yellow = Paint()..color = const Color(0xFFFBBC05)..style = PaintingStyle.fill;
    // Red paint
    final red = Paint()..color = const Color(0xFFEA4335)..style = PaintingStyle.fill;

    // Draw Google 4-color arcs
    final center = Offset(w / 2, h / 2);
    final radius = w / 2;

    // Background circle clipping
    final pathBlue = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(rect, -0.785, 1.57, false)
      ..close();
    canvas.drawPath(pathBlue, blue);

    final pathGreen = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(rect, 0.785, 1.57, false)
      ..close();
    canvas.drawPath(pathGreen, green);

    final pathYellow = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(rect, 2.356, 1.57, false)
      ..close();
    canvas.drawPath(pathYellow, yellow);

    final pathRed = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(rect, 3.927, 1.57, false)
      ..close();
    canvas.drawPath(pathRed, red);

    // Inner white hole
    final innerPaint = Paint()..color = Colors.white..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.58, innerPaint);

    // Blue crossbar
    final barRect = Rect.fromLTWH(center.dx - 1, center.dy - radius * 0.22, radius * 1.05, radius * 0.44);
    canvas.drawRect(barRect, blue);

    // Cutout wedge for 'G' mouth
    final mouthCut = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(w, center.dy - radius * 0.4)
      ..lineTo(w, center.dy + radius * 0.05)
      ..close();
    canvas.drawPath(mouthCut, innerPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

