import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'peoples_page.dart';
import '../services/booking_service.dart';

// ─────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────
const _kBg          = Color(0xFFF4F7FB);
const _kCard        = Colors.white;
const _kText        = Color(0xFF1A3C5E);
const _kSubtext     = Color(0xFF8FA3B1);
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kGreenActive = Color(0xFF2E7D45);

class CaregiverDetailPage extends StatefulWidget {
  final CaregiverPerson caregiver;
  final bool isRequested;

  const CaregiverDetailPage({
    super.key,
    required this.caregiver,
    this.isRequested = false,
  });

  @override
  State<CaregiverDetailPage> createState() => _CaregiverDetailPageState();
}

class _CaregiverDetailPageState extends State<CaregiverDetailPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  late bool _isBooked;

  @override
  void initState() {
    super.initState();
    _isBooked = widget.caregiver.isRequested || widget.isRequested;
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleBookCare() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F8F8),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.check_circle_rounded, color: _kHeaderGreen, size: 26),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Confirm Booking',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _kText),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Would you like to send a booking request to ${widget.caregiver.name} for ${widget.caregiver.category}?',
              style: const TextStyle(fontSize: 14, color: _kSubtext, height: 1.4),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F7FB),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(widget.caregiver.avatarIcon, color: _kHeaderGreen, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.caregiver.name,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: _kText),
                        ),
                        Text(
                          widget.caregiver.role,
                          style: const TextStyle(fontSize: 11, color: _kSubtext),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: _kSubtext)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              BookingService.instance.addBooking(
                caregiverName: widget.caregiver.name,
                serviceTitle: widget.caregiver.role,
                category: widget.caregiver.category,
                icon: widget.caregiver.avatarIcon,
                avatarGradient: widget.caregiver.avatarGradient,
              );
              setState(() => _isBooked = true);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Booking request sent to ${widget.caregiver.name}! They will contact you shortly.'),
                  backgroundColor: _kHeaderGreen,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _kHeaderGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.caregiver;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, _isBooked);
        }
      },
      child: Scaffold(
        backgroundColor: _kBg,
        body: Stack(
          children: [
          FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Top Hero Header
                    _buildTopHeader(c),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Key Metrics Row (Rating, Exp, Clients, Response)
                          _buildMetricsRow(c),
                          const SizedBox(height: 24),

                          // Qualifications & Certifications
                          _buildSectionTitle('Qualifications & Certifications', Icons.verified_rounded),
                          const SizedBox(height: 12),
                          _buildQualificationsWrap(c),
                          const SizedBox(height: 24),

                          // Experience & About Section
                          _buildSectionTitle('Professional Experience & Bio', Icons.work_history_rounded),
                          const SizedBox(height: 12),
                          _buildBioCard(c),
                          const SizedBox(height: 24),

                          // Specialization Checklist
                          _buildSectionTitle('Services & Specializations', Icons.task_alt_rounded),
                          const SizedBox(height: 12),
                          _buildServicesList(c),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Fixed Bottom Bar with Book Care Button
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEECFF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF6C63FF), size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isBooked ? null : _handleBookCare,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isBooked ? _kGreenActive : _kHeaderGreen,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: _kGreenActive,
                            disabledForegroundColor: Colors.white,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _isBooked ? Icons.check_circle_rounded : Icons.calendar_month_rounded,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isBooked ? 'Requested' : 'Book Care Now',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.2,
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
            ),
          ),
        ],
      ),
    ),
  );
}

  // ── Top Header Widget ──────────────────────────────
  Widget _buildTopHeader(CaregiverPerson c) {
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            children: [
              // Navigation Bar (Back + Title + Share)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context, _isBooked),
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
                    'Caregiver Profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.share_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Caregiver Profile Card
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: c.avatarGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(c.avatarIcon, color: Colors.white, size: 36),
                      ),
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: c.isAvailable ? _kGreenActive : _kSubtext,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                c.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.verified_rounded, size: 18, color: Color(0xFF3ED8B4)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          c.role,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.location_on_rounded, color: Colors.white, size: 13),
                                  const SizedBox(width: 4),
                                  Text(
                                    c.location,
                                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: (c.isAvailable ? const Color(0xFF3ED8B4) : Colors.white).withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                c.isAvailable ? 'Available Now' : 'Busy',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Metrics Row ──────────────────────────────────
  Widget _buildMetricsRow(CaregiverPerson c) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildMetricItem('Rating', '${c.rating} ⭐', '${c.reviewsCount} reviews', const Color(0xFFE09000)),
          _buildDivider(),
          _buildMetricItem('Experience', c.experience, 'Verified pro', const Color(0xFF2D6A4F)),
          _buildDivider(),
          _buildMetricItem('Category', c.category, 'Specialist', const Color(0xFF6C63FF)),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, String sub, Color accent) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(color: _kSubtext, fontSize: 11, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(color: accent, fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(color: _kText, fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 32,
      color: const Color(0xFFE2E8F0),
    );
  }

  // ── Section Title Helper ─────────────────────────
  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _kHeaderGreen, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: _kText,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // ── Qualifications Wrap ──────────────────────────
  Widget _buildQualificationsWrap(CaregiverPerson c) {
    final qualifications = [
      ...c.tags,
      'Government Registered',
      'Background Checked',
      'Advanced Care Certified',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: qualifications.map((q) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _kCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kHeaderGreen.withValues(alpha: 0.2), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified_rounded, size: 14, color: _kHeaderGreen),
              const SizedBox(width: 6),
              Text(
                q,
                style: const TextStyle(
                  color: _kText,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ── Bio Card ─────────────────────────────────────
  Widget _buildBioCard(CaregiverPerson c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${c.name} is a highly dedicated ${c.role} with ${c.experience} of hands-on experience in ${c.location} and surrounding regions. Known for exceptional attention to detail, reliability, and warm professional service.',
            style: const TextStyle(
              color: _kText,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.thumb_up_alt_rounded, size: 16, color: _kHeaderGreen),
              SizedBox(width: 6),
              Text(
                '100% Satisfaction Rate from recent bookings',
                style: TextStyle(
                  color: _kHeaderGreen,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Services Checklist ───────────────────────────
  Widget _buildServicesList(CaregiverPerson c) {
    final services = [
      'Comprehensive ${c.category} Solutions',
      'Professional Equipment & Sanitization Usage',
      'Custom Schedule & On-Demand Booking',
      'Health, Hygiene & Safety Protocol Compliant',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: services.map((s) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F8F8),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded, size: 14, color: _kHeaderGreen),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s,
                    style: const TextStyle(
                      color: _kText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
