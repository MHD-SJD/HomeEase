import 'package:flutter/material.dart';
import '../routers/app_routes.dart';
import '../theme/app_colors.dart';

class OnboardingSlide {
  final String badgeText;
  final IconData badgeIcon;
  final String title;
  final String subtitle;
  final String featurePill;

  const OnboardingSlide({
    required this.badgeText,
    required this.badgeIcon,
    required this.title,
    required this.subtitle,
    required this.featurePill,
  });
}

class ModernLayeredWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.86);

    // Smooth organic S-curve
    final firstControlPoint = Offset(size.width * 0.25, size.height * 0.94);
    final firstEndPoint = Offset(size.width * 0.52, size.height * 0.85);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    final secondControlPoint = Offset(size.width * 0.78, size.height * 0.76);
    final secondEndPoint = Offset(size.width, size.height * 0.90);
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

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingSlide> _slides = const [
    OnboardingSlide(
      badgeText: '⚡ Instant Job Alerts',
      badgeIcon: Icons.bolt_rounded,
      title: 'Welcome, Partner!',
      subtitle:
          'Connect with thousands of local clients, accept on-demand emergency requests, and manage your daily bookings with ease.',
      featurePill: '📍 Real-Time Navigation & Client Visits',
    ),
    OnboardingSlide(
      badgeText: '⏱️ Live Work Execution',
      badgeIcon: Icons.timer_outlined,
      title: 'Track Work in Real-Time',
      subtitle:
          'Check-in at job locations with one tap, track working time with an accurate live timer, and upload before/after photo evidence.',
      featurePill: '📸 Multi-Stage Photo Evidence & Checklist',
    ),
    OnboardingSlide(
      badgeText: '🛡️ Digital E-Warranty',
      badgeIcon: Icons.verified_rounded,
      title: 'Guaranteed Payouts & Invoices',
      subtitle:
          'Issue digital warranty certificates with custom terms, itemize replaced parts with transparent pricing, and get fast payout settlements.',
      featurePill: '💰 Instant Invoicing & Fast Bank Payouts',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
      );
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  void _skipToLogin() {
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final topPadding = mediaQuery.padding.top;
    final screenHeight = mediaQuery.size.height;
    final currentSlide = _slides[_currentPage];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Stack(
          children: [
            Column(
              children: [
                // 1. Top Image Section with Modern Curved Wave (~54% screen height)
                SizedBox(
                  height: screenHeight * 0.54,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      // Accent Wave Shadow/Glow Background
                      Positioned.fill(
                        child: ClipPath(
                          clipper: ModernLayeredWaveClipper(),
                          child: Container(
                            color: const Color(0xFF1E4E3D),
                          ),
                        ),
                      ),
                      // Main Image with Wave Clipper
                      Positioned.fill(
                        child: ClipPath(
                          clipper: ModernLayeredWaveClipper(),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                'lib/Assets/images/image_01.png',
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: const Color(0xFF235B47),
                                    child: const Center(
                                      child: Icon(Icons.handyman_rounded, size: 70, color: Colors.white70),
                                    ),
                                  );
                                },
                              ),
                              // Cinematic Vignette Overlay
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.black.withValues(alpha: 0.45),
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.25),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Floating Interactive Badge on Image (Slide-specific)
                      Positioned(
                        bottom: 30,
                        right: 20,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Container(
                            key: ValueKey<int>(_currentPage),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(currentSlide.badgeIcon, size: 16, color: AppColors.primaryGreen),
                                const SizedBox(width: 6),
                                Text(
                                  currentSlide.badgeText,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.darkForest,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Bottom Content Carousel Section
                Expanded(
                  child: Column(
                    children: [
                      // Swipeable PageView for text content
                      Expanded(
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: _slides.length,
                          onPageChanged: (index) {
                            setState(() {
                              _currentPage = index;
                            });
                          },
                          itemBuilder: (context, index) {
                            final slide = _slides[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 28.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 12),
                                  // Feature Tag Pill
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.lightMint,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      slide.featurePill,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.deepEvergreen,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // Heading Title
                                  Text(
                                    slide.title,
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF142B44),
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Subtitle description
                                  Text(
                                    slide.subtitle,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.5,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),

                      // 3. Bottom Controls & Indicators
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                        child: _currentPage < _slides.length - 1
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // Skip Button
                                  TextButton(
                                    onPressed: _skipToLogin,
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.grey.shade600,
                                    ),
                                    child: const Text(
                                      'Skip',
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                    ),
                                  ),

                                  // Animated Smooth Capsule Dots Indicator
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: List.generate(_slides.length, (i) {
                                      final isSelected = i == _currentPage;
                                      return AnimatedContainer(
                                        duration: const Duration(milliseconds: 300),
                                        margin: const EdgeInsets.symmetric(horizontal: 4),
                                        width: isSelected ? 26 : 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: isSelected ? const Color(0xFF265D48) : const Color(0xFFE2E8F0),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                      );
                                    }),
                                  ),

                                  // Next Circular Button
                                  ElevatedButton(
                                    onPressed: _nextPage,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF265D48),
                                      foregroundColor: Colors.white,
                                      shape: const CircleBorder(),
                                      padding: const EdgeInsets.all(16),
                                      elevation: 3,
                                    ),
                                    child: const Icon(Icons.arrow_forward_rounded, size: 22),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Final Slide: Full Action Buttons
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF265D48),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 14),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            elevation: 2,
                                          ),
                                          onPressed: () {
                                            Navigator.pushReplacementNamed(context, AppRoutes.signup);
                                          },
                                          child: const Text(
                                            'Register as Partner',
                                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: const Color(0xFF265D48),
                                            side: const BorderSide(color: Color(0xFF265D48), width: 1.5),
                                            padding: const EdgeInsets.symmetric(vertical: 14),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          onPressed: () {
                                            Navigator.pushReplacementNamed(context, AppRoutes.login);
                                          },
                                          child: const Text(
                                            'Sign In',
                                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  // Quick Explore Dashboard Link
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pushReplacementNamed(context, AppRoutes.home);
                                    },
                                    child: const Text(
                                      'Explore Dashboard Preview →',
                                      style: TextStyle(
                                        color: AppColors.primaryGreen,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Top Left "Home Ease Partner" Glassmorphism Pill Badge
            Positioned(
              top: topPadding + 14,
              left: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.home_repair_service_rounded,
                      color: Color(0xFF4ADE80),
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Home Ease Partner',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
