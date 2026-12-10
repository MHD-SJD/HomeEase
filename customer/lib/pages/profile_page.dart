import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../components/bottom_nav_bar.dart';
import '../services/booking_service.dart';
import '../services/user_service.dart';
import '../services/app_lock_service.dart';
import '../services/language_service.dart';
import '../services/theme_service.dart';
import '../components/language_selection_dialog.dart';
import '../components/appearance_selection.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens
// ─────────────────────────────────────────────
Color get _kBg      => ThemeService.instance.bg;
Color get _kCard    => ThemeService.instance.card;
Color get _kPrimary => ThemeService.instance.text;
Color get _kText    => ThemeService.instance.text;
Color get _kSubtext => ThemeService.instance.subtext;
const _kHeaderGreen = Color(0xFF1C2541);
const _kRed         = Color(0xFFE53935);

class ProfilePage extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onNavigateTab;

  const ProfilePage({
    super.key,
    this.showBottomNav = true,
    this.onNavigateTab,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with SingleTickerProviderStateMixin {
  bool _isUploadingAvatar = false;

  Future<void> _pickProfileImage() async {
    if (_isUploadingAvatar) return;
    HapticFeedback.lightImpact();
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 72,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (picked == null) return;

      setState(() => _isUploadingAvatar = true);
      final bytes = await picked.readAsBytes();
      final lowerName = picked.name.toLowerCase();
      final mime = lowerName.endsWith('.png')
          ? 'image/png'
          : lowerName.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';

      final error = await UserService.instance.uploadAvatarBytes(
        bytes,
        mimeType: mime,
      );

      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);

      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile photo saved to database!'),
          backgroundColor: const Color(0xFF1C2541),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not select photo: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  int _navIndex = 3; // Profile tab index
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    UserService.instance.syncProfileFromDb();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _navigateBack() {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(0);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    }
  }

  void _onNavTap(int index) {
    if (widget.onNavigateTab != null) {
      widget.onNavigateTab!(index);
    } else {
      if (index == _navIndex) return;
      if (index == 0) {
        _navigateBack();
      } else if (index == 1) {
        Navigator.pushReplacementNamed(context, AppRoutes.peoples);
      } else {
        setState(() => _navIndex = index);
      }
    }
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Log Out',
          style: TextStyle(fontWeight: FontWeight.w700, color: _kText),
        ),
        content: Text(
          'Are you sure you want to log out of your account?',
          style: TextStyle(color: _kSubtext, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: _kSubtext)),
          ),
          ElevatedButton(
            onPressed: () {
              UserService.instance.clearProfile();
              Navigator.pop(ctx);
              Navigator.pushReplacementNamed(context, AppRoutes.login);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _kRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: _kBg,
          extendBody: true,
          body: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: RefreshIndicator(
                      color: _kHeaderGreen,
                      onRefresh: () async {
                        await Future.wait([
                          UserService.instance.syncProfileFromDb(),
                          BookingService.instance.fetchBookings(),
                        ]);
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            AnimatedBuilder(
                              animation: BookingService.instance,
                              builder: (context, _) => _buildStatsGrid(),
                            ),
                            const SizedBox(height: 24),
                            _buildAccountSection(),
                            const SizedBox(height: 20),
                            _buildPreferencesSection(),
                            const SizedBox(height: 20),
                            _buildSupportSection(),
                            const SizedBox(height: 24),
                            _buildLogoutButton(),
                            const SizedBox(height: 120), // Bottom padding for floating nav
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: widget.showBottomNav
              ? WaterDropNavBar(
                  currentIndex: _navIndex,
                  onTap: _onNavTap,
                )
              : null,
        );
      },
    );
  }


  // ── Header with green curve and profile avatar ─────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: _kHeaderGreen,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            children: [
              // Top Action Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: _navigateBack,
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
                    'My Profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  GestureDetector(
                    onTap: _handleLogout,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Avatar with Photo Selector Badge
              AnimatedBuilder(
                animation: UserService.instance,
                builder: (context, _) {
                  final user = UserService.instance.profile;
                  final avatarUrl = UserService.instance.resolveAvatarUrl(
                    user.avatarPath,
                  );

                  return Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3ECFCF), Color(0xFF6C63FF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: ClipOval(
                          child: _isUploadingAvatar
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : avatarUrl.isNotEmpty
                              ? Image.network(
                                  avatarUrl,
                                  width: 96,
                                  height: 96,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.person_rounded,
                                    color: Colors.white,
                                    size: 52,
                                  ),
                                )
                              : const Icon(
                                  Icons.person_rounded,
                                  color: Colors.white,
                                  size: 52,
                                ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _pickProfileImage,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: _kHeaderGreen,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),

              // Name, Role & Location dynamically from UserService
              AnimatedBuilder(
                animation: UserService.instance,
                builder: (context, _) {
                  final user = UserService.instance.profile;
                  final displayName = user.fullName.trim().isNotEmpty
                      ? user.fullName.trim()
                      : 'My Profile';
                  final displayEmail = user.email.trim().isNotEmpty
                      ? user.email.trim()
                      : 'App User';
                  final locationParts = <String>[
                    if (user.streetNo.trim().isNotEmpty) user.streetNo.trim(),
                    if (user.hometown.trim().isNotEmpty) user.hometown.trim(),
                    if (user.city.trim().isNotEmpty) user.city.trim(),
                  ];
                  final locationText = user.fullAddress.trim().isNotEmpty
                      ? user.fullAddress.trim()
                      : (locationParts.isNotEmpty
                          ? locationParts.toSet().join(', ')
                          : 'Location not set');

                  return Column(
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        displayEmail,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_on_rounded, size: 14, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              locationText,
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Quick stats grid (live from BookingService) ──────────────
  Widget _buildStatsGrid() {
    final bookings = BookingService.instance.bookings;
    final totalBookings = bookings.length;
    final confirmed = bookings.where((b) => b.status == 'Confirmed').length;
    final requested = bookings.where((b) => b.status == 'Requested').length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(child: _ProfileStatCard('$totalBookings', 'Total Bookings', Icons.bookmark_outline_rounded, const Color(0xFF6C63FF), const Color(0xFFEEECFF))),
          const SizedBox(width: 12),
          Expanded(child: _ProfileStatCard('$confirmed', 'Confirmed', Icons.check_circle_outline_rounded, const Color(0xFF2BAAAA), const Color(0xFFE8F8F8))),
          const SizedBox(width: 12),
          Expanded(child: _ProfileStatCard('$requested', 'Pending', Icons.pending_actions_rounded, const Color(0xFFD97706), const Color(0xFFFFF4E4))),
        ],
      ),
    );
  }

  // ── Account Settings Section ──────────────────────────
  Widget _buildAccountSection() {
    return _buildSection(
      title: 'Account Information',
      items: [
        _MenuItem(
          icon: Icons.person_outline_rounded,
          iconColor: const Color(0xFF2BAAAA),
          iconBg: const Color(0xFFE8F8F8),
          title: 'Personal Details',
          subtitle: 'Name, phone, email & address',
          onTap: () => Navigator.pushNamed(context, AppRoutes.personalDetails),
        ),
      ],
    );
  }

  // ── Preferences Section ───────────────────────────────
  Widget _buildPreferencesSection() {
    return AnimatedBuilder(
      animation: Listenable.merge([
        AppLockService.instance,
        LanguageService.instance,
        ThemeService.instance,
      ]),
      builder: (context, _) {
        final isAppLockOn = AppLockService.instance.isLockEnabled;
        return _buildSection(
          title: 'Preferences & Safety',
          items: [
            _MenuItem(
              icon: Icons.language_rounded,
              iconColor: const Color(0xFF1A3C5E),
              iconBg: const Color(0xFFE2E8F0),
              title: 'App Language / භාෂාව / மொழி',
              subtitle: '${LanguageService.instance.currentLanguage.flag} ${LanguageService.instance.currentLanguage.label}',
              onTap: () => LanguageSelectionModal.show(context),
            ),
            _MenuItem(
              icon: Icons.palette_outlined,
              iconColor: const Color(0xFF1C2541),
              iconBg: const Color(0xFFEAF4FA),
              title: 'Appearance',
              subtitle: ThemeService.instance.currentTheme.label,
              onTap: () => AppearanceSelectionModal.show(context),
            ),
            _SwitchMenuItem(
              icon: Icons.lock_outline_rounded,
              iconColor: const Color(0xFF3A506B),
              iconBg: const Color(0xFFEAF4FA),
              title: 'App Lock',
              subtitle: isAppLockOn
                  ? '6-digit security PIN is active'
                  : 'Secure app launch with 6-digit PIN',
              value: isAppLockOn,
              onChanged: (val) {
                if (val) {
                  _showSetPinDialog();
                } else {
                  _showDisablePinDialog();
                }
              },
            ),
            _MenuItem(
              icon: Icons.shield_outlined,
              iconColor: const Color(0xFFE53935),
              iconBg: const Color(0xFFFFEBEE),
              title: 'SOS Emergency Contacts',
              subtitle: 'Configure safety broadcast contacts',
              onTap: () => Navigator.pushNamed(context, AppRoutes.emergencyContacts),
            ),
          ],
        );
      },
    );
  }

  void _showSetPinDialog() {
    final TextEditingController pinCtrl = TextEditingController();
    String? dialogError;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: _kCard,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF4FA),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.lock_rounded, color: _kHeaderGreen, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Set App Lock PIN',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: _kText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Enter a 6-digit numeric PIN',
                        style: TextStyle(fontSize: 12, color: _kSubtext, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  obscureText: true,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    letterSpacing: 14,
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '••••••',
                    hintStyle: TextStyle(color: _kSubtext.withValues(alpha: 0.5), letterSpacing: 10),
                    filled: true,
                    fillColor: _kBg,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _kHeaderGreen, width: 2),
                    ),
                  ),
                  onChanged: (val) {
                    if (dialogError != null) {
                      setDialogState(() => dialogError = null);
                    }
                  },
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    dialogError!,
                    style: const TextStyle(color: Color(0xFFE53935), fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
            actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: _kSubtext, fontWeight: FontWeight.w600)),
              ),
              ElevatedButton(
                onPressed: () {
                  final pin = pinCtrl.text.trim();
                  if (pin.length != 6) {
                    setDialogState(() {
                      dialogError = 'Please enter exactly 6 digits';
                    });
                    return;
                  }
                  AppLockService.instance.enableLock(pin);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: Colors.white),
                          SizedBox(width: 10),
                          Expanded(child: Text('App Lock activated successfully with 6-digit PIN!')),
                        ],
                      ),
                      backgroundColor: _kHeaderGreen,
                      duration: const Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kHeaderGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDisablePinDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Turn Off App Lock',
          style: TextStyle(fontWeight: FontWeight.w700, color: _kText),
        ),
        content: Text(
          'Are you sure you want to disable the 6-digit PIN App Lock?',
          style: TextStyle(color: _kSubtext, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: _kSubtext)),
          ),
          ElevatedButton(
            onPressed: () {
              AppLockService.instance.disableLock();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('App Lock has been turned off.'),
                  backgroundColor: const Color(0xFF1A3C5E),
                  duration: const Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _kRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text('Turn Off'),
          ),
        ],
      ),
    );
  }

  // ── Support Section ───────────────────────────────────
  Widget _buildSupportSection() {
    return _buildSection(
      title: 'Support & About',
      items: [
        _MenuItem(
          icon: Icons.help_outline_rounded,
          iconColor: const Color(0xFF1A3C5E),
          iconBg: const Color(0xFFEAEFF5),
          title: 'Help & FAQ',
          subtitle: 'Get answers & reach caregiver support',
          onTap: () {},
        ),
        _MenuItem(
          icon: Icons.shield_outlined,
          iconColor: const Color(0xFF6C63FF),
          iconBg: const Color(0xFFEEECFF),
          title: 'Privacy Policy',
          subtitle: 'Terms of service and data protection',
          onTap: () {},
        ),
      ],
    );
  }

  // ── Logout Button ─────────────────────────────────────
  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: _handleLogout,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: _kRed.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kRed.withValues(alpha: 0.25)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.logout_rounded, color: _kRed, size: 20),
              SizedBox(width: 8),
              Text(
                'Log Out',
                style: TextStyle(
                  color: _kRed,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Section Container Helper ──────────────────────────
  Widget _buildSection({
    required String title,
    required List<Widget> items,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: _kText,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: _kPrimary.withValues(alpha: 0.05),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: _kCard,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: List.generate(items.length, (index) {
                  return Column(
                    children: [
                      items[index],
                      if (index < items.length - 1)
                        Divider(height: 1, color: _kBg, indent: 64, endIndent: 16),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Profile Stat Card
// ─────────────────────────────────────────────
class _ProfileStatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color fg;
  final Color bg;

  const _ProfileStatCard(this.value, this.label, this.icon, this.fg, this.bg);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _kPrimary.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: fg, size: 18),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: _kText,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _kSubtext,
              fontSize: 10,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Menu Item Tile
// ─────────────────────────────────────────────
class _MenuItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: _kText,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: _kSubtext,
          fontSize: 11,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: _kSubtext,
        size: 22,
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Switch Menu Item Tile
// ─────────────────────────────────────────────
class _SwitchMenuItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchMenuItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: _kText,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: _kSubtext,
          fontSize: 11,
        ),
      ),
      trailing: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeTrackColor: _kHeaderGreen,
      ),
    );
  }
}
