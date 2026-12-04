import 'dart:async';
import 'package:flutter/material.dart';
import '../models/customer_order.dart';
import '../models/quick_booking_model.dart';
import 'order_service.dart';

class QuickBookingService extends ChangeNotifier {
  static final QuickBookingService _instance = QuickBookingService._internal();
  factory QuickBookingService() => _instance;

  QuickBookingService._internal();

  QuickBookingModel? _activeBooking;
  CustomerOrder? _lastAcceptedOrder;
  Timer? _countdownTimer;
  bool _dialogDismissed = false;
  bool _isAppOpen = true;
  bool _showBackgroundNotification = false;

  QuickBookingModel? get activeBooking => _activeBooking;
  CustomerOrder? get lastAcceptedOrder => _lastAcceptedOrder;

  bool get hasActiveAlert =>
      _activeBooking != null &&
      _activeBooking!.status == QuickBookingStatus.pending &&
      !_activeBooking!.isExpired;

  bool get dialogDismissed => _dialogDismissed;
  void setDialogDismissed(bool val) {
    _dialogDismissed = val;
    notifyListeners();
  }

  bool get isAppOpen => _isAppOpen;
  void setIsAppOpen(bool val) {
    _isAppOpen = val;
    notifyListeners();
  }

  bool get showBackgroundNotification => _showBackgroundNotification;
  void dismissBackgroundNotification() {
    _showBackgroundNotification = false;
    notifyListeners();
  }

  void openAppFromNotification() {
    _showBackgroundNotification = false;
    _isAppOpen = true;
    _dialogDismissed = false;
    notifyListeners();
  }

  /// True during the initial 1-minute window when app is open
  bool get shouldShowPopup =>
      hasActiveAlert &&
      _isAppOpen &&
      !_dialogDismissed &&
      (_activeBooking?.isPopupPhase ?? false);

  /// True for the remaining 4 minutes (up to total 5 minutes)
  bool get isTopBannerPhase =>
      hasActiveAlert &&
      (!(_activeBooking?.isPopupPhase ?? false) || _dialogDismissed);

  int get remainingSeconds => _activeBooking?.remainingSeconds ?? 0;
  int get popupRemainingSeconds => _activeBooking?.popupRemainingSeconds ?? 0;

  String get formattedTimeLeft {
    if (_activeBooking == null) return '05:00';
    return _activeBooking!.formattedTimeLeft;
  }

  String get formattedPopupTimeLeft {
    if (_activeBooking == null) return '01:00';
    return _activeBooking!.formattedPopupTimeLeft;
  }

  double get progressRatio {
    if (_activeBooking == null || _activeBooking!.timeoutSeconds == 0) return 0.0;
    return remainingSeconds / _activeBooking!.timeoutSeconds.toDouble();
  }

  double get popupProgressRatio {
    if (_activeBooking == null || _activeBooking!.popupSeconds == 0) return 0.0;
    return popupRemainingSeconds / _activeBooking!.popupSeconds.toDouble();
  }

  Color get urgencyColor {
    final secs = remainingSeconds;
    if (secs > 180) return const Color(0xFF16A34A); // Green (> 3 mins)
    if (secs > 60) return const Color(0xFFD97706); // Amber (1 - 3 mins)
    return const Color(0xFFDC2626); // Red (< 1 min emergency!)
  }

  /// Start an incoming quick booking with 1-min popup + 4-min top banner (5 mins total)
  void startBookingAlert(QuickBookingModel booking, {bool appOpen = true}) {
    _countdownTimer?.cancel();
    _activeBooking = booking;
    _dialogDismissed = false;
    _isAppOpen = appOpen;
    _showBackgroundNotification = !appOpen;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_activeBooking == null || _activeBooking!.isExpired) {
        timer.cancel();
        if (_activeBooking != null && _activeBooking!.status == QuickBookingStatus.pending) {
          _activeBooking!.status = QuickBookingStatus.timedOut;
        }
        // Completely clear expired alert after 5 minutes
        _activeBooking = null;
        _showBackgroundNotification = false;
        notifyListeners();
      } else {
        // When 1-minute popup expires, auto-dismiss modal so it counts remaining 4 mins on top banner
        if (_activeBooking!.popupRemainingSeconds <= 0 && !_dialogDismissed) {
          _dialogDismissed = true;
        }
        notifyListeners();
      }
    });

    notifyListeners();
  }

  /// Accept the incoming quick booking within 5 minutes
  bool acceptBooking({bool markEnRoute = false}) {
    return acceptBookingAndGetOrder(markEnRoute: markEnRoute) != null;
  }

  /// Accept the incoming quick booking and return the created [CustomerOrder]
  CustomerOrder? acceptBookingAndGetOrder({bool markEnRoute = false}) {
    if (_activeBooking == null || _activeBooking!.isExpired) return null;

    _countdownTimer?.cancel();
    _activeBooking!.status = QuickBookingStatus.accepted;
    _showBackgroundNotification = false;

    // Convert and add into active orders in OrderService
    final order = _activeBooking!.toCustomerOrder(isEnRoute: markEnRoute);
    _lastAcceptedOrder = order;
    OrderService().addAcceptedQuickOrder(order);

    notifyListeners();
    return order;
  }

  /// Decline the incoming quick booking
  void declineBooking() {
    _countdownTimer?.cancel();
    if (_activeBooking != null) {
      _activeBooking!.status = QuickBookingStatus.declined;
    }
    _activeBooking = null;
    _showBackgroundNotification = false;
    notifyListeners();
  }

  /// Clear the active booking after timeout/dismissal
  void clearAlert() {
    _countdownTimer?.cancel();
    _activeBooking = null;
    _showBackgroundNotification = false;
    notifyListeners();
  }

  /// Simulate an incoming 5-minute emergency Quick Booking
  void simulateIncomingQuickBooking({
    bool appOpen = true,
    String? category,
    String? title,
    String? customerName,
    String? address,
    double? amount,
    double? distanceKm,
  }) {
    final sample = QuickBookingModel(
      id: 'QB-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      customerName: customerName ?? 'Nadeeka Bandara',
      customerPhone: '+94 77 123 9876',
      address: address ?? 'No. 45/2, Baseline Road, Colombo 09',
      category: category ?? 'Plumbing',
      serviceTitle: title ?? 'Emergency Washbasin Pipe Burst & Water Overflow',
      description:
          'Main copper pipe connection under the bathroom sink has cracked and water is gushing across the floor. Angle valve is stuck. Need immediate arrival, water shutoff, and new flexible connector fitted.',
      date: 'Today, Immediate',
      time: 'Within 30 Mins (Rapid Dispatch)',
      estimatedAmount: amount ?? 4500.0,
      distanceKm: distanceKm ?? 0.8,
      timeoutSeconds: 300, // 5 Minutes total
      popupSeconds: 60, // 1 Minute popup
      createdAt: DateTime.now(),
    );

    startBookingAlert(sample, appOpen: appOpen);
  }
}
