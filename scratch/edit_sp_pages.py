import os

# 1. Update login_page.dart
login_path = r'service_provider/lib/pages/login_page.dart'
with open(login_path, 'r', encoding='utf-8') as f:
    login_text = f.read()

has_crlf = '\r\n' in login_text
login_text = login_text.replace('\r\n', '\n')

if 'import \'../components/social_auth_section.dart\';' not in login_text:
    login_text = login_text.replace("import '../theme/app_colors.dart';", "import '../theme/app_colors.dart';\nimport '../components/social_auth_section.dart';")

target_login = """                        const SizedBox(height: 24),

                        // OR Divider"""

replace_login = """                        const SizedBox(height: 24),

                        // Social Authentication (Google, Facebook, Apple)
                        const SocialAuthSection(isSignUp: false),

                        const SizedBox(height: 24),

                        // OR Divider"""

if target_login in login_text:
    login_text = login_text.replace(target_login, replace_login, 1)
    if has_crlf:
        login_text = login_text.replace('\n', '\r\n')
    with open(login_path, 'w', encoding='utf-8') as f:
        f.write(login_text)
    print("SUCCESS: Updated login_page.dart")
else:
    print("FAILED: target_login not found in login_page.dart")

# 2. Update signup_page.dart
signup_path = r'service_provider/lib/pages/signup_page.dart'
with open(signup_path, 'r', encoding='utf-8') as f:
    signup_text = f.read()

has_crlf_signup = '\r\n' in signup_text
signup_text = signup_text.replace('\r\n', '\n')

if 'import \'../components/social_auth_section.dart\';' not in signup_text:
    signup_text = signup_text.replace("import '../theme/app_colors.dart';", "import '../theme/app_colors.dart';\nimport '../components/social_auth_section.dart';")

target_signup = """                        const SizedBox(height: 24),

                        // Already Registered Link"""

replace_signup = """                        const SizedBox(height: 24),

                        // Social Authentication (Google, Facebook, Apple)
                        const SocialAuthSection(isSignUp: true),

                        const SizedBox(height: 24),

                        // Already Registered Link"""

if target_signup in signup_text:
    signup_text = signup_text.replace(target_signup, replace_signup, 1)
    if has_crlf_signup:
        signup_text = signup_text.replace('\n', '\r\n')
    with open(signup_path, 'w', encoding='utf-8') as f:
        f.write(signup_text)
    print("SUCCESS: Updated signup_page.dart")
else:
    print("FAILED: target_signup not found in signup_page.dart")

