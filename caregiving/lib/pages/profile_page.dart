import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../components/bottom_nav_bar.dart';
import '../services/booking_service.dart';
import '../services/user_service.dart';

// ─────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────
const _kBg          = Color(0xFFF4F7FB);
const _kCard        = Colors.white;
const _kPrimary     = Color(0xFF1A3C5E);
const _kText        = Color(0xFF1A3C5E);
const _kSubtext     = Color(0xFF8FA3B1);
const _kHeaderGreen = Color(0xFF2D6A4F);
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
  int _navIndex = 3; // Profile tab index
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  bool _notificationsEnabled = true;
  bool _biometricEnabled = true;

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
        title: const Text(
          'Log Out',
          style: TextStyle(fontWeight: FontWeight.w700, color: _kText),
        ),
        content: const Text(
          'Are you sure you want to log out of your account?',
          style: TextStyle(color: _kSubtext, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: _kSubtext)),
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
    return Scaffold(
      backgroundColor: _kBg,
      extendBody: true,
      body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildHeader(),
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
      bottomNavigationBar: widget.showBottomNav
          ? WaterDropNavBar(
              currentIndex: _navIndex,
              onTap: _onNavTap,
            )
          : null,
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

              // Avatar with Edit Badge
              Stack(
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
                    child: const Icon(
                      Icons.person_rounded,
                      color: Colors.white,
                      size: 52,
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: _kHeaderGreen,
                      size: 17,
                    ),
                  ),
                ],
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
                  final locationText = (user.city.trim().isNotEmpty || user.hometown.trim().isNotEmpty)
                      ? '${user.city.trim().isNotEmpty ? user.city.trim() : user.hometown.trim()}, Sri Lanka'
                      : 'Colombo, Sri Lanka';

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
          Expanded(child: _ProfileStatCard('$requested', 'Pending', Icons.pending_actions_rounded, const Color(0xFFE09000), const Color(0xFFFFF4E4))),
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
        _MenuItem(
          icon: Icons.verified_user_outlined,
          iconColor: const Color(0xFF6C63FF),
          iconBg: const Color(0xFFEEECFF),
          title: 'Care Certifications',
          subtitle: 'CPR, First Aid & Nursing license',
          onTap: () {},
        ),
        _MenuItem(
          icon: Icons.emergency_outlined,
          iconColor: const Color(0xFFE85D7A),
          iconBg: const Color(0xFFFFECEF),
          title: 'Emergency Contacts',
          subtitle: 'Assigned emergency guardians',
          onTap: () {},
        ),
      ],
    );
  }

  // ── Preferences Section ───────────────────────────────
  Widget _buildPreferencesSection() {
    return _buildSection(
      title: 'Preferences',
      items: [
        _SwitchMenuItem(
          icon: Icons.notifications_active_outlined,
          iconColor: const Color(0xFFE09000),
          iconBg: const Color(0xFFFFF4E4),
          title: 'Push Notifications',
          subtitle: 'Task reminders & schedule alerts',
          value: _notificationsEnabled,
          onChanged: (val) => setState(() => _notificationsEnabled = val),
        ),
        _SwitchMenuItem(
          icon: Icons.fingerprint_rounded,
          iconColor: const Color(0xFF2E7D45),
          iconBg: const Color(0xFFE9F5EC),
          title: 'Biometric Login',
          subtitle: 'Use fingerprint or face recognition',
          value: _biometricEnabled,
          onChanged: (val) => setState(() => _biometricEnabled = val),
        ),
      ],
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
            style: const TextStyle(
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
            style: const TextStyle(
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
            style: const TextStyle(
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
        style: const TextStyle(
          color: _kText,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: _kSubtext,
          fontSize: 11,
        ),
      ),
      trailing: const Icon(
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
        style: const TextStyle(
          color: _kText,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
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
