import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'booking_service.dart';
import 'user_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  EmergencyContact Model
// ─────────────────────────────────────────────────────────────────────────────
class EmergencyContact {
  final String id;
  final String name;
  final String phone;
  final String relationship;

  EmergencyContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.relationship,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'relationship': relationship,
      };

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      relationship: json['relationship'] as String? ?? 'Family',
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SosIncident Model (Explicitly Linked to the Booked Service Provider)
// ─────────────────────────────────────────────────────────────────────────────
class SosIncident {
  final String id;
  final DateTime triggeredAt;
  final String bookingId;
  final String serviceTitle;
  final String providerName;
  final String providerCategory;
  final String providerPhone;
  final String customerName;
  final String customerPhone;
  final String locationAddress;
  final String gpsCoordinates;
  final List<String> emergencyContactsNotified;
  bool isResolved;

  SosIncident({
    required this.id,
    required this.triggeredAt,
    required this.bookingId,
    required this.serviceTitle,
    required this.providerName,
    required this.providerCategory,
    required this.providerPhone,
    required this.customerName,
    required this.customerPhone,
    required this.locationAddress,
    required this.gpsCoordinates,
    required this.emergencyContactsNotified,
    this.isResolved = false,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  SosService — Central State Manager for In-App Customer Safety & SOS
// ─────────────────────────────────────────────────────────────────────────────
class SosService extends ChangeNotifier {
  static final SosService instance = SosService._();
  SosService._() {
    _loadFromStorage();
  }

  static const String _kContactsKey = 'homeease_emergency_contacts';

  final List<EmergencyContact> _contacts = [
    EmergencyContact(
      id: 'EC-01',
      name: 'Priyanthi Wickramasinghe',
      phone: '+94 77 449 1123',
      relationship: 'Spouse',
    ),
    EmergencyContact(
      id: 'EC-02',
      name: 'Nalaka Bandara',
      phone: '+94 71 889 4455',
      relationship: 'Brother / Guardian',
    ),
  ];

  bool _isSosActive = false;
  SosIncident? _activeIncident;

  bool get isSosActive => _isSosActive;
  SosIncident? get activeIncident => _activeIncident;
  List<EmergencyContact> get contacts => List.unmodifiable(_contacts);

  /// Check whether the customer currently has an active, confirmed/in-progress booking with a provider
  bool get hasActiveBookedProvider {
    return activeBookedProvider != null;
  }

  /// Get the current active booked provider
  Booking? get activeBookedProvider {
    try {
      final list = BookingService.instance.bookings;
      for (final b in list) {
        if (b.status == 'In Progress' || b.status == 'Confirmed') {
          return b;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedStr = prefs.getString(_kContactsKey);
      if (savedStr != null && savedStr.isNotEmpty) {
        final list = jsonDecode(savedStr) as List;
        _contacts.clear();
        for (var item in list) {
          _contacts.add(EmergencyContact.fromJson(item as Map<String, dynamic>));
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[SosService] Error loading emergency contacts: $e');
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _contacts.map((c) => c.toJson()).toList();
      await prefs.setString(_kContactsKey, jsonEncode(list));
    } catch (e) {
      debugPrint('[SosService] Error saving emergency contacts: $e');
    }
  }

  Future<void> addContact({
    required String name,
    required String phone,
    required String relationship,
  }) async {
    final newContact = EmergencyContact(
      id: 'EC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      name: name.trim(),
      phone: phone.trim(),
      relationship: relationship.trim(),
    );
    _contacts.add(newContact);
    await _saveToStorage();
    notifyListeners();
  }

  Future<void> removeContact(String id) async {
    _contacts.removeWhere((c) => c.id == id);
    await _saveToStorage();
    notifyListeners();
  }

  /// Triggers the In-App SOS Emergency Protection Alarm
  /// Strictly binds the incident to the specified booked service provider
  Future<SosIncident> triggerSos({
    required Booking booking,
    String? customLocation,
  }) async {
    final user = UserService.instance.profile;
    final now = DateTime.now();

    final locationStr = customLocation ??
        (booking.location.trim().isNotEmpty
            ? booking.location.trim()
            : (user.fullAddress.trim().isNotEmpty
                ? user.fullAddress.trim()
                : '${user.streetNo} ${user.city}, Sri Lanka'.trim()));

    // Sri Lanka GPS Coordinates simulation (e.g. Colombo / Kurunegala)
    const gpsCoords = '6.8924° N, 79.8562° E';

    final incident = SosIncident(
      id: 'SOS-${now.year}-${now.millisecondsSinceEpoch.toString().substring(8)}',
      triggeredAt: now,
      bookingId: booking.id,
      serviceTitle: booking.serviceTitle,
      providerName: booking.caregiverName,
      providerCategory: booking.category,
      providerPhone: '+94 77 123 4567',
      customerName: user.fullName.isNotEmpty ? user.fullName : 'Customer',
      customerPhone: user.phone.isNotEmpty ? user.phone : '+94 77 000 0000',
      locationAddress: locationStr.isNotEmpty ? locationStr : 'Bambalapitiya, Colombo 04',
      gpsCoordinates: gpsCoords,
      emergencyContactsNotified: _contacts.map((c) => '${c.name} (${c.phone})').toList(),
      isResolved: false,
    );

    _isSosActive = true;
    _activeIncident = incident;
    notifyListeners();

    debugPrint('[SosService] SOS TRIGGERED for Provider ${booking.caregiverName} on booking ${booking.id}');
    return incident;
  }

  /// Deactivates / resolves the active SOS incident
  void deactivateSos() {
    if (_activeIncident != null) {
      _activeIncident!.isResolved = true;
    }
    _isSosActive = false;
    _activeIncident = null;
    notifyListeners();
    debugPrint('[SosService] SOS Deactivated by user. Status set to SAFE.');
  }
}
