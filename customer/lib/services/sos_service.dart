import 'dart:async';
import 'package:flutter/foundation.dart';
import 'api_client.dart';
import 'booking_service.dart';
import 'inbox_service.dart';
import 'user_service.dart';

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
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      relationship: json['relationship']?.toString() ?? 'Family',
    );
  }
}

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

class SosService extends ChangeNotifier {
  static final SosService instance = SosService._();
  SosService._() {
    fetchEmergencyContacts();
  }

  final List<EmergencyContact> _contacts = [];

  bool _isSosActive = false;
  SosIncident? _activeIncident;

  bool get isSosActive => _isSosActive;
  SosIncident? get activeIncident => _activeIncident;
  List<EmergencyContact> get contacts => List.unmodifiable(_contacts);

  bool get hasActiveBookedProvider => activeBookedProvider != null;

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

  /// Fetch emergency contacts strictly from PostgreSQL (`GET /profiles/me/emergency-contacts`)
  Future<void> fetchEmergencyContacts() async {
    await ApiClient.instance.ensureInitialized();
    if (!ApiClient.instance.isAuthenticated) return;
    try {
      final res = await ApiClient.instance.get('/profiles/me/emergency-contacts');
      if (res.isSuccess && res.data is List) {
        final list = res.data as List;
        _contacts
          ..clear()
          ..addAll(
            list
                .whereType<Map>()
                .map((item) => EmergencyContact.fromJson(Map<String, dynamic>.from(item))),
          );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[SosService] Error fetching emergency contacts from DB: $e');
    }
  }

  Future<void> _persistToDatabase() async {
    if (!ApiClient.instance.isAuthenticated) return;
    try {
      final payload = _contacts.map((c) => c.toJson()).toList();
      await ApiClient.instance.put(
        '/profiles/me/emergency-contacts',
        body: payload,
      );
    } catch (e) {
      debugPrint('[SosService] Error saving emergency contacts to DB: $e');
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
    notifyListeners();
    await _persistToDatabase();
  }

  Future<void> removeContact(String id) async {
    _contacts.removeWhere((c) => c.id == id);
    notifyListeners();
    await _persistToDatabase();
  }

  /// Triggers the In-App SOS Emergency Alarm and records it in PostgreSQL (`POST /sos/trigger`)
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

    const gpsCoords = '6.8924° N, 79.8562° E';
    final contactsSummary = _contacts.map((c) => '${c.name} (${c.phone})').toList();

    String incidentId = 'SOS-${now.millisecondsSinceEpoch.toString().substring(9)}';
    try {
      final res = await ApiClient.instance.post(
        '/sos/trigger',
        body: {
          'booking_id': booking.id,
          'service_title': booking.serviceTitle,
          'provider_name': booking.caregiverName,
          'provider_category': booking.category,
          'provider_phone': '+94 77 123 4567',
          'customer_name': user.fullName.isNotEmpty ? user.fullName : 'Customer',
          'customer_phone': user.phone.isNotEmpty ? user.phone : '+94 77 000 0000',
          'location_address': locationStr.isNotEmpty ? locationStr : 'Colombo, Sri Lanka',
          'gps_coordinates': gpsCoords,
          'emergency_contacts_notified': contactsSummary.isNotEmpty
              ? contactsSummary.join(', ')
              : 'Admin Safety Desk Notified',
        },
      );
      if (res.isSuccess && res.data is Map) {
        final serverIncidentId = res.data['incidentId']?.toString();
        if (serverIncidentId != null && serverIncidentId.isNotEmpty) {
          incidentId = serverIncidentId;
        }
      }
      InboxService.instance.fetchNotifications();
    } catch (e) {
      debugPrint('[SosService] Backend SOS trigger error: $e');
    }

    final incident = SosIncident(
      id: incidentId,
      triggeredAt: now,
      bookingId: booking.id,
      serviceTitle: booking.serviceTitle,
      providerName: booking.caregiverName,
      providerCategory: booking.category,
      providerPhone: '+94 77 123 4567',
      customerName: user.fullName.isNotEmpty ? user.fullName : 'Customer',
      customerPhone: user.phone.isNotEmpty ? user.phone : '+94 77 000 0000',
      locationAddress: locationStr.isNotEmpty ? locationStr : 'Colombo, Sri Lanka',
      gpsCoordinates: gpsCoords,
      emergencyContactsNotified: contactsSummary,
      isResolved: false,
    );

    _isSosActive = true;
    _activeIncident = incident;
    notifyListeners();
    return incident;
  }

  void deactivateSos() {
    if (_activeIncident != null) {
      _activeIncident!.isResolved = true;
    }
    _isSosActive = false;
    _activeIncident = null;
    notifyListeners();
  }
}
