import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../services/user_service.dart';
import '../services/theme_service.dart';
import '../validation/validators.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens via ThemeService
// ─────────────────────────────────────────────
const _kThemeGreen  = Color(0xFF0B132B);
const _kHeaderGreen = Color(0xFF1C2541);
const _kLightGreen  = Color(0xFF3A506B);
Color get _kTextDark => ThemeService.instance.text;
Color get _kSubtext  => ThemeService.instance.subtext;
Color get _kCardBg   => ThemeService.instance.bg;
Color get _kBorder   => ThemeService.instance.border;

class LoginPage extends StatefulWidget {
  final bool isEmbedded;
  final VoidCallback? onBack;
  final VoidCallback? onGoToSignUp;

  const LoginPage({
    super.key,
    this.isEmbedded = false,
    this.onBack,
    this.onGoToSignUp,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
  with SingleTickerProviderStateMixin {
  final _formKey            = GlobalKey<FormState>();
  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe       = false;
  bool _isLoading        = false;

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
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      // Simulated network authentication delay
      await Future.delayed(const Duration(milliseconds: 600));

      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Validate login against Backend API with local fallback
      final errorMessage = await UserService.instance.validateLogin(
        email: email,
        password: password,
      );

      if (!mounted) return;

      setState(() => _isLoading = false);

      if (errorMessage != null) {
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
                    errorMessage,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFE53935),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        return;
      }

      // Login successful with registered credentials
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Welcome back, ${UserService.instance.profile.fullName}!'),
              ),
            ],
          ),
          backgroundColor: _kHeaderGreen,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) => Scaffold(
        backgroundColor: _kCardBg,
        body: Stack(
        children: [
          // ── 1. Top Wave Header with Topo Effect ──
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: size.height * 0.38,
            child: ClipPath(
              clipper: _TopWaveClipper(),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_kThemeGreen, _kHeaderGreen, _kLightGreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: CustomPaint(
                  painter: _TopoPatternPainter(),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: GestureDetector(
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
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── 2. Scrollable Sign In Form ───────────
          Positioned.fill(
            top: size.height * 0.30,
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title: Sign in with underline accent
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sign in',
                              style: TextStyle(
                                color: _kTextDark,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 38,
                              height: 3.5,
                              decoration: BoxDecoration(
                                color: _kHeaderGreen,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // ── Email Label & Input ──
                        Text(
                          'Email',
                          style: TextStyle(
                            color: _kTextDark,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(
                            color: _kTextDark,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter your email address',
                            hintStyle: TextStyle(
                              color: _kSubtext.withValues(alpha: 0.75),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                            ),
                            filled: true,
                            fillColor: ThemeService.instance.isDarkMode
                                ? const Color(0xFF1C2541)
                                : Colors.white,
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(left: 14, right: 10),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.mail_outline_rounded, color: _kHeaderGreen, size: 20),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 1.2,
                                    height: 20,
                                    color: _kBorder,
                                  ),
                                ],
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: _kBorder, width: 1.4),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: ThemeService.instance.isDarkMode
                                    ? const Color(0xFF3A506B)
                                    : const Color(0xFFCBD5E1),
                                width: 1.4,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: _kHeaderGreen, width: 2),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFE53935), width: 1.4),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFE53935), width: 2),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                          validator: AppValidators.validateEmail,
                        ),

                        const SizedBox(height: 20),

                        // ── Password Label & Input ──
                        Text(
                          'Password',
                          style: TextStyle(
                            color: _kTextDark,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: TextStyle(
                            color: _kTextDark,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter your password',
                            hintStyle: TextStyle(
                              color: _kSubtext.withValues(alpha: 0.75),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                            ),
                            filled: true,
                            fillColor: ThemeService.instance.isDarkMode
                                ? const Color(0xFF1C2541)
                                : Colors.white,
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(left: 14, right: 10),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.lock_outline_rounded, color: _kHeaderGreen, size: 20),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 1.2,
                                    height: 20,
                                    color: _kBorder,
                                  ),
                                ],
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: _kHeaderGreen,
                                size: 20,
                              ),
                              onPressed: () {
                                setState(() => _obscurePassword = !_obscurePassword);
                              },
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: _kBorder, width: 1.4),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: ThemeService.instance.isDarkMode
                                    ? const Color(0xFF3A506B)
                                    : const Color(0xFFCBD5E1),
                                width: 1.4,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: _kHeaderGreen, width: 2),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFE53935), width: 1.4),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFE53935), width: 2),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                          validator: AppValidators.validatePassword,
                        ),

                        const SizedBox(height: 18),

                        // ── Remember Me & Forgot Password ──
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: Checkbox(
                                    value: _rememberMe,
                                    onChanged: (val) => setState(() => _rememberMe = val ?? false),
                                    activeColor: _kHeaderGreen,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    side: const BorderSide(color: Color(0xFFB0C4B8), width: 1.5),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Remember Me',
                                  style: TextStyle(
                                    color: _kTextDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            GestureDetector(
                              onTap: () {
                                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('Password reset link has been sent to your email.'),
                                    backgroundColor: _kHeaderGreen,
                                    duration: const Duration(seconds: 2),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                );
                              },
                              child: const Text(
                                'Forgot Password?',
                                style: TextStyle(
                                  color: _kHeaderGreen,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 36),

                        // ── Sign In Button ──
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _kHeaderGreen,
                              foregroundColor: Colors.white,
                              elevation: 4,
                              shadowColor: _kHeaderGreen.withValues(alpha: 0.35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              disabledBackgroundColor: _kHeaderGreen.withValues(alpha: 0.6),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text(
                                    'Sign in',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── Don't have an Account ? Sign up ──
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't have an Account ? ",
                              style: TextStyle(
                                color: _kSubtext,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                if (widget.onGoToSignUp != null) {
                                  widget.onGoToSignUp!();
                                } else {
                                  Navigator.pushReplacementNamed(context, AppRoutes.signup);
                                }
                              },
                              child: const Text(
                                'Sign up',
                                style: TextStyle(
                                  color: _kHeaderGreen,
                                  fontSize: 13,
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
//  Top Wave Clipper (Smooth S-curve wave)
// ─────────────────────────────────────────────
class _TopWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.75);

    // S-curve wave like the image
    final firstControlPoint = Offset(size.width * 0.28, size.height * 0.68);
    final firstEndPoint     = Offset(size.width * 0.55, size.height * 0.88);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    final secondControlPoint = Offset(size.width * 0.82, size.height * 1.05);
    final secondEndPoint     = Offset(size.width, size.height * 0.72);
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
//  Green Wave Ribbon & Flow Lines Painter
// ─────────────────────────────────────────────
class _TopoPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // ── Layer 1: Elegant Sweeping Ribbon Waves ──
    final ribbonPaint1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final ribbonPaint2 = Paint()
      ..color = const Color(0xFF3A506B).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    final ribbonPaint3 = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Curved sweeping wave 1
    final path1 = Path()
      ..moveTo(-size.width * 0.1, size.height * 0.2)
      ..cubicTo(
        size.width * 0.3, size.height * 0.05,
        size.width * 0.6, size.height * 0.7,
        size.width * 1.1, size.height * 0.35,
      );
    canvas.drawPath(path1, ribbonPaint2);
    canvas.drawPath(path1, ribbonPaint1);

    // Curved sweeping wave 2
    final path2 = Path()
      ..moveTo(-size.width * 0.1, size.height * 0.45)
      ..cubicTo(
        size.width * 0.25, size.height * 0.25,
        size.width * 0.65, size.height * 0.85,
        size.width * 1.15, size.height * 0.55,
      );
    canvas.drawPath(path2, ribbonPaint3);

    // Curved sweeping wave 3
    final path3 = Path()
      ..moveTo(-size.width * 0.05, size.height * 0.65)
      ..cubicTo(
        size.width * 0.35, size.height * 0.45,
        size.width * 0.7, size.height * 0.95,
        size.width * 1.1, size.height * 0.75,
      );
    canvas.drawPath(path3, ribbonPaint1);

    // ── Layer 2: Organic Topographic Curves ──
    final topoPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final center = Offset(size.width * 0.75, size.height * 0.28);
    for (int i = 1; i <= 5; i++) {
      final radiusX = i * 42.0;
      final radiusY = i * 28.0;
      final rect = Rect.fromCenter(center: center, width: radiusX * 2, height: radiusY * 2);
      canvas.drawOval(rect, topoPaint);
    }

    final center2 = Offset(size.width * 0.15, size.height * 0.18);
    for (int i = 1; i <= 3; i++) {
      final radiusX = i * 36.0;
      final radiusY = i * 24.0;
      final rect = Rect.fromCenter(center: center2, width: radiusX * 2, height: radiusY * 2);
      canvas.drawOval(rect, topoPaint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

