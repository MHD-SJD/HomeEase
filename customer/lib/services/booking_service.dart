import 'package:flutter/material.dart';
import 'api_client.dart';

// ─────────────────────────────────────────────
//  Shared Booking Data Model
// ─────────────────────────────────────────────
class Booking {
  final String id;
  final String? providerProfileId;
  final String caregiverName;
  final String serviceTitle;
  final String category;
  String dateTime;           // Display string e.g. "Sep 5 • 10:00 AM"
  DateTime bookingDate;      // Actual date for calendar highlighting
  String? selectedTime;      // User-selected time slot
  final String location;
  String status; // 'Requested', 'Provider Quoted', 'Confirmed', 'In Progress', 'Completed', 'Cancelled', 'Rejected'
  double? amount;
  final String? notes;
  final IconData icon;
  final List<Color> avatarGradient;
  double? customerRating;
  String? customerFeedback;
  bool reviewSkipped;

  Booking({
    required this.id,
    this.providerProfileId,
    required this.caregiverName,
    required this.serviceTitle,
    required this.category,
    required this.dateTime,
    required this.bookingDate,
    this.selectedTime,
    required this.location,
    required this.status,
    this.amount,
    this.notes,
    required this.icon,
    required this.avatarGradient,
    this.customerRating,
    this.customerFeedback,
    this.reviewSkipped = false,
  });
}

// ─────────────────────────────────────────────
//  Central Booking Service (State Manager)
// ─────────────────────────────────────────────
class BookingService extends ChangeNotifier {
  static final BookingService instance = BookingService._();
  BookingService._() {
    fetchBookings();
  }

  final List<Booking> _bookings = [];
  bool _isLoading = false;

  List<Booking> get bookings => List.unmodifiable(_bookings);
  bool get isLoading => _isLoading;

  /// Fetch bookings from backend
  Future<void> fetchBookings() async {
    await ApiClient.instance.ensureInitialized();
    if (!ApiClient.instance.isAuthenticated) return;
    _isLoading = true;

    try {
      final res = await ApiClient.instance.get('/bookings/me');
      if (res.isSuccess && res.data is List) {
        final list = res.data as List;
        _bookings.clear();
        for (var item in list) {
          if (item is Map) {
            final id = item['id']?.toString() ?? '';
            final caregiver = item['caregiver_name']?.toString() ?? 'Assigned Caregiver';
            final title = item['service_title']?.toString() ?? 'Home Care Service';
            final category = item['category']?.toString() ?? 'General Care';
            final statusRaw = item['status']?.toString() ?? 'confirmed';
            final dateStr = item['scheduled_date']?.toString() ?? '';
            DateTime parsedDate = DateTime.now();
            try {
              if (dateStr.isNotEmpty) parsedDate = DateTime.parse(dateStr);
            } catch (_) {}

            final displayDate = '${_monthShort(parsedDate.month)} ${parsedDate.day} • ${item['scheduled_start_time'] ?? 'Flexible'}';

            _bookings.add(
              Booking(
                id: id,
                providerProfileId: item['provider_profile_id']?.toString(),
                caregiverName: caregiver,
                serviceTitle: title,
                category: category,
                dateTime: displayDate,
                bookingDate: parsedDate,
                selectedTime: item['scheduled_start_time']?.toString(),
                location: item['address_line']?.toString() ?? 'Colombo, Sri Lanka',
                status: _normalizeStatus(statusRaw),
                amount: (item['amount'] as num?)?.toDouble(),
                notes: item['notes']?.toString(),
                icon: _categoryIcon(category),
                avatarGradient: _avatarGradient(caregiver),
                customerRating: (item['customer_rating'] as num?)?.toDouble(),
                customerFeedback: item['customer_feedback']?.toString(),
                reviewSkipped: item['review_skipped'] == true,
              ),
            );
          }
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[BookingService] Error fetching bookings: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add new booking when user books a caregiver.
  /// Returns `null` on success, or an error message if the backend rejected it.
  Future<String?> addBooking({
    required String caregiverName,
    required String serviceTitle,
    required String category,
    required IconData icon,
    required List<Color> avatarGradient,
    DateTime? bookingDate,
    String? selectedTime,
    String? providerProfileId,
    String? notes,
  }) async {
    await ApiClient.instance.ensureInitialized();
    final now = DateTime.now();
    final chosenDate = bookingDate ?? DateTime(now.year, now.month, now.day);
    final displayDate = (bookingDate == null)
        ? 'Today • Just Now'
        : '${_monthShort(chosenDate.month)} ${chosenDate.day} • ${selectedTime ?? ''}';

    String newId = 'BK-${1000 + _bookings.length + 1}';

    // 1. Post to PostgreSQL Backend API
    if (!ApiClient.instance.isAuthenticated) {
      return 'Please sign in to send a booking request.';
    }

    try {
      final dateIso =
          '${chosenDate.year}-${chosenDate.month.toString().padLeft(2, '0')}-${chosenDate.day.toString().padLeft(2, '0')}';
      final res = await ApiClient.instance.post(
        '/bookings',
        body: {
          if (providerProfileId != null && providerProfileId.isNotEmpty)
            'provider_profile_id': providerProfileId,
          'caregiver_name': caregiverName,
          'service_title': serviceTitle,
          'category_name': category,
          'scheduled_date': dateIso,
          'scheduled_time': selectedTime,
          'address_line': 'Colombo, Sri Lanka',
          'city': 'Colombo',
          'notes': (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : 'Booked via Home Ease Mobile App',
        },
      );

      if (!res.isSuccess) {
        return res.errorMessage ?? 'Could not save booking. Please try again.';
      }

      if (res.data is Map) {
        final serverId = res.data['id']?.toString();
        if (serverId != null && serverId.isNotEmpty) {
          newId = serverId;
        }
      }
    } catch (e) {
      debugPrint('[BookingService] Backend addBooking error: $e');
      return 'Network error while creating booking.';
    }

    // 2. Update local state after PostgreSQL persistence succeeds
    final existingIndex = _bookings.indexWhere(
      (b) => b.caregiverName == caregiverName && b.status != 'Cancelled',
    );
    if (existingIndex != -1) {
      _bookings[existingIndex].status = 'Requested';
      _bookings[existingIndex].dateTime = displayDate;
      _bookings[existingIndex].bookingDate = chosenDate;
      if (selectedTime != null) _bookings[existingIndex].selectedTime = selectedTime;
      notifyListeners();
    } else {
      final newBooking = Booking(
        id: newId,
        caregiverName: caregiverName,
        serviceTitle: serviceTitle,
        category: category,
        dateTime: displayDate,
        bookingDate: chosenDate,
        selectedTime: selectedTime,
        location: 'Colombo, Sri Lanka',
        status: 'Requested',
        icon: icon,
        avatarGradient: avatarGradient,
      );
      _bookings.insert(0, newBooking);
      notifyListeners();
    }
    return null;
  }

  static String _monthShort(int m) => [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec'
  ][m - 1];

  /// Confirm caregiver booking status ('Requested' / 'Provider Quoted' -> 'Confirmed')
  Future<bool> confirmBooking(String id) async {
    await ApiClient.instance.ensureInitialized();
    final index = _bookings.indexWhere((b) => b.id == id);
    final previousStatus = index != -1 ? _bookings[index].status : null;
    if (index != -1) {
      _bookings[index].status = 'Confirmed';
      notifyListeners();
    }

    if (ApiClient.instance.isAuthenticated && id.contains('-')) {
      try {
        final res = await ApiClient.instance.post('/bookings/$id/confirm');
        if (res.isSuccess) {
          await fetchBookings();
          return true;
        }
        if (index != -1 && previousStatus != null) {
          _bookings[index].status = previousStatus;
          notifyListeners();
        }
        return false;
      } catch (e) {
        debugPrint('[BookingService] Backend confirmBooking error: $e');
        if (index != -1 && previousStatus != null) {
          _bookings[index].status = previousStatus;
          notifyListeners();
        }
        return false;
      }
    }
    return true;
  }

  /// Cancel/Reject booking ('Requested' / 'Provider Quoted' / 'Confirmed' -> 'Cancelled')
  Future<bool> cancelBooking(String id, {String? reason}) async {
    await ApiClient.instance.ensureInitialized();
    final index = _bookings.indexWhere((b) => b.id == id);
    final previousStatus = index != -1 ? _bookings[index].status : null;
    if (index != -1) {
      _bookings[index].status = 'Cancelled';
      notifyListeners();
    }

    if (ApiClient.instance.isAuthenticated && id.contains('-')) {
      try {
        final res = await ApiClient.instance.post(
          '/bookings/$id/cancel',
          body: {'reason': reason ?? 'Rejected/Cancelled by customer via app'},
        );
        if (res.isSuccess) {
          await fetchBookings();
          return true;
        }
        if (index != -1 && previousStatus != null) {
          _bookings[index].status = previousStatus;
          notifyListeners();
        }
        return false;
      } catch (e) {
        debugPrint('[BookingService] Backend cancelBooking error: $e');
        if (index != -1 && previousStatus != null) {
          _bookings[index].status = previousStatus;
          notifyListeners();
        }
        return false;
      }
    }
    return true;
  }

  /// Submit an optional rating & feedback for a completed booking, or skip it.
  /// Returns `null` on success, or an error message on failure.
  Future<String?> submitBookingReview({
    required String bookingId,
    double? rating,
    String? comment,
    bool skip = false,
  }) async {
    await ApiClient.instance.ensureInitialized();
    if (!ApiClient.instance.isAuthenticated) {
      return 'Please sign in to submit feedback.';
    }
    try {
      final res = await ApiClient.instance.post(
        '/bookings/$bookingId/review',
        body: {
          'rating': ?rating,
          'comment': ?comment,
          'skip': skip,
        },
      );
      if (!res.isSuccess) {
        return res.errorMessage ?? 'Could not save review.';
      }

      final idx = _bookings.indexWhere((b) => b.id == bookingId);
      if (idx != -1) {
        if (skip) {
          _bookings[idx].reviewSkipped = true;
        } else {
          _bookings[idx].customerRating = rating;
          _bookings[idx].customerFeedback = comment;
          _bookings[idx].reviewSkipped = false;
        }
        notifyListeners();
      }
      return null;
    } catch (e) {
      debugPrint('[BookingService] submitBookingReview error: $e');
      return 'Network error while saving review.';
    }
  }

  /// Get all bookings for a specific calendar date
  List<Booking> getBookingsForDate(DateTime date) {
    return _bookings.where((b) {
      return b.bookingDate.year == date.year &&
             b.bookingDate.month == date.month &&
             b.bookingDate.day == date.day;
    }).toList();
  }

  /// Get all unique booking dates (for calendar dot markers)
  Set<DateTime> get bookedDates {
    return _bookings.map((b) => b.bookingDate).toSet();
  }

  String _normalizeStatus(String raw) {
    switch (raw.toLowerCase()) {
      case 'provider quoted':
      case 'provider_quoted':
      case 'awaiting_customer':
      case 'awaitingcustomer':
        return 'Provider Quoted';
      case 'confirmed':
        return 'Confirmed';
      case 'in_progress':
      case 'checked_in':
      case 'provider_en_route':
        return 'In Progress';
      case 'declined':
      case 'rejected':
        return 'Rejected';
      case 'cancelled':
        return 'Cancelled';
      case 'completed':
      case 'customer_confirmed':
        return 'Completed';
      default:
        return 'Requested';
    }
  }

  IconData _categoryIcon(String category) {
    final cat = category.toLowerCase();
    if (cat.contains('clean')) return Icons.cleaning_services_rounded;
    if (cat.contains('kitchen')) return Icons.kitchen_rounded;
    if (cat.contains('bath')) return Icons.bathtub_rounded;
    if (cat.contains('plumb')) return Icons.plumbing_rounded;
    if (cat.contains('carpent')) return Icons.carpenter_rounded;
    if (cat.contains('electr')) return Icons.electrical_services_rounded;
    if (cat.contains('nurse')) return Icons.medical_services_rounded;
    if (cat.contains('elder')) return Icons.elderly_rounded;
    if (cat.contains('baby')) return Icons.child_care_rounded;
    return Icons.handyman_rounded;
  }

  List<Color> _avatarGradient(String name) {
    final colors = [
      [const Color(0xFF2BAAAA), const Color(0xFF1A3C5E)],
      [const Color(0xFF6C63FF), const Color(0xFF3D35CC)],
      [const Color(0xFFE85D7A), const Color(0xFFCC2B50)],
      [const Color(0xFF2D6A4F), const Color(0xFF1B4332)],
      [const Color(0xFFE09000), const Color(0xFFB26B00)],
    ];
    return colors[name.hashCode.abs() % colors.length];
  }
}
