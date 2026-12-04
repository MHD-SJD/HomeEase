import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'user_service.dart';

class OAuthAuthResult {
  final bool success;
  final String? token;
  final String? email;
  final String? fullName;
  final String? role;
  final String? provider;
  final String? approvalStatus;
  final bool requiresApproval;
  final String? message;
  final String? error;

  OAuthAuthResult({
    required this.success,
    this.token,
    this.email,
    this.fullName,
    this.role,
    this.provider,
    this.approvalStatus,
    this.requiresApproval = false,
    this.message,
    this.error,
  });
}

class SocialOAuthService {
  static final SocialOAuthService instance = SocialOAuthService._();
  SocialOAuthService._();

  /// Launches a live OAuth 2.0 loopback flow to authenticate with real Google, Facebook, or Apple.
  Future<OAuthAuthResult> authenticate(
    BuildContext context, {
    required String provider,
    required bool isSignUp,
  }) async {
    final prov = provider.toLowerCase().trim();
    HttpServer? loopbackServer;
    final completer = Completer<OAuthAuthResult>();

    try {
      // 1. Bind an ephemeral loopback HTTP server (RFC 8252 OAuth standard)
      loopbackServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final port = loopbackServer.port;
      final redirectUri = 'http://127.0.0.1:$port/callback';

      // Determine backend authorization URL
      String baseHost = 'http://127.0.0.1:8000';
      if (!kIsWeb) {
        try {
          if (Platform.isAndroid) {
            baseHost = 'http://10.0.2.2:8000';
          }
        } catch (_) {}
      }

      final authUrl =
          '$baseHost/api/v1/auth/oauth/$prov/authorize?role=customer&action=${isSignUp ? 'register' : 'login'}&redirect_uri=${Uri.encodeComponent(redirectUri)}';

      // 2. Open browser
      final launched = await _openUrl(authUrl);
      if (!launched) {
        await loopbackServer.close();
        return OAuthAuthResult(
          success: false,
          error: 'Could not open browser for $prov authentication.',
        );
      }

      // 3. Show native modal / waiting dialog in Flutter
      if (context.mounted) {
        _showWaitingDialog(
          context,
          provider: prov,
          authUrl: authUrl,
          onCancel: () {
            if (!completer.isCompleted) {
              completer.complete(
                OAuthAuthResult(
                  success: false,
                  error: 'Sign in was cancelled.',
                ),
              );
            }
          },
        );
      }

      // 4. Listen on loopback server for redirect callback
      loopbackServer.listen((HttpRequest request) async {
        if (request.uri.path == '/callback') {
          final q = request.uri.queryParameters;
          final status = q['status'] ?? '';
          final token = q['token'] ?? '';
          final email = q['email'] ?? '';
          final name = q['name'] ?? '';
          final role = q['role'] ?? 'customer';
          final approvalStatus = q['approval_status'] ?? 'approved';
          final requiresApproval = q['requires_approval'] == 'true';
          final message = q['message'];

          // Return pleasant landing page to browser
          request.response.headers.contentType = ContentType.html;
          request.response.write('''<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Connected to HomeEase</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; background: #F8FAFC; display: flex; align-items: center; justify-content: center; min-height: 100vh; margin: 0; }
    .card { background: white; border-radius: 20px; padding: 36px 32px; max-width: 400px; text-align: center; box-shadow: 0 10px 25px rgba(0,0,0,0.06); border: 1px solid #E2E8F0; }
    .icon { width: 56px; height: 56px; border-radius: 50%; background: #10B981; color: white; display: flex; align-items: center; justify-content: center; font-size: 28px; margin: 0 auto 16px; }
    h2 { font-size: 20px; color: #0F172A; margin: 0 0 8px; font-weight: 800; }
    p { font-size: 14px; color: #64748B; line-height: 1.5; margin: 0 0 20px; }
    .btn { background: #2563EB; color: white; padding: 10px 20px; border-radius: 10px; text-decoration: none; font-size: 13px; font-weight: 600; display: inline-block; }
  </style>
</head>
<body>
  <div class="card">
    <div class="icon">✓</div>
    <h2>Authentication Successful!</h2>
    <p>Your ${prov.toUpperCase()} account has been verified. You may close this tab and return to the HomeEase app.</p>
  </div>
  <script>setTimeout(function() { window.close(); }, 2500);</script>
</body>
</html>''');
          await request.response.close();

          if (!completer.isCompleted) {
            completer.complete(
              OAuthAuthResult(
                success: status == 'success',
                token: token,
                email: email,
                fullName: name,
                role: role,
                provider: prov,
                approvalStatus: approvalStatus,
                requiresApproval: requiresApproval,
                message: message,
              ),
            );
          }
        } else {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
        }
      });

      // 5. Wait for result with a timeout
      final result = await completer.future.timeout(
        const Duration(minutes: 3),
        onTimeout: () => OAuthAuthResult(
          success: false,
          error: 'Authentication request timed out. Please try again.',
        ),
      );

      // Close dialog if still showing
      if (context.mounted && Navigator.canPop(context)) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      await loopbackServer.close(force: true);

      // If success, store session
      if (result.success && result.token != null && result.token!.isNotEmpty) {
        await UserService.instance.setSessionFromOAuth(
          token: result.token!,
          email: result.email ?? '',
          fullName: result.fullName ?? '',
          avatarUrl: 'https://api.dicebear.com/7.x/initials/svg?seed=${Uri.encodeComponent(result.fullName ?? 'Customer')}',
        );
      }

      return result;
    } catch (e) {
      try {
        await loopbackServer?.close(force: true);
      } catch (_) {}
      if (context.mounted && Navigator.canPop(context)) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      return OAuthAuthResult(
        success: false,
        error: 'An unexpected error occurred: $e',
      );
    }
  }

  /// Opens browser across Desktop Windows/Mac/Linux, Web, and Mobile
  Future<bool> _openUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}

    if (!kIsWeb) {
      try {
        if (Platform.isWindows) {
          final res = await Process.run('cmd', ['/c', 'start', '', url]);
          return res.exitCode == 0;
        } else if (Platform.isMacOS) {
          final res = await Process.run('open', [url]);
          return res.exitCode == 0;
        } else if (Platform.isLinux) {
          final res = await Process.run('xdg-open', [url]);
          return res.exitCode == 0;
        }
      } catch (_) {}
    }
    return false;
  }

  void _showWaitingDialog(
    BuildContext context, {
    required String provider,
    required String authUrl,
    required VoidCallback onCancel,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      provider == 'google'
                          ? const Color(0xFF4285F4)
                          : (provider == 'facebook'
                              ? const Color(0xFF1877F2)
                              : Colors.black87),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Signing in with ${provider.toUpperCase()}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'Please complete signing in to your actual ${provider.toUpperCase()} account in the browser window.',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onCancel();
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _openUrl(authUrl),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Reopen Tab',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
