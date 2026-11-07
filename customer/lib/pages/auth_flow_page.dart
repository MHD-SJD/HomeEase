import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_routes.dart';
import '../components/auth_page_indicator.dart';
import 'very_first_page.dart';
import 'welcome_page.dart';

// ─────────────────────────────────────────────
//  AuthFlowPage — 2-Step Onboarding with Persistent Indicator
// ─────────────────────────────────────────────
class AuthFlowPage extends StatefulWidget {
  final int initialPage;

  const AuthFlowPage({
    super.key,
    this.initialPage = 0,
  });

  @override
  State<AuthFlowPage> createState() => _AuthFlowPageState();
}

class _AuthFlowPageState extends State<AuthFlowPage> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
    _pageController = PageController(initialPage: widget.initialPage);

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    if (page < 0 || page > 1) return;
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    // 2-step onboarding: Step 0 (VeryFirst), Step 1 (Welcome with well.png)
    final bool isDarkBottom = _currentPage == 1;

    return Scaffold(
      backgroundColor: isDarkBottom ? const Color(0xFF1B4D3E) : Colors.white,
      body: Stack(
        children: [
          // ── 1. Swipeable / Navigable 2 Onboarding Pages ──
          PageView(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            children: [
              // Step 0: VeryFirst Page (Welcome Wave)
              VeryFirstPage(
                isEmbedded: true,
                onContinue: () => _goToPage(1),
              ),

              // Step 1: Welcome Page (well.png + Login/Register)
              WelcomePage(
                isEmbedded: true,
                onBack: () => _goToPage(0),
                onSignUp: () => Navigator.pushNamed(context, AppRoutes.signup),
                onLogin: () => Navigator.pushNamed(context, AppRoutes.login),
              ),
            ],
          ),

          // ── 2. Persistent Floating Page Indicator (Step 0 only) ──
          if (!isDarkBottom)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
            child: SafeArea(
              top: false,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDarkBottom
                        ? Colors.black.withValues(alpha: 0.22)
                        : Colors.black.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: AuthPageIndicator(
                    activeIndex: _currentPage,
                    itemCount: 2,
                    activeColor: isDarkBottom ? Colors.white : const Color(0xFF2D6A4F),
                    inactiveColor: isDarkBottom
                        ? Colors.white.withValues(alpha: 0.35)
                        : const Color(0xFF2D6A4F).withValues(alpha: 0.25),
                    onTap: _goToPage,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
