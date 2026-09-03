import 'package:flutter/material.dart';

// ─────────────────────────────────────────────
//  Shared Booking Data Model
// ─────────────────────────────────────────────
class Booking {
  final String id;
  final String caregiverName;
  final String serviceTitle;
  final String category;
  String dateTime;           // Display string e.g. "Sep 5 • 10:00 AM"
  DateTime bookingDate;      // Actual date for calendar highlighting (mutable for updates)
  String? selectedTime;      // User-selected time slot
  final String location;
  String status; // 'Requested', 'Confirmed', 'In Progress', 'Cancelled'
  final IconData icon;
  final List<Color> avatarGradient;

  Booking({
    required this.id,
    required this.caregiverName,
    required this.serviceTitle,
    required this.category,
    required this.dateTime,
    required this.bookingDate,
    this.selectedTime,
    required this.location,
    required this.status,
    required this.icon,
    required this.avatarGradient,
  });
}

// ─────────────────────────────────────────────
//  Central Booking Service (State Manager)
// ─────────────────────────────────────────────
class BookingService extends ChangeNotifier {
  static final BookingService instance = BookingService._();
  BookingService._();

  // Initial empty bookings list (demo data removed)
  final List<Booking> _bookings = [];

  List<Booking> get bookings => List.unmodifiable(_bookings);

  /// Add new booking when user books a caregiver
  void addBooking({
    required String caregiverName,
    required String serviceTitle,
    required String category,
    required IconData icon,
    required List<Color> avatarGradient,
    DateTime? bookingDate,    // The date the user selected in the booking form
    String? selectedTime,     // The time slot selected by the user
  }) {
    final now = DateTime.now();
    final chosenDate = bookingDate ?? DateTime(now.year, now.month, now.day);
    final displayDate = (bookingDate == null)
        ? 'Today • Just Now'
        : '${_monthShort(chosenDate.month)} ${chosenDate.day} • ${selectedTime ?? ''}';

    // Check if caregiver already has an active (non-cancelled) booking
    final existingIndex = _bookings.indexWhere(
      (b) => b.caregiverName == caregiverName && b.status != 'Cancelled',
    );
    if (existingIndex != -1) {
      // Update existing booking with new date/time
      _bookings[existingIndex].status = 'Requested';
      _bookings[existingIndex].dateTime = displayDate;
      _bookings[existingIndex].bookingDate = chosenDate;
      if (selectedTime != null) _bookings[existingIndex].selectedTime = selectedTime;
      notifyListeners();
    } else {
      final newId = 'BK-${1000 + _bookings.length + 1}';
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
  }

  static String _monthShort(int m) => [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec'
  ][m - 1];


  /// Confirm caregiver booking status ('Requested' -> 'Confirmed')
  void confirmBooking(String id) {
    final index = _bookings.indexWhere((b) => b.id == id);
    if (index != -1) {
      _bookings[index].status = 'Confirmed';
      notifyListeners();
    }
  }

  /// Cancel booking ('Requested' / 'Confirmed' -> 'Cancelled')
  void cancelBooking(String id) {
    final index = _bookings.indexWhere((b) => b.id == id);
    if (index != -1) {
      _bookings[index].status = 'Cancelled';
      notifyListeners();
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
}
