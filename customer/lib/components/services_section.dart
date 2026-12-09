import 'package:flutter/material.dart';
import '../pages/service_category_detail_page.dart';
import '../services/api_client.dart';
import '../services/language_service.dart';
import '../services/theme_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Services Section Component — 10 Core Home & Care Services
// ─────────────────────────────────────────────────────────────────────────────

enum ServiceIconType {
  faucet,
  electrical,
  carpentry,
  painting,
  cleaning,
  gardening,
  ac,
  appliance,
  masonry,
  caregiving,
  other,
}

class CareService {
  final String id;
  final String label;
  final String displayLabel;
  final String description;
  final String priceEstimate;
  final Color bg;
  final Color fg;
  final IconData icon;
  final ServiceIconType iconType;

  const CareService({
    required this.id,
    required this.label,
    required this.displayLabel,
    required this.description,
    required this.priceEstimate,
    required this.bg,
    required this.fg,
    this.icon = Icons.handyman_rounded,
    required this.iconType,
  });

  Widget buildIcon(double size) {
    switch (iconType) {
      case ServiceIconType.faucet:
        return CustomPaint(
          size: Size(size, size),
          painter: _FaucetIconPainter(fg),
        );
      case ServiceIconType.electrical:
        return Icon(Icons.bolt_rounded, color: fg, size: size * 1.15);
      case ServiceIconType.carpentry:
        return CustomPaint(
          size: Size(size, size),
          painter: _HammerPainter(fg),
        );
      case ServiceIconType.painting:
        return Icon(Icons.format_paint_rounded, color: fg, size: size * 1.02);
      case ServiceIconType.cleaning:
        return Icon(Icons.auto_awesome_rounded, color: fg, size: size * 1.02);
      case ServiceIconType.gardening:
        return Icon(Icons.eco_rounded, color: fg, size: size * 1.05);
      case ServiceIconType.ac:
        return CustomPaint(
          size: Size(size, size),
          painter: _AcUnitPainter(fg),
        );
      case ServiceIconType.appliance:
        return Icon(Icons.local_laundry_service_rounded, color: fg, size: size * 1.02);
      case ServiceIconType.masonry:
        return CustomPaint(
          size: Size(size, size),
          painter: _BrickWallPainter(fg),
        );
      case ServiceIconType.caregiving:
        return Icon(Icons.volunteer_activism_rounded, color: fg, size: size * 1.05);
      case ServiceIconType.other:
        return Icon(Icons.category_rounded, color: fg, size: size * 1.05);
    }
  }
}

const List<CareService> kDefaultServices = [
  CareService(
    id: 'plumbing',
    label: 'Plumbing',
    displayLabel: 'Plumbing',
    description: 'Certified emergency leak repairs, pipe fitting & installations',
    priceEstimate: 'LKR 3,500',
    bg: Color(0xFFE2F7F6),
    fg: Color(0xFF009EA0),
    icon: Icons.plumbing_rounded,
    iconType: ServiceIconType.faucet,
  ),
  CareService(
    id: 'electrical',
    label: 'Electrical',
    displayLabel: 'Electrical',
    description: 'Wiring, switchboard repairs, breaker fixes & electrical safety',
    priceEstimate: 'LKR 3,200',
    bg: Color(0xFFFEF5D8),
    fg: Color(0xFFF59E0B),
    icon: Icons.electrical_services_rounded,
    iconType: ServiceIconType.electrical,
  ),
  CareService(
    id: 'carpentry',
    label: 'Carpentry',
    displayLabel: 'Carpentry',
    description: 'Furniture woodwork, door locks, hinges & timber repairs',
    priceEstimate: 'LKR 3,000',
    bg: Color(0xFFFDEAEF),
    fg: Color(0xFFE84E67),
    icon: Icons.carpenter_rounded,
    iconType: ServiceIconType.carpentry,
  ),
  CareService(
    id: 'painting',
    label: 'Painting',
    displayLabel: 'Painting',
    description: 'Interior & exterior wall painting, waterproof coats & touchups',
    priceEstimate: 'LKR 4,500',
    bg: Color(0xFFFFF0DE),
    fg: Color(0xFFF97316),
    icon: Icons.format_paint_rounded,
    iconType: ServiceIconType.painting,
  ),
  CareService(
    id: 'cleaning',
    label: 'Cleaning',
    displayLabel: 'Cleaning',
    description: 'Comprehensive house sanitization, dusting & deep cleaning',
    priceEstimate: 'LKR 3,800',
    bg: Color(0xFFF0ECFD),
    fg: Color(0xFF8B5CF6),
    icon: Icons.cleaning_services_rounded,
    iconType: ServiceIconType.cleaning,
  ),
  CareService(
    id: 'gardening',
    label: 'Gardening',
    displayLabel: 'Gardening',
    description: 'Lawn mowing, tree trimming, garden weed cleanup & landscaping',
    priceEstimate: 'LKR 2,800',
    bg: Color(0xFFEBF7ED),
    fg: Color(0xFF2E7D32),
    icon: Icons.yard_rounded,
    iconType: ServiceIconType.gardening,
  ),
  CareService(
    id: 'ac_services',
    label: 'AC Services',
    displayLabel: 'AC Services',
    description: 'Air conditioner chemical wash, gas refill, filter clean & repairs',
    priceEstimate: 'LKR 4,200',
    bg: Color(0xFFE0F2FE),
    fg: Color(0xFF0288D1),
    icon: Icons.ac_unit_rounded,
    iconType: ServiceIconType.ac,
  ),
  CareService(
    id: 'appliance_repair',
    label: 'Appliance Repair',
    displayLabel: 'Appliance\nRepair',
    description: 'Washing machines, refrigerators, microwave & cooker servicing',
    priceEstimate: 'LKR 3,500',
    bg: Color(0xFFEEF0FD),
    fg: Color(0xFF6366F1),
    icon: Icons.local_laundry_service_rounded,
    iconType: ServiceIconType.appliance,
  ),
  CareService(
    id: 'masonry_tiling',
    label: 'Masonry & Tiling',
    displayLabel: 'Masonry &\nTiling',
    description: 'Tile floor replacement, bathroom grouting & brick masonry fixes',
    priceEstimate: 'LKR 4,000',
    bg: Color(0xFFFFECEB),
    fg: Color(0xFFDC2626),
    icon: Icons.grid_view_rounded,
    iconType: ServiceIconType.masonry,
  ),
  CareService(
    id: 'caregiving',
    label: 'Caregiving',
    displayLabel: 'Caregiving',
    description: 'Compassionate elderly companion assistance & daily living care',
    priceEstimate: 'LKR 3,600',
    bg: Color(0xFFFDEBF2),
    fg: Color(0xFFE11D48),
    icon: Icons.volunteer_activism_rounded,
    iconType: ServiceIconType.caregiving,
  ),
  CareService(
    id: 'other',
    label: 'Other',
    displayLabel: 'Other',
    description: 'Custom home tasks, miscellaneous fixes & specialized service requests',
    priceEstimate: 'Custom',
    bg: Color(0xFFF1F5F9),
    fg: Color(0xFF475569),
    icon: Icons.category_rounded,
    iconType: ServiceIconType.other,
  ),
];

class ServicesSection extends StatefulWidget {
  final String title;
  final String actionLabel;
  final List<CareService>? services;
  final ValueChanged<CareService>? onServiceTap;
  final VoidCallback? onActionTap;

  const ServicesSection({
    super.key,
    this.title = 'Services',
    this.actionLabel = 'See All',
    this.services,
    this.onServiceTap,
    this.onActionTap,
  });

  @override
  State<ServicesSection> createState() => _ServicesSectionState();
}

class _ServicesSectionState extends State<ServicesSection> {
  List<CareService> _liveCategories = List<CareService>.from(kDefaultServices);

  @override
  void initState() {
    super.initState();
    if (widget.services != null) {
      _liveCategories = widget.services!;
    } else {
      _fetchCategoriesFromDb();
    }
  }

  static Color _hexColor(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      if (val != null) return Color(val);
    }
    return fallback;
  }

  static ServiceIconType _detectIconType(String name, String? iconName) {
    final s = '${name.toLowerCase()} ${(iconName ?? '').toLowerCase()}';
    if (s.contains('plumb')) return ServiceIconType.faucet;
    if (s.contains('electr')) return ServiceIconType.electrical;
    if (s.contains('carpent') || s.contains('wood')) return ServiceIconType.carpentry;
    if (s.contains('paint')) return ServiceIconType.painting;
    if (s.contains('clean')) return ServiceIconType.cleaning;
    if (s.contains('garden') || s.contains('landscap') || s.contains('park')) return ServiceIconType.gardening;
    if (s.contains('ac') || s.contains('air')) return ServiceIconType.ac;
    if (s.contains('appliance')) return ServiceIconType.appliance;
    if (s.contains('mason') || s.contains('tile')) return ServiceIconType.masonry;
    if (s.contains('nurse') || s.contains('elder') || s.contains('baby') || s.contains('care')) {
      return ServiceIconType.caregiving;
    }
    return ServiceIconType.other;
  }

  Future<void> _fetchCategoriesFromDb() async {
    try {
      final res = await ApiClient.instance.get('/services/categories', authenticated: false);
      if (res.isSuccess && res.data is List) {
        final list = res.data as List;
        final merged = List<CareService>.from(kDefaultServices);
        const builtInAliases = [
          'plumb',
          'electr',
          'carpent',
          'paint',
          'clean',
          'garden',
          'landscap',
          'ac ',
          'ac_',
          'air cond',
          'appliance',
          'mason',
          'nurse',
          'elder',
          'baby',
          'caregiv',
        ];
        for (final item in list) {
          if (item is Map) {
            final name = item['name']?.toString() ?? '';
            if (name.isEmpty) continue;
            final lower = name.toLowerCase();
            final alreadyCovered = builtInAliases.any((a) => lower.contains(a)) ||
                merged.any((m) => m.label.toLowerCase() == lower);
            if (!alreadyCovered) {
              final desc = item['description']?.toString() ?? 'Professional home care service';
              final iconName = item['icon_name']?.toString();
              final fg = _hexColor(item['color']?.toString(), const Color(0xFF2BAAAA));
              final bg = _hexColor(item['bg']?.toString(), const Color(0xFFE8F8F8));
              merged.add(
                CareService(
                  id: item['id']?.toString() ?? lower.replaceAll(' ', '_'),
                  label: name,
                  displayLabel: name,
                  description: desc,
                  priceEstimate: 'LKR 3,500',
                  bg: bg,
                  fg: fg,
                  iconType: _detectIconType(name, iconName),
                ),
              );
            }
          }
        }
        if (mounted) {
          setState(() => _liveCategories = merged);
        }
      }
    } catch (_) {}
  }

  void _showAllServicesModal(BuildContext context, List<CareService> activeServices) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AllServicesSheet(services: activeServices, onSelect: widget.onServiceTap),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = widget.services ?? _liveCategories;
    final isDark = ThemeService.instance.isDarkMode;
    final textColor = ThemeService.instance.text;
    final accentColor = isDark ? const Color(0xFF5BC0DE) : const Color(0xFF3A506B);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title.tr,
                style: TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              GestureDetector(
                onTap: widget.onActionTap ?? () => _showAllServicesModal(context, services),
                child: Row(
                  children: [
                    Text(
                      '${widget.actionLabel.tr} (${services.length})',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward_ios_rounded, color: accentColor, size: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              // Row 1: First 5 services
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < 5 && i < services.length; i++)
                    Expanded(
                      child: _buildServiceItem(context, services[i]),
                    ),
                ],
              ),
              if (services.length > 5) ...[
                const SizedBox(height: 14),
                // Row 2: Next 6 services
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 5; i < 11 && i < services.length; i++)
                      Expanded(
                        child: _buildServiceItem(context, services[i]),
                      ),
                    if (services.length < 11)
                      const Spacer(),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  Widget _buildServiceItem(BuildContext context, CareService service) {
    return _ServiceItemWidget(
      service: service,
      onTap: () {
        if (widget.onServiceTap != null) {
          widget.onServiceTap!(service);
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ServiceCategoryDetailPage(service: service),
            ),
          );
        }
      },
    );
  }
}

class _ServiceItemWidget extends StatefulWidget {
  final CareService service;
  final VoidCallback onTap;

  const _ServiceItemWidget({
    required this.service,
    required this.onTap,
  });

  @override
  State<_ServiceItemWidget> createState() => _ServiceItemWidgetState();
}

class _ServiceItemWidgetState extends State<_ServiceItemWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.92,
      upperBound: 1.0,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final isDark = ThemeService.instance.isDarkMode;
    final cardBg = isDark ? const Color(0xFF1C2541) : s.bg;

    return GestureDetector(
      onTapDown: (_) => _ctrl.reverse(),
      onTapUp: (_) => _ctrl.forward(),
      onTapCancel: () => _ctrl.forward(),
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: ScaleTransition(
        scale: _ctrl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                boxShadow: isDark
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        )
                      ]
                    : null,
              ),
              alignment: Alignment.center,
              child: s.buildIcon(26),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 28,
              child: Center(
                child: Text(
                  s.displayLabel.tr,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF1A3C5E),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    height: 1.15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Full 10 Services Modal Sheet
// ─────────────────────────────────────────────────────────────────────────────
class _AllServicesSheet extends StatelessWidget {
  final List<CareService> services;
  final ValueChanged<CareService>? onSelect;

  const _AllServicesSheet({
    required this.services,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeService.instance.isDarkMode;
    final sheetBg = isDark ? const Color(0xFF0B132B) : Colors.white;
    final itemBg = isDark ? const Color(0xFF1C2541) : const Color(0xFFF4F7FB);
    final titleColor = isDark ? Colors.white : const Color(0xFF0B132B);
    final descColor = isDark ? const Color(0xFF9DB4CC) : const Color(0xFF5C6F84);

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 48,
            height: 5,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF3A506B) : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.grid_view_rounded, color: isDark ? const Color(0xFF5BC0DE) : const Color(0xFF1C2541), size: 24),
                const SizedBox(width: 10),
                Text(
                  'All Services (11)'.tr,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.25,
              ),
              itemCount: services.length,
              itemBuilder: (ctx, i) {
                final s = services[i];
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    if (onSelect != null) {
                      onSelect!(s);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ServiceCategoryDetailPage(service: s),
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: itemBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: s.fg.withValues(alpha: isDark ? 0.35 : 0.15), width: 1.2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1C4438) : s.bg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: s.buildIcon(22),
                            ),
                            Text(
                              s.priceEstimate,
                              style: TextStyle(
                                color: s.fg,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.label.tr,
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.description.tr,
                              style: TextStyle(
                                color: descColor,
                                fontSize: 10,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Custom Icon Painters Matching Reference Design Pixel-by-Pixel
// ─────────────────────────────────────────────────────────────────────────────

/// 1. Plumbing Faucet with Drop
class _FaucetIconPainter extends CustomPainter {
  final Color color;
  const _FaucetIconPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    // Top valve handle bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.58, h * 0.16), width: w * 0.32, height: h * 0.10),
        Radius.circular(h * 0.05),
      ),
      paint,
    );
    // Valve stem
    canvas.drawLine(
      Offset(w * 0.58, h * 0.16),
      Offset(w * 0.58, h * 0.35),
      stroke..strokeWidth = w * 0.11,
    );

    // Main horizontal & down curving faucet pipe
    final pipePath = Path();
    pipePath.moveTo(w * 0.88, h * 0.37);
    pipePath.lineTo(w * 0.56, h * 0.37);
    pipePath.quadraticBezierTo(w * 0.38, h * 0.37, w * 0.38, h * 0.52);
    pipePath.lineTo(w * 0.38, h * 0.58);
    canvas.drawPath(pipePath, stroke..strokeWidth = w * 0.15);

    // Spout lip ring
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.38, h * 0.58), width: w * 0.22, height: h * 0.08),
        Radius.circular(h * 0.04),
      ),
      paint,
    );

    // Teardrop falling right beneath spout
    final dropPath = Path();
    final dx = w * 0.38;
    final dy = h * 0.77;
    final r = w * 0.085;
    dropPath.moveTo(dx, dy - r * 1.55);
    dropPath.quadraticBezierTo(dx + r * 1.25, dy + r * 0.35, dx, dy + r * 1.2);
    dropPath.quadraticBezierTo(dx - r * 1.25, dy + r * 0.35, dx, dy - r * 1.55);
    dropPath.close();
    canvas.drawPath(dropPath, paint);
  }

  @override
  bool shouldRepaint(covariant _FaucetIconPainter oldDelegate) => oldDelegate.color != color;
}

/// 2. Carpentry Claw Hammer Angled
class _HammerPainter extends CustomPainter {
  final Color color;
  const _HammerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.rotate(-0.76); // ~43.5 degrees

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Handle extending down
    final handleRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(-w * 0.065, -h * 0.06, w * 0.13, h * 0.52),
      Radius.circular(w * 0.065),
    );
    canvas.drawRRect(handleRect, paint);

    // Striking face (left)
    final faceRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(-w * 0.33, -h * 0.27, w * 0.22, h * 0.20),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(faceRect, paint);

    // Center hammer block
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-w * 0.14, -h * 0.25, w * 0.28, h * 0.16),
        Radius.circular(w * 0.03),
      ),
      paint,
    );

    // Curved claw (right)
    final clawPath = Path();
    clawPath.moveTo(w * 0.10, -h * 0.25);
    clawPath.quadraticBezierTo(w * 0.34, -h * 0.25, w * 0.33, -h * 0.07);
    clawPath.quadraticBezierTo(w * 0.22, -h * 0.14, w * 0.10, -h * 0.11);
    clawPath.close();
    canvas.drawPath(clawPath, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HammerPainter oldDelegate) => oldDelegate.color != color;
}

/// 3. AC Unit with 3 Wavy Air Streams
class _AcUnitPainter extends CustomPainter {
  final Color color;
  const _AcUnitPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Outer AC body
    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.11, h * 0.18, w * 0.78, h * 0.32),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(boxRect, paint);

    // Vent louvre line
    final ventPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = w * 0.04
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.20, h * 0.42), Offset(w * 0.80, h * 0.42), ventPaint);

    // 3 Wavy air cooling streams below
    final waveStroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.07
      ..strokeCap = StrokeCap.round;

    final streamPositions = [w * 0.28, w * 0.50, w * 0.72];
    for (final x in streamPositions) {
      final p = Path();
      p.moveTo(x, h * 0.58);
      p.quadraticBezierTo(x - w * 0.045, h * 0.69, x, h * 0.78);
      p.quadraticBezierTo(x + w * 0.045, h * 0.87, x, h * 0.95);
      canvas.drawPath(p, waveStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _AcUnitPainter oldDelegate) => oldDelegate.color != color;
}

/// 4. Masonry & Tiling Brick Wall Grid
class _BrickWallPainter extends CustomPainter {
  final Color color;
  const _BrickWallPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final gap = w * 0.045;
    final brickH = h * 0.18;
    final radius = Radius.circular(w * 0.035);

    // Row 1 (y = h * 0.18): 3 bricks
    final r1Y = h * 0.18;
    final r1W = (w * 0.86 - gap * 2) / 3;
    var startX = w * 0.07;
    for (int i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(startX, r1Y, r1W, brickH), radius),
        paint,
      );
      startX += r1W + gap;
    }

    // Row 2 (y = h * 0.41): half brick, 2 full bricks, half brick
    final r2Y = h * 0.41;
    final halfW = (r1W - gap) / 2;
    // half brick left
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.07, r2Y, halfW, brickH), radius),
      paint,
    );
    startX = w * 0.07 + halfW + gap;
    // 2 full bricks
    for (int i = 0; i < 2; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(startX, r2Y, r1W, brickH), radius),
        paint,
      );
      startX += r1W + gap;
    }
    // half brick right
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(startX, r2Y, halfW, brickH), radius),
      paint,
    );

    // Row 3 (y = h * 0.64): 3 bricks
    final r3Y = h * 0.64;
    startX = w * 0.07;
    for (int i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(startX, r3Y, r1W, brickH), radius),
        paint,
      );
      startX += r1W + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _BrickWallPainter oldDelegate) => oldDelegate.color != color;
}

class _PlantSproutPainter extends CustomPainter {
  final Color color;
  _PlantSproutPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round;

    // Curved soil mound at bottom
    final soilPath = Path()
      ..moveTo(w * 0.22, h * 0.84)
      ..quadraticBezierTo(w * 0.50, h * 0.72, w * 0.78, h * 0.84);
    canvas.drawPath(soilPath, strokePaint);

    // Stem
    canvas.drawLine(
      Offset(w * 0.50, h * 0.78),
      Offset(w * 0.50, h * 0.36),
      strokePaint,
    );

    // Left leaf
    final leftLeaf = Path()
      ..moveTo(w * 0.50, h * 0.54)
      ..cubicTo(w * 0.20, h * 0.52, w * 0.14, h * 0.24, w * 0.24, h * 0.18)
      ..cubicTo(w * 0.42, h * 0.20, w * 0.50, h * 0.38, w * 0.50, h * 0.54)
      ..close();
    canvas.drawPath(leftLeaf, fillPaint);

    // Right leaf
    final rightLeaf = Path()
      ..moveTo(w * 0.50, h * 0.46)
      ..cubicTo(w * 0.52, h * 0.24, w * 0.66, h * 0.14, w * 0.82, h * 0.20)
      ..cubicTo(w * 0.86, h * 0.38, w * 0.68, h * 0.50, w * 0.50, h * 0.46)
      ..close();
    canvas.drawPath(rightLeaf, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _PlantSproutPainter oldDelegate) =>
      oldDelegate.color != color;
}
