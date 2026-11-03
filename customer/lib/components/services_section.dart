import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Services Section Component — 10 Cleaning & Care Services
// ─────────────────────────────────────────────────────────────────────────────

class CareService {
  final IconData icon;
  final String label;
  final String description;
  final String priceEstimate;
  final Color bg;
  final Color fg;

  const CareService({
    required this.icon,
    required this.label,
    required this.description,
    required this.priceEstimate,
    required this.bg,
    required this.fg,
  });
}

const List<CareService> kDefaultServices = [
  CareService(
    icon: Icons.cleaning_services_rounded,
    label: 'Home Cleaning',
    description: 'Standard dusting, sweeping & floor mopping',
    priceEstimate: 'Rs. 3,500',
    bg: Color(0xFFE8F8F8),
    fg: Color(0xFF2BAAAA),
  ),
  CareService(
    icon: Icons.sanitizer_rounded,
    label: 'Deep Cleaning',
    description: 'Comprehensive sanitization & heavy stain removal',
    priceEstimate: 'Rs. 7,500',
    bg: Color(0xFFEEECFF),
    fg: Color(0xFF6C63FF),
  ),
  CareService(
    icon: Icons.kitchen_rounded,
    label: 'Kitchen Cleaning',
    description: 'Degreasing stove, sink, counters & appliances',
    priceEstimate: 'Rs. 4,200',
    bg: Color(0xFFFFECEF),
    fg: Color(0xFFE85D7A),
  ),
  CareService(
    icon: Icons.bathtub_rounded,
    label: 'Bathroom Cleaning',
    description: 'Scrubbing tile, mirror, shower & disinfection',
    priceEstimate: 'Rs. 3,200',
    bg: Color(0xFFFFF4E4),
    fg: Color(0xFFE09000),
  ),
  CareService(
    icon: Icons.chair_rounded,
    label: 'Sofa Cleaning',
    description: 'Fabric & leather upholstery steam cleaning',
    priceEstimate: 'Rs. 4,800',
    bg: Color(0xFFE9F5EC),
    fg: Color(0xFF2E7D45),
  ),
  CareService(
    icon: Icons.layers_rounded,
    label: 'Carpet Cleaning',
    description: 'Shampooing & deep vacuuming for rugs & carpets',
    priceEstimate: 'Rs. 3,800',
    bg: Color(0xFFF3E5F5),
    fg: Color(0xFF8E24AA),
  ),
  CareService(
    icon: Icons.bed_rounded,
    label: 'Mattress Cleaning',
    description: 'Dust mite extraction & fabric sanitization',
    priceEstimate: 'Rs. 4,000',
    bg: Color(0xFFE0F7FA),
    fg: Color(0xFF00838F),
  ),
  CareService(
    icon: Icons.window_rounded,
    label: 'Window Cleaning',
    description: 'Glass polishing & frame wiping for interior & exterior',
    priceEstimate: 'Rs. 2,800',
    bg: Color(0xFFFFF8E1),
    fg: Color(0xFFF57F17),
  ),
  CareService(
    icon: Icons.corporate_fare_rounded,
    label: 'Office Cleaning',
    description: 'Commercial workstation, desk & area cleaning',
    priceEstimate: 'Rs. 8,500',
    bg: Color(0xFFE8EAF6),
    fg: Color(0xFF3F51B5),
  ),
  CareService(
    icon: Icons.local_shipping_rounded,
    label: 'Move-in / Move-out',
    description: 'Complete empty property deep clean before handover',
    priceEstimate: 'Rs. 9,800',
    bg: Color(0xFFEFEBE9),
    fg: Color(0xFF6D4C41),
  ),
];

class ServicesSection extends StatelessWidget {
  final String title;
  final String actionLabel;
  final List<CareService> services;
  final ValueChanged<CareService>? onServiceTap;
  final VoidCallback? onActionTap;

  const ServicesSection({
    super.key,
    this.title = 'Services',
    this.actionLabel = 'See all',
    this.services = kDefaultServices,
    this.onServiceTap,
    this.onActionTap,
  });

  void _showAllServicesModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AllServicesSheet(services: services, onSelect: onServiceTap),
    );
  }

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFF1A3C5E);
    const accentColor = Color(0xFF2D6A4F);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              GestureDetector(
                onTap: onActionTap ?? () => _showAllServicesModal(context),
                child: const Row(
                  children: [
                    Text(
                      'See all (10)',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_ios_rounded, color: accentColor, size: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 104,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: services.length,
            separatorBuilder: (_, s) => const SizedBox(width: 14),
            itemBuilder: (_, i) => _ServiceChip(
              service: services[i],
              onTap: () {
                if (onServiceTap != null) {
                  onServiceTap!(services[i]);
                } else {
                  _showServiceDetailDialog(context, services[i]);
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  static void _showServiceDetailDialog(BuildContext context, CareService service) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: service.bg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(service.icon, color: service.fg, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                service.label,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A3C5E)),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              service.description,
              style: const TextStyle(fontSize: 14, color: Color(0xFF8FA3B1), height: 1.4),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F7FB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Estimated Rate:', style: TextStyle(color: Color(0xFF8FA3B1), fontSize: 13)),
                  Text(
                    service.priceEstimate,
                    style: TextStyle(color: service.fg, fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: Color(0xFF8FA3B1))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Selected ${service.label} service! Request sent.'),
                  backgroundColor: const Color(0xFF2D6A4F),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D6A4F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Book Service'),
          ),
        ],
      ),
    );
  }
}

class _ServiceChip extends StatefulWidget {
  final CareService service;
  final VoidCallback? onTap;

  const _ServiceChip({
    required this.service,
    this.onTap,
  });

  @override
  State<_ServiceChip> createState() => _ServiceChipState();
}

class _ServiceChipState extends State<_ServiceChip>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.93,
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
    const textColor = Color(0xFF1A3C5E);

    return GestureDetector(
      onTapDown: (_) => _ctrl.reverse(),
      onTapUp: (_) => _ctrl.forward(),
      onTapCancel: () => _ctrl.forward(),
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _ctrl,
        child: SizedBox(
          width: 82,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: s.bg,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: s.fg.withValues(alpha: 0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(s.icon, color: s.fg, size: 26),
              ),
              const SizedBox(height: 7),
              Text(
                s.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: textColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ],
          ),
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
    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 48,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.cleaning_services_rounded, color: Color(0xFF2D6A4F), size: 24),
                SizedBox(width: 10),
                Text(
                  'All Cleaning Services (10)',
                  style: TextStyle(
                    color: Color(0xFF1A3C5E),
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
                      ServicesSection._showServiceDetailDialog(context, s);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F7FB),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: s.fg.withValues(alpha: 0.15), width: 1.2),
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
                                color: s.bg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(s.icon, color: s.fg, size: 22),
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
                              s.label,
                              style: const TextStyle(
                                color: Color(0xFF1A3C5E),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.description,
                              style: const TextStyle(
                                color: Color(0xFF8FA3B1),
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
