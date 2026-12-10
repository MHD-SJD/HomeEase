import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../services/api_client.dart';
import '../services/user_service.dart';
import '../services/theme_service.dart';
import '../validation/validators.dart';
import '../widgets/email_otp_dialog.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens via ThemeService
// ─────────────────────────────────────────────
Color get _kBg          => ThemeService.instance.bg;
Color get _kCard        => ThemeService.instance.card;
const _kHeaderGreen = Color(0xFF1C2541);
Color get _kText        => ThemeService.instance.text;
Color get _kSubtext     => ThemeService.instance.subtext;
Color get _kBorder      => ThemeService.instance.border;

class SignupPage extends StatefulWidget {
  final bool isEmbedded;
  final VoidCallback? onBack;
  final VoidCallback? onGoToLogin;

  const SignupPage({
    super.key,
    this.isEmbedded = false,
    this.onBack,
    this.onGoToLogin,
  });

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl        = TextEditingController();
  final _emailCtrl       = TextEditingController();
  final _phoneCtrl       = TextEditingController();
  final _streetNoCtrl    = TextEditingController();
  final _cityCtrl        = TextEditingController();
  final _hometownCtrl    = TextEditingController();
  final _fullAddressCtrl = TextEditingController();
  final _passwordCtrl    = TextEditingController();
  final _confirmCtrl     = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm  = true;
  bool _agreeToTerms    = false;
  bool _isLoading       = false;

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
      duration: const Duration(milliseconds: 400),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _streetNoCtrl.dispose();
    _cityCtrl.dispose();
    _hometownCtrl.dispose();
    _fullAddressCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _handleSignup() async {
    if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please agree to the Terms & Privacy Policy to continue.'),
          backgroundColor: const Color(0xFFE53935),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      // 1. Send 6-digit Email OTP via Gmail SMTP
      final otpRes = await ApiClient.instance.post(
        '/auth/send-otp',
        body: {
          'email': _emailCtrl.text.trim().toLowerCase(),
          'name': _nameCtrl.text.trim(),
          'purpose': 'register',
        },
        authenticated: false,
      );

      if (!mounted) return;

      if (!otpRes.isSuccess) {
        setState(() => _isLoading = false);
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(otpRes.errorMessage ?? 'Failed to send verification code to your email.'),
            backgroundColor: const Color(0xFFE53935),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        return;
      }

      setState(() => _isLoading = false);

      // 2. Ask user to verify the 6-digit OTP sent to their email
      final isVerified = await showEmailOtpDialog(
        context,
        email: _emailCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        purpose: 'register',
      );

      if (!mounted || !isVerified) return;

      setState(() => _isLoading = true);

      if (mounted) {
        // 3. Complete user account registration on Backend API
        final errorMessage = await UserService.instance.registerAccount(
          fullName    : _nameCtrl.text.trim(),
          email       : _emailCtrl.text.trim(),
          phone       : _phoneCtrl.text.trim(),
          streetNo    : _streetNoCtrl.text.trim(),
          city        : _cityCtrl.text.trim(),
          hometown    : _hometownCtrl.text.trim(),
          fullAddress : _fullAddressCtrl.text.trim(),
          password    : _passwordCtrl.text,
        );

        if (!mounted) return;
        setState(() => _isLoading = false);

        if (errorMessage != null) {
          if (errorMessage.startsWith('PENDING_APPROVAL:')) {
            final msg = errorMessage.replaceFirst('PENDING_APPROVAL:', '');
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (ctx) => AlertDialog(
                backgroundColor: _kCard,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                icon: const Icon(Icons.mark_email_read_rounded, size: 48, color: Color(0xFF1C2541)),
                title: const Text('Registration Submitted', style: TextStyle(fontWeight: FontWeight.bold)),
                content: Text(msg),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.pushReplacementNamed(context, AppRoutes.login);
                    },
                    child: const Text('OK, Proceed to Login', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1C2541))),
                  ),
                ],
              ),
            );
            return;
          }

          HapticFeedback.heavyImpact();
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: const Color(0xFFE53935),
              duration: const Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
          return;
        }

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Member account created successfully! Welcome to Home Ease.'),
            backgroundColor: _kHeaderGreen,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) => Scaffold(
        backgroundColor: _kBg,
        body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Member Role Badge
                        _buildMemberBadge(),
                        const SizedBox(height: 24),

                        // Full Name
                        _buildLabel('Full Name'),
                        _buildTextField(
                          controller: _nameCtrl,
                          hint: 'Enter your full name',
                          icon: Icons.person_outline_rounded,
                          validator: AppValidators.validateFullName,
                        ),
                        const SizedBox(height: 16),

                        // Email
                        _buildLabel('Email Address'),
                        _buildTextField(
                          controller: _emailCtrl,
                          hint: 'name@example.com',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: AppValidators.validateEmail,
                        ),
                        const SizedBox(height: 16),

                        // Phone Number
                        _buildLabel('Phone Number'),
                        _buildTextField(
                          controller: _phoneCtrl,
                          hint: '0771234567',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          validator: AppValidators.validatePhone,
                        ),
                        const SizedBox(height: 24),

                        // ── Address Section Header ──
                        _buildSectionHeader('Address Details'),
                        const SizedBox(height: 14),

                        // Home Town
                        _buildLabel('Home Town'),
                        _buildTextField(
                          controller: _hometownCtrl,
                          hint: 'e.g. Kandy / Galle / Hometown',
                          icon: Icons.holiday_village_outlined,
                          validator: AppValidators.validateHometown,
                        ),
                        const SizedBox(height: 16),

                        // Full Address
                        _buildLabel('Full Address'),
                        _buildTextField(
                          controller: _fullAddressCtrl,
                          hint: 'Enter your complete postal address...',
                          icon: Icons.home_outlined,
                          maxLines: 3,
                          validator: AppValidators.validateFullAddress,
                        ),
                        const SizedBox(height: 24),

                        // ── Security Section ──
                        _buildSectionHeader('Security'),
                        const SizedBox(height: 14),

                        // Password
                        _buildLabel('Password'),
                        _buildTextField(
                          controller: _passwordCtrl,
                          hint: '••••••••',
                          icon: Icons.lock_outline_rounded,
                          obscureText: _obscurePassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: _kSubtext,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                          validator: AppValidators.validatePassword,
                        ),
                        const SizedBox(height: 16),

                        // Confirm Password
                        _buildLabel('Confirm Password'),
                        _buildTextField(
                          controller: _confirmCtrl,
                          hint: '••••••••',
                          icon: Icons.lock_reset_rounded,
                          obscureText: _obscureConfirm,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: _kSubtext,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                          ),
                          validator: (val) => AppValidators.validateConfirmPassword(val, _passwordCtrl.text),
                        ),
                        const SizedBox(height: 18),

                        // Terms Checkbox
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Checkbox(
                              value: _agreeToTerms,
                              onChanged: (val) => setState(() => _agreeToTerms = val ?? false),
                              activeColor: _kHeaderGreen,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'I agree to the Terms of Service and Privacy Policy',
                                style: TextStyle(
                                  color: _kText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Sign Up Button
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleSignup,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _kHeaderGreen,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              disabledBackgroundColor: _kHeaderGreen.withValues(alpha: 0.6),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text(
                                    'Create Account',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Already have account -> Login
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Already have an account? ',
                              style: TextStyle(color: _kSubtext, fontSize: 14),
                            ),
                            GestureDetector(
                              onTap: () {
                                if (widget.onGoToLogin != null) {
                                  widget.onGoToLogin!();
                                } else {
                                  Navigator.pushReplacementNamed(context, AppRoutes.login);
                                }
                              },
                              child: const Text(
                                'Log In',
                                style: TextStyle(
                                  color: _kHeaderGreen,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 36),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  // ── Header Widget ─────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0B132B), _kHeaderGreen, Color(0xFF3A506B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: CustomPaint(
        painter: _SignupWavePainter(),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                          Navigator.pushReplacementNamed(context, AppRoutes.welcome);
                        }
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    const Text(
                      'Sign Up',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 40), // Balance the back button
                  ],
                ),
                const SizedBox(height: 20),
                const Text(
                  'Join Home Ease',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Create your Member account to access trusted healthcare services.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Member Badge ──────────────────────────────────────────
  Widget _buildMemberBadge() {
    final accent = ThemeService.instance.isDarkMode ? const Color(0xFF5BC0DE) : _kHeaderGreen;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kHeaderGreen.withValues(alpha: 0.35), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.badge_outlined, color: accent, size: 22),
          const SizedBox(width: 10),
          Text(
            'Member Registration',
            style: TextStyle(
              color: accent,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  // ── Section Header ────────────────────────────────────────
  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _kHeaderGreen,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 1,
            color: _kHeaderGreen.withValues(alpha: 0.2),
          ),
        ),
      ],
    );
  }

  // ── Form Input Helpers ────────────────────────────────────
  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          color: _kText,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        maxLines: maxLines,
        inputFormatters: inputFormatters,
        style: TextStyle(
          color: _kText,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: _kSubtext, fontSize: 14),
          prefixIcon: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: _kHeaderGreen, size: 20),
                const SizedBox(width: 10),
                Container(width: 1, height: 20, color: _kBorder),
              ],
            ),
          ),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: _kCard,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _kBorder, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _kHeaderGreen, width: 1.8),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE53935), width: 1.2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE53935), width: 1.8),
          ),
        ),
        validator: validator,
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Signup Wave Pattern Painter
// ─────────────────────────────────────────────
class _SignupWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final path = Path()
      ..moveTo(-30, size.height * 0.4)
      ..quadraticBezierTo(
        size.width * 0.4,
        size.height * 0.1,
        size.width + 30,
        size.height * 0.6,
      );

    final path2 = Path()
      ..moveTo(-20, size.height * 0.7)
      ..quadraticBezierTo(
        size.width * 0.6,
        size.height * 0.3,
        size.width + 20,
        size.height * 0.9,
      );

    canvas.drawPath(path, paint);
    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
