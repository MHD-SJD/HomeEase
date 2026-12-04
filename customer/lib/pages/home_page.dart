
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
const _kHeaderGreen = Color(0xFF2D6A4F);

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
  int _promoPage = 0;
  final PageController _promoCtrl = PageController();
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
    _promoCtrl.dispose();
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
            onTap: (i) => setState(() => _navIndex = i),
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
                  color: isDark ? const Color(0xFF1C4438) : const Color(0xFFE2E8F0),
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
                  color: const Color(0xFF2D6A4F).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.post_add_rounded,
                  color: Color(0xFF2D6A4F),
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
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    _buildPromoBanner(),
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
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
                    _buildBookAServiceSection(),
                    _buildSafetyProtectionBanner(),
                    _buildRecentPostsSection(),
                    _buildTasksSection(),
                    const SizedBox(height: 110),
                  ],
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
        color: Color(0xFF144D37),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Background modern house image
          Positioned.fill(
            child: Image.asset(
              'lib/images/homeease_header_background.png',
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          // Subtle green gradient overlay on the left to ensure high contrast & clarity
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    const Color(0xFF0F3E2C).withValues(alpha: 0.88),
                    const Color(0xFF0F3E2C).withValues(alpha: 0.50),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.55, 1.0],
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
                                    color: Colors.white.withValues(alpha: 0.16),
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
                                    top: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(2.5),
                                      constraints: const BoxConstraints(
                                        minWidth: 17,
                                        minHeight: 17,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFE53935),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        unread > 99 ? '99+' : '$unread',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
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
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'lib/images/logo.png',
                                width: 28,
                                height: 28,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const _HomeEaseLogo(size: 26, color: Colors.white),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'HomeEase',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Home Services at Your Doorstep'.tr,
                            style: const TextStyle(
                              color: Color(0xFFBCE3CA),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ],
                      ),

                      // Right: Single Profile Avatar Circle (matching reference UI)
                      GestureDetector(
                        onTap: () => setState(() => _navIndex = 3),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Row 2: Greeting & Location (Left Aligned) ──
                  AnimatedBuilder(
                    animation: UserService.instance,
                    builder: (context, _) {
                      final user = UserService.instance.profile;
                      final rawName = user.fullName.trim();
                      final firstName = (rawName.isEmpty || rawName.contains('Praveen'))
                          ? 'Sehansa'
                          : rawName.split(' ').first;
                      final location = (user.city.trim().isNotEmpty && user.city.trim() != 'Colombo')
                          ? '${user.city.trim()}, Sri Lanka'
                          : 'Colombo 07, Sri Lanka';

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${'Hello'.tr}, $firstName! 👋',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => _showLocationPicker(context),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  location,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.24),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ],
                            ),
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

  void _showLocationPicker(BuildContext context) {
    HapticFeedback.lightImpact();
    final locations = [
      'Colombo 07, Sri Lanka',
      'Colombo 03, Sri Lanka',
      'Colombo 04, Sri Lanka',
      'Dehiwala, Sri Lanka',
      'Kandy, Sri Lanka',
      'Kurunegala, Sri Lanka',
      'Galle, Sri Lanka',
      'Negombo, Sri Lanka',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Select Your Service Location'.tr,
              style: const TextStyle(
                color: Color(0xFF1A3C5E),
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            ...locations.map((loc) {
              return ListTile(
                dense: true,
                leading: const Icon(Icons.location_on_rounded, color: Color(0xFF2D6A4F)),
                title: Text(loc, style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () {
                  final cityPart = loc.split(',').first.trim();
                  UserService.instance.updateProfile(
                    UserService.instance.profile.copyWith(city: cityPart),
                  );
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  // ── Promo Banner Carousel with Dots ────────────────────────────
  Widget _buildPromoBanner() {
    final slides = [
      (
        topLines: 'Reliable\nHome Services\n',
        accentLine: 'for a Better Home',
        btnLabel: 'Book a Service',
        onTap: () => setState(() => _navIndex = 1),
<<<<<<< HEAD
      ),
      (
        topLines: 'Instant Free\nVerified Experts\n',
        accentLine: 'Available Today',
        btnLabel: 'Quick Booking',
        onTap: () => Navigator.pushNamed(context, AppRoutes.quickBooking),
      ),
      (
        topLines: 'Post Any Home\nRepair Need &\n',
        accentLine: 'Compare Quotes',
        btnLabel: 'Post a Request',
        onTap: () => Navigator.pushNamed(context, AppRoutes.addPost),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
      child: Column(
        children: [
          SizedBox(
            height: 152,
            child: PageView.builder(
              controller: _promoCtrl,
              itemCount: slides.length,
              onPageChanged: (idx) => setState(() => _promoPage = idx),
              itemBuilder: (context, idx) {
                final slide = slides[idx];
                return GestureDetector(
                  onTap: slide.onTap,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'lib/images/homeease_promo_banner.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFFD6F5EC),
                                  Color(0xFFE8F8F5),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 17,
                                    height: 1.2,
                                    color: Color(0xFF0F2D1F),
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.3,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: slide.topLines,
                                      style: const TextStyle(color: Color(0xFF0F2D1F)),
                                    ),
                                    TextSpan(
                                      text: slide.accentLine,
                                      style: const TextStyle(
                                        color: Color(0xFF1B6B4A),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF145339),
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF145339).withValues(alpha: 0.30),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      slide.btnLabel,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.1,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 13.5,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
=======
        child: Container(
          height: 155,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 4),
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
                errorBuilder: (_, __, ___) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFD6F5EC),
                        Color(0xFFE8F8F5),
>>>>>>> origin/moon
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(slides.length, (idx) {
              final active = idx == _promoPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 15 : 8,
                height: 5.5,
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF1B5E3F) : const Color(0xFFD1D8E0),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── "Book a Service" 3-Card Action Row (matching reference UI) ──
  Widget _buildBookAServiceSection() {
    final isDark = ThemeService.instance.isDarkMode;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F1E36);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Book a Service'.tr,
            style: TextStyle(
              color: titleColor,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ServiceActionCard(
                    bgColor: isDark ? const Color(0xFF112C23) : const Color(0xFFF0FDF4),
                    borderColor: isDark ? const Color(0xFF1E4D3B) : const Color(0xFFDCFCE7),
                    iconBgColor: isDark ? const Color(0xFF1A4333) : const Color(0xFFDCFCE7),
                    icon: Icons.bolt_rounded,
                    iconColor: const Color(0xFF22C55E),
                    title: 'Quick Booking\nRequest',
                    subtitle: 'Get instant service\nfrom available providers',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.quickBooking),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _ServiceActionCard(
                    bgColor: isDark ? const Color(0xFF1B1932) : const Color(0xFFF6F4FF),
                    borderColor: isDark ? const Color(0xFF2E2A54) : const Color(0xFFEDE9FE),
                    iconBgColor: isDark ? const Color(0xFF28244A) : const Color(0xFFEDE9FE),
                    icon: Icons.assignment_outlined,
                    iconColor: const Color(0xFF7C3AED),
                    title: 'Service Post',
                    subtitle: 'Post your need and\nreceive quotations',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.addPost),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _ServiceActionCard(
                    bgColor: isDark ? const Color(0xFF2B2214) : const Color(0xFFFFFAF0),
                    borderColor: isDark ? const Color(0xFF47371E) : const Color(0xFFFEF3C7),
                    iconBgColor: isDark ? const Color(0xFF3E301A) : const Color(0xFFFEF3C7),
                    icon: Icons.calendar_month_outlined,
                    iconColor: const Color(0xFFD97706),
                    title: 'Normal Service\nRequest',
                    subtitle: 'Schedule a service\nfor a preferred date',
                    onTap: () => setState(() => _navIndex = 1),
                  ),
                ),
              ],
            ),
          ),
        ],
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFCDD2), width: 1.2),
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
                            color: Color(0xFF2E7D45),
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

  // ── Recent Care Posts Section (shown when customer has active posts) ────
  Widget _buildRecentPostsSection() {
    return AnimatedBuilder(
      animation: PostService.instance,
      builder: (context, _) {
        final posts = PostService.instance.posts;
        if (posts.isEmpty) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(
                'Care Requests & Posts'.tr,
                '${'Add Post'.tr} (${posts.length})',
                onTap: () => Navigator.pushNamed(context, AppRoutes.addPost),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 175,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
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

  // ── My Bookings Section ────────────────────────────────────────
  Widget _buildTasksSection() {
    return AnimatedBuilder(
      animation: BookingService.instance,
      builder: (context, _) {
        final bookings = BookingService.instance.bookings;
        final isDark = ThemeService.instance.isDarkMode;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'My Bookings'.tr,
              '${'See All'.tr} (${bookings.length})',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ActiveBookingsPage()),
                );
              },
            ),
            const SizedBox(height: 12),
            if (bookings.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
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
                      vertical: 24,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: _kCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFFEDF2F7),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          size: 36,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No Active Bookings'.tr,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF0F1E36),
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Your booking requests and scheduled services will appear here.'.tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _kSubtext,
                            fontSize: 12,
                            height: 1.35,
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
                padding: const EdgeInsets.symmetric(horizontal: 18),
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

  Widget _sectionHeader(String title, String action, {VoidCallback? onTap}) {
    final isDark = ThemeService.instance.isDarkMode;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F1E36);
    final actionColor = isDark ? const Color(0xFF52B788) : const Color(0xFF1B5E3F);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: titleColor,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  action,
                  style: TextStyle(
                    color: actionColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 3),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: actionColor,
                  size: 11.5,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  "Book a Service" Pastel Action Card
// ─────────────────────────────────────────────
class _ServiceActionCard extends StatelessWidget {
  final Color bgColor;
  final Color borderColor;
  final Color iconBgColor;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ServiceActionCard({
    required this.bgColor,
    required this.borderColor,
    required this.iconBgColor,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeService.instance.isDarkMode;
    final textColor = isDark ? Colors.white : const Color(0xFF0F1E36);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 12, 10, 13),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: 1.1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: subColor,
                ),
              ],
            ),
            const SizedBox(height: 11),
            Text(
              title,
              style: TextStyle(
                color: textColor,
                fontSize: 12.2,
                fontWeight: FontWeight.w800,
                height: 1.2,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: TextStyle(
                color: subColor,
                fontSize: 9.8,
                fontWeight: FontWeight.w500,
                height: 1.28,
              ),
            ),
          ],
        ),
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
      statusColor = const Color(0xFFE09000);
    } else if (booking.status == 'Confirmed') {
      statusColor = const Color(0xFF2D6A4F);
    } else if (booking.status == 'Cancelled') {
      statusColor = Colors.redAccent;
    } else {
      statusColor = const Color(0xFF2BAAAA);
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
                ? const Color(0xFF52B788)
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
                        ? const Color(0xFFE9F5EC)
                        : const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isAccepted ? 'Booked' : 'Open',
                    style: TextStyle(
                      color: isAccepted
                          ? const Color(0xFF1B5E20)
                          : const Color(0xFF2E7D45),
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
