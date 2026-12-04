import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/sos_service.dart';
import '../services/booking_service.dart';
import '../services/user_service.dart';
import '../pages/sos_live_emergency_page.dart';
import '../routes/app_routes.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  SosSafetySheet — Explicitly Connected to the Booked Service Provider
// ─────────────────────────────────────────────────────────────────────────────
class SosSafetySheet extends StatefulWidget {
  final Booking? booking;

  const SosSafetySheet({super.key, this.booking});

  static void show(BuildContext context, {Booking? booking}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SosSafetySheet(booking: booking),
    );
  }

  @override
  State<SosSafetySheet> createState() => _SosSafetySheetState();
}

class _SosSafetySheetState extends State<SosSafetySheet> {
  int _countdown = 3;
  bool _isCountingDown = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown(Booking targetBooking) {
    setState(() {
      _isCountingDown = true;
      _countdown = 3;
    });

    HapticFeedback.heavyImpact();

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdown > 1) {
        setState(() {
          _countdown--;
        });
        HapticFeedback.mediumImpact();
      } else {
        t.cancel();
        _activateSos(targetBooking);
      }
    });
  }

  void _cancelCountdown() {
    _timer?.cancel();
    setState(() {
      _isCountingDown = false;
      _countdown = 3;
    });
  }

  Future<void> _activateSos(Booking targetBooking) async {
    Navigator.pop(context); // close sheet

    final incident = await SosService.instance.triggerSos(booking: targetBooking);

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SosLiveEmergencyPage(incident: incident),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Resolve the active booking specifically connected to this service
    final activeBooking = widget.booking ?? SosService.instance.activeBookedProvider;
    final contacts = SosService.instance.contacts;
    final user = UserService.instance.profile;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 25,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: activeBooking == null
          ? _buildNoActiveBookingView()
          : _buildActiveProviderSosView(activeBooking, contacts, user),
    );
  }

  // ── 1. If NO Provider is currently booked ──────────────────────────
  Widget _buildNoActiveBookingView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF4E4),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.shield_outlined, color: Color(0xFFE09000), size: 36),
        ),
        const SizedBox(height: 14),
        const Text(
          'No Active Provider on Visit',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A3C5E),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'HomeEase In-App SOS Protection is specifically connected to verified service providers and caregivers during active home bookings.\n\nYou do not have a booked provider currently checked-in or scheduled.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Color(0xFF8FA3B1), height: 1.4),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.activeBookings);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF2D6A4F),
                  side: const BorderSide(color: Color(0xFF2D6A4F)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('View Bookings', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.peoples);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D6A4F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Book a Provider', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── 2. If an Active Booked Provider is present ──────────────────────
  Widget _buildActiveProviderSosView(
    Booking booking,
    List<EmergencyContact> contacts,
    UserProfile user,
  ) {
    final locationText = booking.location.isNotEmpty
        ? booking.location
        : (user.fullAddress.isNotEmpty ? user.fullAddress : 'Current Location');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Drag handle
        Container(
          width: 44,
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 16),

        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.shield_rounded, color: Color(0xFFD90429), size: 22),
            ),
            const SizedBox(width: 10),
            const Text(
              'In-Service SOS Protection',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A3C5E),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ── Active Provider Connection Card (Explicit Association) ──
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF0F3),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFF85A1), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: booking.avatarGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Icon(booking.icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'LINKED SERVICE PROVIDER ON-SITE',
                          style: TextStyle(
                            color: Color(0xFFD90429),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          booking.caregiverName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A3C5E),
                          ),
                        ),
                        Text(
                          '${booking.category} • Booking #${booking.id}',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E7D45).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Verified Pro',
                      style: TextStyle(color: Color(0xFF2E7D45), fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 1, color: Color(0xFFFFCDD2)),
              const SizedBox(height: 8),
              Text(
                'Safety Notice: Activating SOS will report technician ${booking.caregiverName} to Police 119 and transmit your live location coordinates to HomeEase Admin & emergency contacts.',
                style: const TextStyle(fontSize: 11, color: Color(0xFF7A1C29), height: 1.3),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Big SOS Trigger Button
        if (_isCountingDown) ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0F3),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFFF2B66), width: 2),
            ),
            child: Column(
              children: [
                Text(
                  '$_countdown',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFF2B66),
                  ),
                ),
                Text(
                  'Reporting provider ${booking.caregiverName} in 3s...',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF1A3C5E)),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _cancelCountdown,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1A3C5E),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Cancel Alarm'),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          GestureDetector(
            onTap: () => _startCountdown(booking),
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF2B66), Color(0xFFD90429)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF2B66).withValues(alpha: 0.45),
                    blurRadius: 20,
                    spreadRadius: 4,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.touch_app_rounded, color: Colors.white, size: 28),
                    SizedBox(height: 2),
                    Text(
                      'SOS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    Text(
                      'TAP TO REPORT',
                      style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],

        const SizedBox(height: 18),

        // Location of service
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F7FB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, color: Color(0xFF2D6A4F), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Service Location: $locationText',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A3C5E)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Configured emergency contacts summary
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Emergency Contacts (${contacts.length})',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1A3C5E)),
            ),
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.emergencyContacts);
              },
              child: const Text(
                'Manage Contacts →',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2D6A4F)),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Quick Dial 119 Police shortcut
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Dialing Sri Lanka Police Emergency Hotline (119)...'),
                      backgroundColor: Color(0xFFD32F2F),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD32F2F),
                  side: const BorderSide(color: Color(0xFFFFCDD2)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.local_police_rounded, size: 16),
                label: const Text('119 Police Hotline', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Dialing Suwa Seriya Ambulance Hotline (1990)...'),
                      backgroundColor: Color(0xFFC2185B),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFC2185B),
                  side: const BorderSide(color: Color(0xFFF8BBD0)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.emergency_rounded, size: 16),
                label: const Text('1990 Ambulance', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
