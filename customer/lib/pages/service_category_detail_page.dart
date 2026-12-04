import 'package:flutter/material.dart';
import '../components/services_section.dart';
import '../services/language_service.dart';
import '../services/theme_service.dart';
import 'quick_booking_page.dart';
import 'add_post_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  ServiceCategoryDetailPage — Displays sub-services list for selected category
// ─────────────────────────────────────────────────────────────────────────────

class SubServiceItem {
  final String title;
  final String description;
  final IconData icon;

  const SubServiceItem({
    required this.title,
    required this.description,
    required this.icon,
  });
}

class CategoryDetailData {
  final String heroTitle;
  final String heroSubtitle;
  final String mappedCategory;
  final List<Color> gradientColors;
  final Color borderColor;
  final List<SubServiceItem> subServices;

  const CategoryDetailData({
    required this.heroTitle,
    required this.heroSubtitle,
    required this.mappedCategory,
    required this.gradientColors,
    required this.borderColor,
    required this.subServices,
  });
}

final Map<String, CategoryDetailData> kCategoryDetailsMap = {
  // 1. Plumbing
  'plumbing': const CategoryDetailData(
    heroTitle: 'Plumbing Services',
    heroSubtitle: 'Professional plumbing solutions for your home.',
    mappedCategory: 'Plumber',
    gradientColors: [Color(0xFFE5F7F5), Color(0xFFCEF1EC)],
    borderColor: Color(0xFFB5E8E0),
    subServices: [
      SubServiceItem(
        title: 'Pipe Repair',
        description: 'Fix leaking or damaged pipes',
        icon: Icons.plumbing_rounded,
      ),
      SubServiceItem(
        title: 'Water Leak Repair',
        description: 'Detect and fix water leakages',
        icon: Icons.water_drop_rounded,
      ),
      SubServiceItem(
        title: 'Tap Installation',
        description: 'Install new taps or replace existing ones',
        icon: Icons.water_rounded,
      ),
      SubServiceItem(
        title: 'Drain Cleaning',
        description: 'Clear blocked or slow drains',
        icon: Icons.filter_alt_rounded,
      ),
      SubServiceItem(
        title: 'Bathroom Fitting Installation',
        description: 'Install sinks, toilets, showers and other fittings',
        icon: Icons.bathtub_rounded,
      ),
    ],
  ),

  // 2. Electrical
  'electrical': const CategoryDetailData(
    heroTitle: 'Electrical Services',
    heroSubtitle: 'Certified electrical & wiring solutions for your home.',
    mappedCategory: 'Electrician',
    gradientColors: [Color(0xFFFFF9E5), Color(0xFFFEF1C5)],
    borderColor: Color(0xFFFDE68A),
    subServices: [
      SubServiceItem(
        title: 'House Wiring',
        description: 'Complete home wiring, conduit & safety checks',
        icon: Icons.cable_rounded,
      ),
      SubServiceItem(
        title: 'Light Installation',
        description: 'Ceiling lights, chandeliers, spotlights & LED strips',
        icon: Icons.lightbulb_rounded,
      ),
      SubServiceItem(
        title: 'Fan Installation',
        description: 'Ceiling fan, exhaust fan & ventilation setup',
        icon: Icons.air_rounded,
      ),
      SubServiceItem(
        title: 'Switch & Socket Repair',
        description: 'Fix broken sockets, switches & trip boards',
        icon: Icons.power_rounded,
      ),
      SubServiceItem(
        title: 'Electrical Fault Repair',
        description: 'Diagnose short circuits, power trips & safety hazards',
        icon: Icons.bolt_rounded,
      ),
    ],
  ),

  // 3. Carpentry
  'carpentry': const CategoryDetailData(
    heroTitle: 'Carpentry Services',
    heroSubtitle: 'Custom woodwork, furniture repairs & restoration.',
    mappedCategory: 'Carpenter',
    gradientColors: [Color(0xFFFDEFF2), Color(0xFFFCDDE5)],
    borderColor: Color(0xFFFBC8D5),
    subServices: [
      SubServiceItem(
        title: 'Furniture Repair',
        description: 'Fix broken chairs, tables, beds & wardrobes',
        icon: Icons.chair_rounded,
      ),
      SubServiceItem(
        title: 'Door & Window Repair',
        description: 'Fix jammed doors, locks, hinges & frames',
        icon: Icons.door_front_door_rounded,
      ),
      SubServiceItem(
        title: 'Cabinet Installation',
        description: 'Kitchen pantry cupboards & wall cabinets',
        icon: Icons.kitchen_rounded,
      ),
      SubServiceItem(
        title: 'Furniture Assembly',
        description: 'Flat-pack furniture, IKEA & modular sets',
        icon: Icons.construction_rounded,
      ),
      SubServiceItem(
        title: 'Woodwork',
        description: 'Custom timber shelves, polish & woodwork',
        icon: Icons.carpenter_rounded,
      ),
    ],
  ),

  // 4. Painting
  'painting': const CategoryDetailData(
    heroTitle: 'Painting Services',
    heroSubtitle: 'High quality interior & exterior painting solutions.',
    mappedCategory: 'Painter',
    gradientColors: [Color(0xFFFFF4E8), Color(0xFFFFE8D3)],
    borderColor: Color(0xFFFED7AA),
    subServices: [
      SubServiceItem(
        title: 'Interior Painting',
        description: 'Living rooms, bedrooms & indoor walls',
        icon: Icons.format_paint_rounded,
      ),
      SubServiceItem(
        title: 'Exterior Painting',
        description: 'Weatherproof exterior wall painting',
        icon: Icons.home_rounded,
      ),
      SubServiceItem(
        title: 'Wall Painting',
        description: 'Single accent walls, repaint & color refresh',
        icon: Icons.brush_rounded,
      ),
      SubServiceItem(
        title: 'Waterproof Painting',
        description: 'Moisture seal, damp proofing & crack protection',
        icon: Icons.shield_rounded,
      ),
      SubServiceItem(
        title: 'Wall Preparation',
        description: 'Putty application, sanding & primer base coat',
        icon: Icons.layers_rounded,
      ),
    ],
  ),

  // 5. Cleaning
  'cleaning': const CategoryDetailData(
    heroTitle: 'Cleaning Services',
    heroSubtitle: 'Professional deep cleaning & sanitization for your home.',
    mappedCategory: 'House Cleaner',
    gradientColors: [Color(0xFFF4F0FF), Color(0xFFEAE2FF)],
    borderColor: Color(0xFFDDD6FE),
    subServices: [
      SubServiceItem(
        title: 'House Cleaning',
        description: 'Standard dusting, floor mopping & sweeping',
        icon: Icons.cleaning_services_rounded,
      ),
      SubServiceItem(
        title: 'Deep Cleaning',
        description: 'Full property sanitization & heavy stain removal',
        icon: Icons.sanitizer_rounded,
      ),
      SubServiceItem(
        title: 'Bathroom Cleaning',
        description: 'Tile scrubbing, toilet sanitizing & limescale removal',
        icon: Icons.bathtub_rounded,
      ),
      SubServiceItem(
        title: 'Kitchen Cleaning',
        description: 'Degrease stove, exhaust hood, counters & sink',
        icon: Icons.kitchen_rounded,
      ),
      SubServiceItem(
        title: 'Sofa & Carpet Cleaning',
        description: 'Steam upholstery shampoo & deep vacuuming',
        icon: Icons.layers_rounded,
      ),
    ],
  ),

  // 6. Gardening
  'gardening': const CategoryDetailData(
    heroTitle: 'Gardening Services',
    heroSubtitle: 'Comprehensive lawn care, trimming & landscape styling.',
    mappedCategory: 'Gardener',
    gradientColors: [Color(0xFFEDF8EE), Color(0xFFDCF4DE)],
    borderColor: Color(0xFFBBF7D0),
    subServices: [
      SubServiceItem(
        title: 'Lawn Mowing',
        description: 'Grass cutting, lawn edging & yard trimming',
        icon: Icons.yard_rounded,
      ),
      SubServiceItem(
        title: 'Tree Trimming',
        description: 'Branch cutting, shrub pruning & shaping',
        icon: Icons.park_rounded,
      ),
      SubServiceItem(
        title: 'Garden Cleaning',
        description: 'Dry leaf clearing, weed removal & debris disposal',
        icon: Icons.eco_rounded,
      ),
      SubServiceItem(
        title: 'Plant Maintenance',
        description: 'Fertilizer application, watering & pest protection',
        icon: Icons.spa_rounded,
      ),
      SubServiceItem(
        title: 'Landscaping',
        description: 'Garden design, turf laying & flower beds',
        icon: Icons.landscape_rounded,
      ),
    ],
  ),

  // 7. AC Services
  'ac_services': const CategoryDetailData(
    heroTitle: 'AC Services',
    heroSubtitle: 'Split & inverter AC installation, repair & chemical wash.',
    mappedCategory: 'Other',
    gradientColors: [Color(0xFFE8F6FE), Color(0xFFD2EFFE)],
    borderColor: Color(0xFFBAE6FD),
    subServices: [
      SubServiceItem(
        title: 'AC Installation',
        description: 'New split & inverter AC unit setup',
        icon: Icons.build_rounded,
      ),
      SubServiceItem(
        title: 'AC Repair',
        description: 'Fix cooling issues, water leaks & compressor faults',
        icon: Icons.ac_unit_rounded,
      ),
      SubServiceItem(
        title: 'AC Cleaning',
        description: 'Filter wash, indoor blower & chemical deep clean',
        icon: Icons.cleaning_services_rounded,
      ),
      SubServiceItem(
        title: 'AC Gas Refilling',
        description: 'Refrigerant R32 / R410 top-up & pressure test',
        icon: Icons.speed_rounded,
      ),
      SubServiceItem(
        title: 'Regular AC Maintenance',
        description: 'Routine inspection, coil cleaning & performance test',
        icon: Icons.verified_user_rounded,
      ),
    ],
  ),

  // 8. Appliance Repair
  'appliance_repair': const CategoryDetailData(
    heroTitle: 'Appliance Repair',
    heroSubtitle: 'Fast diagnosis & repair for all home appliances.',
    mappedCategory: 'Other',
    gradientColors: [Color(0xFFEFF2FD), Color(0xFFDEE5FC)],
    borderColor: Color(0xFFC7D2FE),
    subServices: [
      SubServiceItem(
        title: 'Refrigerator Repair',
        description: 'Fix cooling issues, gas leaks & compressor checks',
        icon: Icons.kitchen_rounded,
      ),
      SubServiceItem(
        title: 'Washing Machine Repair',
        description: 'Drainage faults, drum balance & motor repairs',
        icon: Icons.local_laundry_service_rounded,
      ),
      SubServiceItem(
        title: 'Oven Repair',
        description: 'Heating element, thermostat & microwave fixes',
        icon: Icons.microwave_rounded,
      ),
      SubServiceItem(
        title: 'Water Pump Repair',
        description: 'Motor issues, pressure pump & automatic switch repair',
        icon: Icons.water_rounded,
      ),
      SubServiceItem(
        title: 'Other Appliance Repairs',
        description: 'Blenders, irons, water heaters & mixers',
        icon: Icons.settings_suggest_rounded,
      ),
    ],
  ),

  // 9. Masonry & Tiling
  'masonry_tiling': const CategoryDetailData(
    heroTitle: 'Masonry & Tiling',
    heroSubtitle: 'Expert floor tiling, wall repairs & concrete plastering.',
    mappedCategory: 'General Handyman',
    gradientColors: [Color(0xFFFFECEB), Color(0xFFFCD7D4)],
    borderColor: Color(0xFFFECACA),
    subServices: [
      SubServiceItem(
        title: 'Wall Repair',
        description: 'Fix cracked walls, cement patches & structural repair',
        icon: Icons.foundation_rounded,
      ),
      SubServiceItem(
        title: 'Floor Tiling',
        description: 'Living area, bedroom & outdoor tile laying',
        icon: Icons.grid_view_rounded,
      ),
      SubServiceItem(
        title: 'Bathroom Tiling',
        description: 'Wall & floor ceramic/porcelain tile installation',
        icon: Icons.crop_square_rounded,
      ),
      SubServiceItem(
        title: 'Plastering',
        description: 'Smooth cement plastering & surface finishing',
        icon: Icons.square_foot_rounded,
      ),
      SubServiceItem(
        title: 'Concrete Repair',
        description: 'Driveways, steps, pillars & foundation repairs',
        icon: Icons.domain_rounded,
      ),
    ],
  ),

  // 10. Caregiving
  'caregiving': const CategoryDetailData(
    heroTitle: 'Caregiving Services',
    heroSubtitle: 'Compassionate home nursing, elderly & patient assistance.',
    mappedCategory: 'Elderly Care',
    gradientColors: [Color(0xFFFDEEF5), Color(0xFFFCD9EB)],
    borderColor: Color(0xFFFBCFE8),
    subServices: [
      SubServiceItem(
        title: 'Elderly Care',
        description: 'Assisted daily living & companionship for seniors',
        icon: Icons.elderly_rounded,
      ),
      SubServiceItem(
        title: 'Patient Assistance',
        description: 'Post-surgery, mobility & health monitoring',
        icon: Icons.medical_services_rounded,
      ),
      SubServiceItem(
        title: 'Daily Living Assistance',
        description: 'Bathing, feeding, dressing & medication reminders',
        icon: Icons.healing_rounded,
      ),
      SubServiceItem(
        title: 'Companionship',
        description: 'Friendly home companion & walking assistance',
        icon: Icons.favorite_rounded,
      ),
      SubServiceItem(
        title: 'Respite Care',
        description: 'Short-term temporary care for family caregivers',
        icon: Icons.volunteer_activism_rounded,
      ),
    ],
  ),

  // 11. Repairs & Maintenance
  'repairs': const CategoryDetailData(
    heroTitle: 'Repairs & Maintenance',
    heroSubtitle: 'Expert home carpentry, woodwork, door/window & structural repairs.',
    mappedCategory: 'Carpenter',
    gradientColors: [Color(0xFFE8F5E9), Color(0xFFD4EDDA)],
    borderColor: Color(0xFFC3E6CB),
    subServices: [
      SubServiceItem(
        title: 'Furniture Repair',
        description: 'Fix broken chairs, tables, beds & wardrobes',
        icon: Icons.chair_rounded,
      ),
      SubServiceItem(
        title: 'Door & Window Repair',
        description: 'Fix jammed doors, locks, hinges & frames',
        icon: Icons.door_front_door_rounded,
      ),
      SubServiceItem(
        title: 'Cabinet Installation',
        description: 'Kitchen pantry cupboards & wall cabinets',
        icon: Icons.kitchen_rounded,
      ),
      SubServiceItem(
        title: 'Furniture Assembly',
        description: 'Flat-pack furniture, IKEA & modular sets',
        icon: Icons.construction_rounded,
      ),
      SubServiceItem(
        title: 'Woodwork & Handyman',
        description: 'Custom timber shelves, polish & general fixes',
        icon: Icons.handyman_rounded,
      ),
    ],
  ),

  // 12. AC & Appliance
  'ac_appliance': const CategoryDetailData(
    heroTitle: 'AC & Appliance Services',
    heroSubtitle: 'Air conditioner servicing, refrigerator & washing machine repairs.',
    mappedCategory: 'Other',
    gradientColors: [Color(0xFFE8F5E9), Color(0xFFD4EDDA)],
    borderColor: Color(0xFFC3E6CB),
    subServices: [
      SubServiceItem(
        title: 'AC Installation & Repair',
        description: 'New split & inverter AC unit setup and fixes',
        icon: Icons.ac_unit_rounded,
      ),
      SubServiceItem(
        title: 'AC Cleaning & Gas Refill',
        description: 'Chemical wash, filter clean & refrigerant top-up',
        icon: Icons.cleaning_services_rounded,
      ),
      SubServiceItem(
        title: 'Refrigerator Repair',
        description: 'Fix cooling issues, gas leaks & compressor checks',
        icon: Icons.kitchen_rounded,
      ),
      SubServiceItem(
        title: 'Washing Machine Repair',
        description: 'Drainage faults, drum balance & motor repairs',
        icon: Icons.local_laundry_service_rounded,
      ),
      SubServiceItem(
        title: 'Oven & Small Appliances',
        description: 'Microwaves, water pumps & cooker servicing',
        icon: Icons.settings_suggest_rounded,
      ),
    ],
  ),
};

class ServiceCategoryDetailPage extends StatelessWidget {
  final CareService service;

  const ServiceCategoryDetailPage({
    super.key,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) {
        const kDarkGreen = Color(0xFF1E5E3A);
        final isDark = ThemeService.instance.isDarkMode;
        final kBg = ThemeService.instance.bg;
        final kCard = ThemeService.instance.card;
        final kText = ThemeService.instance.text;
        final kBorder = ThemeService.instance.border;
        final accentGreen = isDark ? const Color(0xFF52B788) : kDarkGreen;

        final details = kCategoryDetailsMap[service.id] ??
            CategoryDetailData(
              heroTitle: '${service.label} Services',
              heroSubtitle: service.description,
              mappedCategory: 'All',
              gradientColors: [service.bg, service.bg.withValues(alpha: 0.7)],
              borderColor: service.fg.withValues(alpha: 0.2),
              subServices: [
                SubServiceItem(
                  title: service.label,
                  description: service.description,
                  icon: service.icon,
                ),
              ],
            );

        final List<SubServiceItem> subServicesList = [
          ...details.subServices,
          if (!details.subServices.any((s) => s.title.toLowerCase() == 'other'))
            SubServiceItem(
              title: 'Other',
              description: 'Other ${service.label.toLowerCase()} needs or custom service requests',
              icon: Icons.more_horiz_rounded,
            ),
        ];

        return Scaffold(
          backgroundColor: kBg,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(68),
            child: Container(
              decoration: const BoxDecoration(
                color: kDarkGreen,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(26),
                  bottomRight: Radius.circular(26),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          details.heroTitle.tr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 38), // Balance for back button
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Hero Banner Card ───────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: isDark
                        ? LinearGradient(
                            colors: [
                              kCard,
                              Color.lerp(kCard, service.fg, 0.18) ?? kCard,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : LinearGradient(
                            colors: details.gradientColors,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark ? kBorder : details.borderColor,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? Colors.black.withValues(alpha: 0.25)
                            : details.gradientColors.last.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              details.heroTitle.tr,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: kText,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              details.heroSubtitle.tr,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? ThemeService.instance.subtext
                                    : service.fg.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Stylized 3D-styled graphic container
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: isDark
                              ? kBg.withValues(alpha: 0.75)
                              : Colors.white.withValues(alpha: 0.75),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: service.fg.withValues(alpha: 0.2),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: service.buildIcon(40),
                      ),
                    ],
                  ),
                ),

                // ── Section Title ──────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 24, 4, 14),
                  child: Text(
                    'Available Services'.tr,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: kText,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),

                // ── Sub-Services List ──────────────────────────
                for (final sub in subServicesList)
                  _buildSubServiceCard(context, sub, service, details.mappedCategory),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: BoxDecoration(
              color: kCard,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Solid Primary Green Button: "Request This Service"
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuickBookingPage(initialCategory: details.mappedCategory),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kDarkGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add_circle_rounded, color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'Request This Service'.tr,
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
                const SizedBox(height: 10),
                // Outlined Button: "Post a Service Request"
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddPostPage(
                            initialCategory: details.mappedCategory,
                            initialTitle: details.heroTitle,
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accentGreen,
                      side: BorderSide(color: accentGreen, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.edit_note_rounded, color: accentGreen, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          'Post a Service Request'.tr,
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
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSubServiceCard(
    BuildContext context,
    SubServiceItem sub,
    CareService service,
    String mappedCategory,
  ) {
    final isDark = ThemeService.instance.isDarkMode;
    final kCard = ThemeService.instance.card;
    final kText = ThemeService.instance.text;
    final kSubtext = ThemeService.instance.subtext;
    final kBorder = ThemeService.instance.border;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? kBorder : const Color(0xFFEEF2F6), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _showSubServiceActionSheet(context, sub, service, mappedCategory),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Icon tile
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: isDark ? service.fg.withValues(alpha: 0.18) : service.bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(sub.icon, color: service.fg, size: 24),
                ),
                const SizedBox(width: 14),
                // Title and description
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sub.title.tr,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: kText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sub.description.tr,
                        style: TextStyle(
                          fontSize: 12,
                          color: kSubtext,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: kSubtext,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSubServiceActionSheet(
    BuildContext context,
    SubServiceItem sub,
    CareService service,
    String mappedCategory,
  ) {
    const kDarkGreen = Color(0xFF1E5E3A);
    final isDark = ThemeService.instance.isDarkMode;
    final kCard = ThemeService.instance.card;
    final kBg = ThemeService.instance.bg;
    final kText = ThemeService.instance.text;
    final kSubtext = ThemeService.instance.subtext;
    final kBorder = ThemeService.instance.border;
    final accentGreen = isDark ? const Color(0xFF52B788) : kDarkGreen;
    final isOther = sub.title.toLowerCase() == 'other';
    final customServiceCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 32),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: kBorder,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? service.fg.withValues(alpha: 0.18) : service.bg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(sub.icon, color: service.fg, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sub.title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: kText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sub.description,
                          style: TextStyle(fontSize: 12, color: kSubtext),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isOther) ...[
                const SizedBox(height: 18),
                Text(
                  'What service do you need?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: kText,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: customServiceCtrl,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  style: TextStyle(
                    fontSize: 14,
                    color: kText,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter the ${service.label.toLowerCase()} service you need...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: kSubtext,
                    ),
                    prefixIcon: Icon(
                      Icons.edit_note_rounded,
                      color: accentGreen,
                      size: 22,
                    ),
                    filled: true,
                    fillColor: kBg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: kBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: kBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: accentGreen, width: 1.5),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final customText = customServiceCtrl.text.trim();
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => QuickBookingPage(
                          initialCategory: mappedCategory,
                          initialCustomService: customText.isNotEmpty ? customText : null,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 20),
                  label: Text(
                    isOther
                        ? 'Book Live ${service.label} Provider'
                        : 'Book Live ${sub.title} Provider',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kDarkGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final customText = customServiceCtrl.text.trim();
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AddPostPage(
                          initialCategory: mappedCategory,
                          initialTitle: isOther
                              ? (customText.isNotEmpty ? customText : 'Other ${service.label} Request')
                              : '${sub.title} Requirement',
                        ),
                      ),
                    );
                  },
                  icon: Icon(Icons.edit_note_rounded, color: accentGreen, size: 22),
                  label: const Text('Post Service Request for This'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accentGreen,
                    side: BorderSide(color: accentGreen, width: 1.4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

