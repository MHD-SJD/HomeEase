import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Services Section Component — reusable category chips
//
//  Usage:
//    ServicesSection(
//      onServiceTap: (service) => print(service.label),
//    )
// ─────────────────────────────────────────────────────────────────────────────

class CareService {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  const CareService({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });
}

const List<CareService> kDefaultServices = [
  CareService(icon: Icons.medication_rounded, label: 'Medications', bg: Color(0xFFE8F8F8), fg: Color(0xFF2BAAAA)),
  CareService(icon: Icons.event_available_rounded, label: 'Appointments', bg: Color(0xFFEEECFF), fg: Color(0xFF6C63FF)),
  CareService(icon: Icons.monitor_heart_outlined, label: 'Health Log', bg: Color(0xFFFFECEF), fg: Color(0xFFE85D7A)),
  CareService(icon: Icons.groups_rounded, label: 'Care Team', bg: Color(0xFFFFF4E4), fg: Color(0xFFE09000)),
  CareService(icon: Icons.local_hospital_outlined, label: 'Emergency', bg: Color(0xFFFFE9E9), fg: Color(0xFFD93025)),
  CareService(icon: Icons.self_improvement, label: 'Wellness', bg: Color(0xFFE9F5EC), fg: Color(0xFF2E7D45)),
];

class ServicesSection extends StatelessWidget {
  final String title;
  final String actionLabel;
  final List<CareService> services;
  final ValueChanged<CareService>? onServiceTap;
  final VoidCallback? onActionTap;

  const ServicesSection({
    super.key,
    this.title = 'Our Services',
    this.actionLabel = 'See all',
    this.services = kDefaultServices,
    this.onServiceTap,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFF1A3C5E);
    const accentColor = Color(0xFF3ECFCF);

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
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: onActionTap,
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    color: accentColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 96,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: services.length,
            separatorBuilder: (_, s) => const SizedBox(width: 16),
            itemBuilder: (_, i) => _ServiceChip(
              service: services[i],
              onTap: () => onServiceTap?.call(services[i]),
            ),
          ),
        ),
        const SizedBox(height: 28),
      ],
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
          width: 72,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: textColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
