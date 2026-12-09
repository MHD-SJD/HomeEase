import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/sos_service.dart';
import '../services/theme_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  SosLiveEmergencyPage — Full-screen Active Emergency Protocol Console
// ─────────────────────────────────────────────────────────────────────────────
class SosLiveEmergencyPage extends StatefulWidget {
  final SosIncident incident;

  const SosLiveEmergencyPage({
    super.key,
    required this.incident,
  });

  @override
  State<SosLiveEmergencyPage> createState() => _SosLiveEmergencyPageState();
}

class _SosLiveEmergencyPageState extends State<SosLiveEmergencyPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.1).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    // Initial emergency haptic feedback
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _callNumber(String number, String label) {
    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      builder: (ctx) {
        final t = ThemeService.instance;
        return AlertDialog(
          backgroundColor: t.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.phone_in_talk_rounded, color: Colors.redAccent, size: 28),
              const SizedBox(width: 10),
              Text('Call $label', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: t.text)),
            ],
          ),
          content: Text(
            'Connecting to $label ($number). Emergency location coordinates have been pre-broadcasted.',
            style: TextStyle(fontSize: 14, color: t.subtext, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: t.subtext)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Dialing $label ($number)...'),
                    backgroundColor: Colors.redAccent,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Dial Now'),
            ),
          ],
        );
      },
    );
  }

  void _confirmDeactivate() {
    showDialog(
      context: context,
      builder: (ctx) {
        final t = ThemeService.instance;
        return AlertDialog(
          backgroundColor: t.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.shield_outlined, color: Color(0xFF3A506B), size: 28),
              const SizedBox(width: 10),
              Text(
                'I Am Safe',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: t.text),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to resolve and cancel this SOS emergency alert? Your contacts and the HomeEase admin will be notified that you are safe.',
            style: TextStyle(fontSize: 14, color: t.subtext, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Keep Active', style: TextStyle(color: t.subtext)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                SosService.instance.deactivateSos();
                Navigator.pop(context); // Exit emergency console
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('✓ SOS Alert Deactivated. Safe status broadcasted.'),
                    backgroundColor: const Color(0xFF1C2541),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1C2541),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Confirm I Am Safe'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final inc = widget.incident;

    return Scaffold(
      backgroundColor: const Color(0xFF160608),
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.radio_button_checked_rounded, color: Colors.redAccent, size: 14),
                        const SizedBox(width: 6),
                        Text(
                          inc.id,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _confirmDeactivate,
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 10),

                    // Siren Pulsing Beacon Icon
                    ScaleTransition(
                      scale: _pulseAnimation,
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFE53935),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF2B66).withValues(alpha: 0.6),
                              blurRadius: 40,
                              spreadRadius: 10,
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.shield_outlined,
                            color: Colors.white,
                            size: 56,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    const Text(
                      'SOS EMERGENCY ACTIVE',
                      style: TextStyle(
                        color: Color(0xFFFF4D6D),
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Live alerts sent to HomeEase Admin & Emergency Contacts',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),

                    const SizedBox(height: 24),

                    // Speed Dial Hotlines (119 Police & 1990 Ambulance)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _callNumber('119', 'Sri Lanka Police (119)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFD32F2F),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 4,
                            ),
                            icon: const Icon(Icons.local_police_rounded, size: 20),
                            label: const Text(
                              'Call 119 Police',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _callNumber('1990', 'Suwa Seriya (1990)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFC2185B),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 4,
                            ),
                            icon: const Icon(Icons.emergency_rounded, size: 20),
                            label: const Text(
                              'Call 1990 EMS',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Location Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.location_on_rounded, color: Color(0xFFFF758F), size: 18),
                              SizedBox(width: 8),
                              Text(
                                'BROADCAST LOCATION & GPS',
                                style: TextStyle(
                                  color: Color(0xFFFF758F),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            inc.locationAddress,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black38,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'GPS: ${inc.gpsCoordinates}',
                              style: const TextStyle(
                                color: Color(0xFF80ED99),
                                fontSize: 11,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Associated Booking Details Card (Proposal Chapter 6.3)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.handyman_rounded, color: Color(0xFFFF758F), size: 18),
                              SizedBox(width: 8),
                              Text(
                                'ACTIVE SERVICE PROVIDER ON-SITE',
                                style: TextStyle(
                                  color: Color(0xFFFF758F),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      inc.providerName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${inc.providerCategory} • Booking #${inc.bookingId}',
                                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                                    ),
                                    if (inc.serviceTitle.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        inc.serviceTitle,
                                        style: const TextStyle(color: Colors.white54, fontSize: 11),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE53935).withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFFF758F).withValues(alpha: 0.4)),
                                ),
                                child: const Text(
                                  'Flagged on Visit',
                                  style: TextStyle(
                                    color: Color(0xFFFF758F),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Divider(height: 1, color: Colors.white12),
                          const SizedBox(height: 8),
                          Text(
                            'Provider ${inc.providerName} and your address have been officially dispatched to the authorities.',
                            style: const TextStyle(color: Color(0xFFFF85A1), fontSize: 11),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Emergency Contacts Broadcast Status
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.notifications_active_rounded, color: Color(0xFF80ED99), size: 18),
                              SizedBox(width: 8),
                              Text(
                                'EMERGENCY CONTACTS NOTIFIED (SMS)',
                                style: TextStyle(
                                  color: Color(0xFF80ED99),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...inc.emergencyContactsNotified.map(
                            (contact) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle_rounded, color: Color(0xFF80ED99), size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      contact,
                                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                                    ),
                                  ),
                                  const Text(
                                    'Delivered',
                                    style: TextStyle(color: Color(0xFF80ED99), fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),

            // Bottom Deactivate Button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton(
                  onPressed: _confirmDeactivate,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text(
                    'I Am Safe — Deactivate SOS',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
