import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_client.dart';
import '../services/theme_service.dart';

/// Shows a 6-digit Email OTP verification dialog backed by `/auth/verify-otp`
/// and `/auth/send-otp`. Returns `true` only when the OTP is verified in PostgreSQL.
Future<bool> showEmailOtpDialog(
  BuildContext context, {
  required String email,
  String name = '',
  String purpose = 'register',
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _EmailOtpDialog(
      email: email.trim().toLowerCase(),
      name: name.trim(),
      purpose: purpose,
    ),
  );
  return result == true;
}

class _EmailOtpDialog extends StatefulWidget {
  final String email;
  final String name;
  final String purpose;

  const _EmailOtpDialog({
    required this.email,
    required this.name,
    required this.purpose,
  });

  @override
  State<_EmailOtpDialog> createState() => _EmailOtpDialogState();
}

class _EmailOtpDialogState extends State<_EmailOtpDialog> {
  final _otpCtrl = TextEditingController();
  bool _isVerifying = false;
  bool _isResending = false;
  String? _errorText;
  String? _infoText;
  int _secondsLeft = 60;
  Timer? _timer;

  static const _kNavy = Color(0xFF1C2541);
  static const _kAmber = Color(0xFFD97706);

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length != 6) {
      setState(() {
        _errorText = 'Please enter the 6-digit verification code.';
        _infoText = null;
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorText = null;
      _infoText = null;
    });

    final res = await ApiClient.instance.post(
      '/auth/verify-otp',
      body: {
        'email': widget.email,
        'otp': code,
        'purpose': widget.purpose,
      },
      authenticated: false,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (res.isSuccess) {
      HapticFeedback.mediumImpact();
      Navigator.pop(context, true);
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _errorText = res.errorMessage ?? 'Invalid verification code. Please try again.';
      });
    }
  }

  Future<void> _resendOtp() async {
    if (_secondsLeft > 0 || _isResending) return;
    setState(() {
      _isResending = true;
      _errorText = null;
      _infoText = null;
    });

    final res = await ApiClient.instance.post(
      '/auth/send-otp',
      body: {
        'email': widget.email,
        'name': widget.name,
        'purpose': widget.purpose,
      },
      authenticated: false,
    );

    if (!mounted) return;
    setState(() => _isResending = false);

    if (res.isSuccess) {
      _otpCtrl.clear();
      _startCooldown();
      setState(() {
        _infoText = 'A new 6-digit code was sent to your email.';
      });
    } else {
      setState(() {
        _errorText = res.errorMessage ?? 'Failed to resend code. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeService.instance.isDarkMode;
    final cardColor = ThemeService.instance.card;
    final textColor = ThemeService.instance.text;
    final subtextColor = ThemeService.instance.subtext;

    return Dialog(
      backgroundColor: cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _kNavy.withValues(alpha: isDark ? 0.45 : 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mark_email_unread_rounded,
                  color: _kAmber,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Verify Your Email',
                style: TextStyle(
                  color: textColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter the 6-digit code sent to\n${widget.email}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: subtextColor,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _otpCtrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: TextStyle(
                  color: textColor,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 10,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '000000',
                  hintStyle: TextStyle(
                    color: subtextColor.withValues(alpha: 0.4),
                    letterSpacing: 10,
                    fontWeight: FontWeight.w600,
                  ),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0B132B) : const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: ThemeService.instance.border, width: 1.5),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: isDark ? const Color(0xFF3A506B) : const Color(0xFFCBD5E1),
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _kNavy, width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                ),
                onSubmitted: (_) => _verifyOtp(),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFE53935),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_infoText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _infoText!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF16A34A),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Didn't receive the code? ",
                    style: TextStyle(color: subtextColor, fontSize: 12.5),
                  ),
                  TextButton(
                    onPressed: (_secondsLeft > 0 || _isResending) ? null : _resendOtp,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      _isResending
                          ? 'Sending...'
                          : _secondsLeft > 0
                              ? 'Resend (${_secondsLeft}s)'
                              : 'Resend Code',
                      style: TextStyle(
                        color: _secondsLeft > 0 ? subtextColor : _kAmber,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isVerifying ? null : _verifyOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kNavy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2),
                        )
                      : const Text(
                          'Verify & Create Account',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _isVerifying ? null : () => Navigator.pop(context, false),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: subtextColor, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
