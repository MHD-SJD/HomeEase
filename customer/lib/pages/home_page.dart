
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../components/bottom_nav_bar.dart';
import '../components/services_section.dart';
import '../components/search_bar.dart';
import '../routes/app_routes.dart';
import '../services/booking_service.dart';
import '../services/post_service.dart';
import '../services/user_service.dart';
import '../services/inbox_service.dart';
import '../services/language_service.dart';
import '../services/theme_service.dart';
import '../components/rate_provider_sheet.dart';
import 'activities_page.dart';
import '../components/appearance_selection.dart';
import '../components/language_selection_dialog.dart';
import '../components/sos_safety_sheet.dart';
import '../components/quotations_modal.dart';
import 'peoples_page.dart';
import 'schedule_page.dart';
import 'profile_page.dart';
import 'active_bookings_page.dart';
import 'service_category_detail_page.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens via ThemeService
// ─────────────────────────────────────────────
Color get _kBg => ThemeService.instance.bg;
Color get _kCard => ThemeService.instance.card;
Color get _kText => ThemeService.instance.text;
Color get _kSubtext => ThemeService.instance.subtext;
const _kHeaderGreen = Color(0xFF1C2541); // Dark Slate Blue primary
const _kNavy        = Color(0xFF0B132B); // Deep Midnight Navy
const _kSteelBlue   = Color(0xFF3A506B); // Muted Steel Blue
const _kSkyCyan     = Color(0xFF5BC0DE); // Bright Sky Cyan
const _kWarmPeach   = Color(0xFFF4D6B0); // Warm Cream Peach
const _kAmberOrange = Color(0xFFD97706); // Rich Amber Orange
const _kSunnyYellow = Color(0xFFFFD35B); // Soft Sunny Yellow

// ─────────────────────────────────────────────
//  HomePage Widget
// ─────────────────────────────────────────────
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  int _navIndex = 0;
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!UserService.instance.hasProfile && mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.veryFirst);
      }
      // Fetch live customer posts & bookings from FastAPI backend
      PostService.instance.fetchPosts();
      BookingService.instance.fetchBookings();
    });
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        final theme = ThemeService.instance;
        return Scaffold(
          backgroundColor: theme.bg,
          extendBody: true,
          body: IndexedStack(
            index: _navIndex,
            children: [
              _buildHomeBody(),
              PeoplesPage(
                showBottomNav: false,
                onNavigateTab: (i) => setState(() => _navIndex = i),
              ),
              SchedulePage(
                showBottomNav: false,
                onNavigateTab: (i) => setState(() => _navIndex = i),
              ),
              ProfilePage(
                showBottomNav: false,
                onNavigateTab: (i) => setState(() => _navIndex = i),
              ),
            ],
          ),
          bottomNavigationBar: WaterDropNavBar(
            currentIndex: _navIndex,
            onTap: (i) {
              setState(() => _navIndex = i);
              if (i == 2) {
                BookingService.instance.fetchBookings();
                PostService.instance.fetchPosts();
              }
            },
            onPlusTap: _onPlusAction,
          ),
        );
      },
    );
  }

  void _onPlusAction() {
    HapticFeedback.lightImpact();
    final isDark = ThemeService.instance.isDarkMode;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF3A506B) : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Quick Actions'.tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _kAmberOrange.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.post_add_rounded,
                  color: _kAmberOrange,
                ),
              ),
              title: Text(
                'Add post'.tr,
                style: TextStyle(fontWeight: FontWeight.w600, color: _kText),
              ),
              subtitle: Text(
                'Create a new care request or update'.tr,
                style: TextStyle(fontSize: 12, color: _kSubtext),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: _kSubtext,
              ),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, AppRoutes.addPost);
              },
            ),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF2BAAAA).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.flash_on_rounded,
                  color: Color(0xFF2BAAAA),
                ),
              ),
              title: Text(
                'quick booking'.tr,
                style: TextStyle(fontWeight: FontWeight.w600, color: _kText),
              ),
              subtitle: Text(
                'Instantly schedule care assistance'.tr,
                style: TextStyle(fontSize: 12, color: _kSubtext),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: _kSubtext,
              ),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, AppRoutes.quickBooking);
              },
            ),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.star_rate_rounded,
                  color: Color(0xFFD97706),
                ),
              ),
              title: Text(
                'Activities'.tr,
                style: TextStyle(fontWeight: FontWeight.w600, color: _kText),
              ),
              subtitle: Text(
                'View provider ratings, feedback & completed jobs'.tr,
                style: TextStyle(fontSize: 12, color: _kSubtext),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: _kSubtext,
              ),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ActivitiesPage()),
                );
              },
            ),
            ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF2B66).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: Color(0xFFFF2B66),
                ),
              ),
              title: Text(
                'In-App SOS Protection'.tr,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFD90429),
                ),
              ),
              subtitle: Text(
                'Broadcast live GPS location & alert 119/contacts'.tr,
                style: TextStyle(fontSize: 12, color: _kSubtext),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFFFF2B66),
              ),
              onTap: () {
                Navigator.pop(ctx);
                SosSafetySheet.show(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeBody() {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: RefreshIndicator(
                color: _kAmberOrange,
                onRefresh: () async {
                  await Future.wait([
                    BookingService.instance.fetchBookings(),
                    PostService.instance.fetchPosts(),
                    UserService.instance.syncProfileFromDb(),
                  ]);
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  child: Column(
                    children: [
                      _buildPromoBanner(),
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: ServicesSection(
                          onActionTap: () => setState(() => _navIndex = 1),
                          onServiceTap: (s) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ServiceCategoryDetailPage(service: s),
                              ),
                            );
                          },
                        ),
                      ),
                      _buildSafetyProtectionBanner(),
                      _buildRecentPostsSection(),
                      _buildTasksSection(),
                      const SizedBox(height: 110),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Fixed hero header with background image & HomeEase branding ──────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: _kNavy,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Background modern house image (scaled slightly to trim white letterbox bars cleanly)
          Positioned.fill(
            child: Transform.scale(
              scale: 1.56,
              alignment: Alignment.centerRight,
              child: Image.asset(
                'lib/images/banner2.jpeg',
                fit: BoxFit.cover,
                alignment: const Alignment(0.85, 0.0),
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          // Subtle Deep Midnight Navy gradient on the left so header text stays crisp
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    _kNavy.withValues(alpha: 0.78),
                    _kHeaderGreen.withValues(alpha: 0.35),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          // Subtle Warm Amber bottom-right decorative ribbon matching brand mockup
          Positioned(
            bottom: 0,
            right: 0,
            left: 0,
            height: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    _kAmberOrange.withValues(alpha: 0.75),
                    _kAmberOrange,
                  ],
                  stops: const [0.55, 0.80, 1.0],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Row 1: Bell (left) | HomeEase Logo + Subtitle (center) | Profile (right) ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Notification Bell with Badge
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(context, AppRoutes.inbox),
                        child: AnimatedBuilder(
                          animation: InboxService.instance,
                          builder: (context, _) {
                            final unread = InboxService.instance.unreadCount;
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _kHeaderGreen.withValues(alpha: 0.75),
                                    border: Border.all(
                                      color: _kSkyCyan.withValues(alpha: 0.45),
                                      width: 1.2,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.notifications_none_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                if (unread > 0)
                                  Positioned(
                                    top: -1,
                                    right: -1,
                                    child: Container(
                                      padding: const EdgeInsets.all(2.5),
                                      constraints: const BoxConstraints(
                                        minWidth: 18,
                                        minHeight: 18,
                                      ),
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [_kSunnyYellow, _kAmberOrange],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        unread > 99 ? '99+' : '$unread',
                                        style: const TextStyle(
                                          color: _kNavy,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          height: 1.0,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),

                      // Center: HomeEase Logo & Subtitle
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(7),
                                      child: Image.asset(
                                        'lib/images/logoNew.jpeg',
                                        width: 28,
                                        height: 28,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const _HomeEaseLogo(size: 26, color: Colors.white),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    RichText(
                                      text: const TextSpan(
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: 'Home',
                                            style: TextStyle(color: Colors.white),
                                          ),
                                          TextSpan(
                                            text: 'Ease',
                                            style: TextStyle(color: _kSkyCyan),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Home Services at Your Doorstep'.tr,
                                  style: const TextStyle(
                                    color: Color(0xFFB8D4E8),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Right: Multi-Language Selector, Theme Toggle & Profile Avatar
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => LanguageSelectionModal.show(context),
                            child: AnimatedBuilder(
                              animation: LanguageService.instance,
                              builder: (context, _) {
                                final lang = LanguageService.instance.currentLanguage;
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _kSteelBlue.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: _kSkyCyan.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.language_rounded,
                                        color: Colors.white,
                                        size: 14,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        lang.label,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Theme Toggle Button (Moon / Sun)
                          AnimatedBuilder(
                            animation: ThemeService.instance,
                            builder: (context, _) {
                              final isDark = ThemeService.instance.isDarkMode;
                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  ThemeService.instance.toggleTheme();
                                },
                                onLongPress: () => AppearanceSelectionModal.show(context),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _kNavy.withValues(alpha: 0.85),
                                    border: Border.all(
                                      color: isDark ? _kSunnyYellow : _kSteelBlue,
                                      width: 1.6,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    isDark ? Icons.light_mode_rounded : Icons.nightlight_round,
                                    color: _kSunnyYellow,
                                    size: 19,
                                  ),
                                ),
                              );
                            },
                          ),

                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => setState(() => _navIndex = 3),
                            child: AnimatedBuilder(
                              animation: UserService.instance,
                              builder: (context, _) {
                                final avatarUrl = UserService.instance.resolveAvatarUrl(
                                  UserService.instance.profile.avatarPath,
                                );
                                return Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.16),
                                    border: avatarUrl.isNotEmpty
                                        ? Border.all(
                                            color: Colors.white.withValues(alpha: 0.7),
                                            width: 1.5,
                                          )
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: avatarUrl.isNotEmpty
                                      ? ClipOval(
                                          child: Image.network(
                                            avatarUrl,
                                            width: 38,
                                            height: 38,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => const Icon(
                                              Icons.person,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                          ),
                                        )
                                      : const Icon(
                                          Icons.person,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Row 2: Greeting & Real Full Address (Left Aligned) ──
                  AnimatedBuilder(
                    animation: UserService.instance,
                    builder: (context, _) {
                      final user = UserService.instance.profile;
                      final rawName = user.fullName.trim();
                      final firstName = rawName.isNotEmpty
                          ? rawName.split(' ').first
                          : 'User';
                      final fullAddr = user.fullAddress.trim();
                      final fallbackParts = [
                        user.streetNo.trim(),
                        user.city.trim(),
                      ].where((s) => s.isNotEmpty).join(', ');
                      final displayAddress = fullAddr.isNotEmpty
                          ? fullAddr
                          : (fallbackParts.isNotEmpty
                              ? fallbackParts
                              : 'Address not set');

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${'Hello'.tr}, $firstName! 👋',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.location_on_rounded,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  displayAddress,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 18),

                  // ── Row 3: Rounded Search Bar ──
                  const CareSearchBar(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Promo Banner ───────────────────────────────────────────────
  Widget _buildPromoBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: GestureDetector(
        onTap: () => setState(() => _navIndex = 1),
        child: Container(
          height: 155,
          decoration: BoxDecoration(
            color: _kNavy,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _kNavy.withValues(alpha: 0.16),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Background image: customer/lib/images/homeease_promo_banner.png
              Image.asset(
                'lib/images/homeease_promo_banner.png',
                fit: BoxFit.cover,
                alignment: const Alignment(0.65, 0.0),
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_kNavy, _kHeaderGreen, _kSteelBlue],
                    ),
                  ),
                ),
              ),
              // Deep Midnight Navy -> Dark Slate Blue left-to-right overlay matching mockup
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      _kNavy,
                      _kHeaderGreen.withValues(alpha: 0.94),
                      _kSteelBlue.withValues(alpha: 0.58),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.38, 0.62, 0.85],
                  ),
                ),
              ),
              // Accent Amber Orange bottom-right corner ribbon
              const Positioned(
                bottom: 0,
                right: 0,
                width: 90,
                height: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_kSunnyYellow, _kAmberOrange],
                    ),
                  ),
                ),
              ),
              // Text & Button overlay on the left
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 17,
                          height: 1.22,
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                        ),
                        children: [
                          TextSpan(
                            text: 'Reliable\nHome Services\n',
                            style: TextStyle(color: Colors.white),
                          ),
                          TextSpan(
                            text: 'for a ',
                            style: TextStyle(
                              color: Color(0xFFD6E6F2),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextSpan(
                            text: 'Better Home',
                            style: TextStyle(
                              color: _kSunnyYellow,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // "Book a Service ->" Rich Amber Orange Pill Button
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF59E0B), _kAmberOrange],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: _kAmberOrange.withValues(alpha: 0.40),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Book a Service',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.1,
                            ),
                          ),
                          SizedBox(width: 5),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── In-App Safety & Active Booking Protection Banner ───────────────
  Widget _buildSafetyProtectionBanner() {
    return AnimatedBuilder(
      animation: BookingService.instance,
      builder: (context, _) {
        final activeBookings = BookingService.instance.bookings
            .where((b) => b.status == 'In Progress' || b.status == 'Confirmed')
            .toList();

        if (activeBookings.isEmpty) {
          return const SizedBox.shrink();
        }

        final current = activeBookings.first;

        return Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _kCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: ThemeService.instance.isDarkMode
                  ? const Color(0xFFFFCDD2).withValues(alpha: 0.35)
                  : const Color(0xFFFFCDD2),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.shield_rounded,
                  color: Color(0xFFD90429),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF3A506B),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Active Pro: ${current.caregiverName}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _kText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Live HomeEase SOS Protection Active'.tr,
                      style: TextStyle(fontSize: 11, color: _kSubtext),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => SosSafetySheet.show(context, booking: current),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD90429),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'SOS',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Recent Care Posts Section ──────────────────────────────────
  Widget _buildRecentPostsSection() {
    return AnimatedBuilder(
      animation: PostService.instance,
      builder: (context, _) {
        final posts = PostService.instance.posts;

        return Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(
                'Care Requests & Posts'.tr,
                posts.isEmpty ? 'Add Post'.tr : '${'Add Post'.tr} (${posts.length})',
                actionColorOverride: _kAmberOrange,
                onTap: () => Navigator.pushNamed(context, AppRoutes.addPost),
              ),
              const SizedBox(height: 14),
              if (posts.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.addPost),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: ThemeService.instance.isDarkMode
                            ? _kCard
                            : const Color(0xFFFFF8EE),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: ThemeService.instance.isDarkMode
                              ? _kWarmPeach.withValues(alpha: 0.3)
                              : _kWarmPeach,
                          width: 1.3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ThemeService.instance.isDarkMode
                                  ? _kAmberOrange.withValues(alpha: 0.2)
                                  : _kWarmPeach,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.post_add_rounded,
                              color: _kAmberOrange,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Post a Care Need'.tr,
                                  style: TextStyle(
                                    color: _kText,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Need a plumber, nurse, or carpenter? Tap to add.'.tr,
                                  style: TextStyle(
                                    color: _kSubtext,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: ThemeService.instance.isDarkMode
                                  ? _kAmberOrange.withValues(alpha: 0.22)
                                  : _kWarmPeach,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add_rounded,
                              color: ThemeService.instance.isDarkMode
                                  ? _kSunnyYellow
                                  : _kNavy,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 175,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: posts.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (ctx, i) {
                      final post = posts[i];
                      return _PostCard(post: post);
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ── Active Service Bookings Section ────────────────────────────
  Widget _buildTasksSection() {
    return AnimatedBuilder(
      animation: BookingService.instance,
      builder: (context, _) {
        final bookings = BookingService.instance.bookings;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Active & Scheduled Bookings'.tr,
              '${'See all'.tr} (${bookings.length})',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ActiveBookingsPage()),
                );
              },
            ),
            const SizedBox(height: 14),
            if (bookings.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ActiveBookingsPage(),
                      ),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 22,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: _kCard,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.calendar_month_outlined,
                          size: 38,
                          color: _kSubtext.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No Active Bookings'.tr,
                          style: TextStyle(
                            color: _kText,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Select a caregiver from Caregivers Team and tap "Book Care Now" to create your booking request.'.tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _kSubtext,
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                physics: const NeverScrollableScrollPhysics(),
                itemCount: bookings.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ActiveBookingsPage(),
                      ),
                    );
                  },
                  child: _BookingTile(booking: bookings[i]),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _sectionHeader(
    String title,
    String action, {
    VoidCallback? onTap,
    Color? actionColorOverride,
  }) {
    final isDark = ThemeService.instance.isDarkMode;
    final actionColor =
        actionColorOverride ?? (isDark ? _kSkyCyan : _kSteelBlue);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: _kText,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Text(
              action,
              style: TextStyle(
                color: actionColor,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Booking Tile Component
// ─────────────────────────────────────────────
class _BookingTile extends StatelessWidget {
  final Booking booking;
  const _BookingTile({required this.booking});

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    if (booking.status == 'Requested') {
      statusColor = _kAmberOrange;
    } else if (booking.status == 'Confirmed') {
      statusColor = _kSteelBlue;
    } else if (booking.status == 'Cancelled') {
      statusColor = Colors.redAccent;
    } else {
      statusColor = _kSkyCyan;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(booking.icon, color: statusColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.serviceTitle,
                  style: TextStyle(
                    color: _kText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '${booking.caregiverName} • ${booking.category}',
                  style: TextStyle(color: _kSubtext, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                booking.dateTime.split('•').first.trim(),
                style: TextStyle(
                  color: _kText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  booking.status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (booking.status == 'Completed') ...[
                const SizedBox(height: 5),
                if (booking.customerRating != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 2),
                      Text(
                        booking.customerRating!.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  )
                else
                  GestureDetector(
                    onTap: () => RateProviderSheet.show(context, booking: booking),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star_rounded, size: 11, color: Color(0xFFF59E0B)),
                          SizedBox(width: 3),
                          Text(
                            'Rate',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Post Card Component (Swipable)
// ─────────────────────────────────────────────
class _PostCard extends StatelessWidget {
  final CarePost post;

  const _PostCard({required this.post});

  @override
  Widget build(BuildContext context) {
    final isAccepted = post.status == 'accepted';

    return GestureDetector(
      onTap: () => showQuotationsModal(context, post),
      child: Container(
        width: 285,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isAccepted
                ? const Color(0xFF5BC0DE)
                : const Color(0xFFEAEFF5),
            width: isAccepted ? 1.5 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top Row: Category Chip & Status Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: post.categoryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(post.icon, size: 14, color: post.categoryColor),
                      const SizedBox(width: 6),
                      Text(
                        post.whoNeed,
                        style: TextStyle(
                          color: post.categoryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isAccepted
                        ? const Color(0xFFEAF4FA)
                        : const Color(0xFFEAF4FA),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isAccepted ? 'Booked' : 'Open',
                    style: TextStyle(
                      color: isAccepted
                          ? const Color(0xFF1C2541)
                          : const Color(0xFF3A506B),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            // Title
            Text(
              post.title,
              style: TextStyle(
                color: _kText,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            // Location
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: _kSubtext,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    post.location,
                    style: TextStyle(
                      color: _kSubtext,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            // Date & Time Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 12,
                        color: _kHeaderGreen,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        post.formattedDate,
                        style: TextStyle(
                          color: _kText,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        size: 12,
                        color: _kHeaderGreen,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        post.time,
                        style: TextStyle(
                          color: _kText,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Action Pill: View Quotations
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
              decoration: BoxDecoration(
                color: _kHeaderGreen.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _kHeaderGreen.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.request_quote_rounded,
                    size: 14,
                    color: _kHeaderGreen,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isAccepted
                        ? 'Confirmed Booking'
                        : post.quotationsCount > 0
                        ? 'Quotations (${post.quotationsCount})'
                        : 'View Quotations',
                    style: const TextStyle(
                      color: _kHeaderGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 10,
                    color: _kHeaderGreen,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  HomeEase Brand Header Logo
// ─────────────────────────────────────────────────────────────────────────────
class _HomeEaseLogo extends StatelessWidget {
  final double size;
  final Color color;

  const _HomeEaseLogo({
    this.size = 26,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 0.95),
      painter: _HomeEaseLogoPainter(color),
    );
  }
}

class _HomeEaseLogoPainter extends CustomPainter {
  final Color color;
  const _HomeEaseLogoPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Chimney on top right of roof slope
    final chimney = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.68, h * 0.12, w * 0.13, h * 0.26),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(chimney, fill);

    // Roof and house body with arched door
    final path = Path();
    path.moveTo(w * 0.16, h * 0.88);
    path.lineTo(w * 0.16, h * 0.46);
    path.lineTo(w * 0.08, h * 0.46);
    path.lineTo(w * 0.50, h * 0.10);
    path.lineTo(w * 0.92, h * 0.46);
    path.lineTo(w * 0.84, h * 0.46);
    path.lineTo(w * 0.84, h * 0.88);
    path.lineTo(w * 0.63, h * 0.88);
    path.lineTo(w * 0.63, h * 0.58);
    path.arcToPoint(
      Offset(w * 0.37, h * 0.58),
      radius: Radius.circular(w * 0.13),
      clockwise: false,
    );
    path.lineTo(w * 0.37, h * 0.88);
    path.close();

    canvas.drawPath(path, fill);
  }

  @override
  bool shouldRepaint(covariant _HomeEaseLogoPainter oldDelegate) =>
      oldDelegate.color != color;
}
