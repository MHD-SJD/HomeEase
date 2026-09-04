import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/user_service.dart';

// ─────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────
const _kBg          = Color(0xFFF4F7FB);
const _kCard        = Colors.white;
const _kText        = Color(0xFF1A3C5E);
const _kSubtext     = Color(0xFF8FA3B1);
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kGreenLight  = Color(0xFFE9F5EC);

class PersonalDetailsPage extends StatefulWidget {
  const PersonalDetailsPage({super.key});

  @override
  State<PersonalDetailsPage> createState() => _PersonalDetailsPageState();
}

class _PersonalDetailsPageState extends State<PersonalDetailsPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..forward();
    _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0.04, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: AnimatedBuilder(
            animation: UserService.instance,
            builder: (context, _) {
              final p = UserService.instance.profile;
              final hasData = UserService.instance.hasProfile;
              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // ── Header ──
                  _buildHeader(p, context),

                  if (!hasData)
                    SliverFillRemaining(
                      child: _buildEmptyState(),
                    )
                  else ...[
                    // ── Basic Info ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        child: _buildSection(
                          title: 'Basic Information',
                          icon: Icons.person_outline_rounded,
                          iconColor: const Color(0xFF2BAAAA),
                          iconBg: const Color(0xFFE8F8F8),
                          items: [
                            _DetailRow(label: 'Full Name', value: p.fullName, icon: Icons.badge_outlined),
                            _DetailRow(label: 'Age', value: p.age.isNotEmpty ? '${p.age} years' : '—', icon: Icons.cake_outlined),
                          ],
                        ),
                      ),
                    ),

                    // ── Contact ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _buildSection(
                          title: 'Contact Information',
                          icon: Icons.contact_phone_outlined,
                          iconColor: const Color(0xFF6C63FF),
                          iconBg: const Color(0xFFEEECFF),
                          items: [
                            _DetailRow(label: 'Email Address', value: p.email, icon: Icons.email_outlined),
                            _DetailRow(label: 'Phone Number', value: p.phone.isNotEmpty ? p.phone : '—', icon: Icons.phone_outlined),
                          ],
                        ),
                      ),
                    ),

                    // ── Address ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _buildSection(
                          title: 'Address Information',
                          icon: Icons.location_on_outlined,
                          iconColor: const Color(0xFFE09000),
                          iconBg: const Color(0xFFFFF4E4),
                          items: [
                            _DetailRow(label: 'Street / No.', value: p.streetNo.isNotEmpty ? p.streetNo : '—', icon: Icons.home_outlined),
                            _DetailRow(label: 'City', value: p.city.isNotEmpty ? p.city : '—', icon: Icons.location_city_outlined),
                            _DetailRow(label: 'Hometown', value: p.hometown.isNotEmpty ? p.hometown : '—', icon: Icons.map_outlined),
                            _DetailRow(label: 'Full Address', value: p.fullAddress.isNotEmpty ? p.fullAddress : '—', icon: Icons.pin_drop_outlined),
                          ],
                        ),
                      ),
                    ),

                    // ── Account status chip ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _kHeaderGreen.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _kHeaderGreen.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _kGreenLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.verified_rounded, color: _kHeaderGreen, size: 20),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Account Verified',
                                      style: TextStyle(color: _kHeaderGreen, fontSize: 14, fontWeight: FontWeight.w800),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Your account is active and in good standing.',
                                      style: TextStyle(color: _kSubtext, fontSize: 11, height: 1.3),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ── Top Header ──
  SliverToBoxAdapter _buildHeader(UserProfile p, BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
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
                // Nav Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                    const Text(
                      'Personal Details',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 40), // balance
                  ],
                ),
                const SizedBox(height: 24),

                // Avatar + name
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3ECFCF), Color(0xFF6C63FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: const Icon(Icons.person_rounded, color: Colors.white, size: 42),
                ),
                const SizedBox(height: 12),
                Text(
                  p.fullName.isNotEmpty ? p.fullName : 'New Member',
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  p.email.isNotEmpty ? p.email : 'No email saved',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Section container ──
  Widget _buildSection({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required List<_DetailRow> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: iconColor, size: 16),
            ),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(color: _kText, fontSize: 15, fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: _kCard,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
            ],
          ),
          child: Column(
            children: List.generate(items.length, (i) {
              return Column(
                children: [
                  _buildDetailTile(items[i]),
                  if (i < items.length - 1)
                    const Divider(height: 1, indent: 56, endIndent: 16, color: Color(0xFFF0F4F8)),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailTile(_DetailRow row) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: _kBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(row.icon, color: _kSubtext, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.label, style: const TextStyle(color: _kSubtext, fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  row.value,
                  style: const TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: _kHeaderGreen.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person_search_rounded, color: _kHeaderGreen, size: 40),
            ),
            const SizedBox(height: 20),
            const Text(
              'No Profile Data',
              style: TextStyle(color: _kText, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Register an account to see your personal details here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _kSubtext, fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Simple data holder ──
class _DetailRow {
  final String label;
  final String value;
  final IconData icon;
  const _DetailRow({required this.label, required this.value, required this.icon});
}
