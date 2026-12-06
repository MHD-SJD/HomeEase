enum OrderStatus { pending, awaitingCustomer, accepted, inProgress, completed, declined }

extension OrderStatusExtension on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending Request';
      case OrderStatus.awaitingCustomer:
        return 'Awaiting Customer';
      case OrderStatus.accepted:
        return 'Accepted';
      case OrderStatus.inProgress:
        return 'In Progress';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.declined:
        return 'Declined';
    }
  }

  String toApiValue() => name;

  static OrderStatus fromApiValue(String? value) {
    switch (value?.toLowerCase()) {
      case 'awaitingcustomer':
      case 'awaiting_customer':
      case 'provider quoted':
      case 'provider_quoted':
        return OrderStatus.awaitingCustomer;
      case 'accepted':
      case 'confirmed':
        return OrderStatus.accepted;
      case 'inprogress':
      case 'in_progress':
      case 'in progress':
        return OrderStatus.inProgress;
      case 'completed':
      case 'finished':
        return OrderStatus.completed;
      case 'declined':
      case 'rejected':
      case 'cancelled':
        return OrderStatus.declined;
      case 'pending':
      default:
        return OrderStatus.pending;
    }
  }
}

class CustomerOrder {
  final String id;
  final String clientName;
  final String clientPhone;
  final String clientAddress;
  final String serviceType;
  final String? jobTitle;
  final int? agreedWarrantyMonths;
  final String description;
  String time;
  String amount;
  OrderStatus status;
  final DateTime createdAt;
  DateTime? completedAt;
  final String? rejectionReason;
  final double? rating;
  final String? review;
  String? completionNotes;
  String? cancellationReason;
  String? rescheduleReason;
  DateTime? workEndedAt;
  final bool isImmediate;
  final bool isDirectBooking;
  final String requestType;
  final String? orderNumber;
  final String? bookingType; // 'quick' or 'personal'
  final String? scheduledDateText;
  final String? caregiverName;

  // Live service execution workflow fields
  bool isEnRoute;
  DateTime? enRouteAt;
  bool hasArrived;
  DateTime? arrivedAt;
  DateTime? workStartedAt;
  int workDurationSeconds;
  String? paymentStatus; // 'Pending', 'Invoice Sent', 'Paid'
  String? paymentMethod; // 'Cash', 'Online', 'Card Pay'

  CustomerOrder({
    required this.id,
    required this.clientName,
    required this.clientPhone,
    required this.clientAddress,
    required this.serviceType,
    this.jobTitle,
    this.agreedWarrantyMonths,
    required this.description,
    required this.time,
    required this.amount,
    this.status = OrderStatus.pending,
    this.isImmediate = false,
    this.isDirectBooking = false,
    this.requestType = 'customer_post',
    this.orderNumber,
    this.bookingType,
    this.scheduledDateText,
    this.caregiverName,
    DateTime? createdAt,
    this.completedAt,
    this.rejectionReason,
    this.rating,
    this.review,
    this.completionNotes,
    this.cancellationReason,
    this.rescheduleReason,
    this.workEndedAt,
    this.isEnRoute = false,
    this.enRouteAt,
    this.hasArrived = false,
    this.arrivedAt,
    this.workStartedAt,
    this.workDurationSeconds = 0,
    this.paymentStatus,
    this.paymentMethod,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Whether this direct booking originated as a Quick / Urgent Booking.
  bool get isQuickBooking {
    if (bookingType == 'quick' || isImmediate) return true;
    final combined = '${jobTitle ?? ''} $description $time'.toLowerCase();
    return combined.contains('quick') ||
        combined.contains('urgent') ||
        combined.contains('instant') ||
        combined.contains('asap') ||
        combined.contains('emergency');
  }

  /// Human-readable live execution sub-stage for provider & customer tracking
  String get executionStageLabel {
    if (cancellationReason != null) return 'Cancelled';
    if (status == OrderStatus.completed) {
      if (paymentStatus == 'Paid') {
        return 'Completed • Paid (${paymentMethod ?? 'Settled'})';
      }
      return paymentStatus == 'Invoice Sent'
          ? 'Awaiting payment'
          : 'Work completed • Invoice pending';
    }
    if (status == OrderStatus.inProgress) {
      return 'Work In Progress';
    }
    if (status == OrderStatus.accepted) {
      if (hasArrived) {
        return 'Arrived at Workplace • Pre-Work Inspection';
      }
      if (isEnRoute) {
        return 'On the Way to Workplace';
      }
      return 'Accepted • Ready to Depart';
    }
    return status.label;
  }

  double get numericAmount {
    final cleaned =
        (RegExp(r'\d[\d,]*(?:\.\d+)?').firstMatch(amount)?.group(0) ?? '')
            .replaceAll(',', '');
    return double.tryParse(cleaned) ?? 0.0;
  }

  /// Extracts the time portion without day prefix, e.g. "04:30 PM" from "Today, 04:30 PM"
  String get timeOnly {
    if (time.contains(',')) {
      final parts = time.split(',');
      if (parts.length > 1) return parts.sublist(1).join(',').trim();
    }
    return time.trim();
  }

  /// Extracts day prefix, e.g. "Today", "Tomorrow"
  String get dayOnly {
    if (time.contains(',')) {
      return time.split(',').first.trim();
    }
    return 'Today';
  }

  /// Categorizes order time into a standard slot: 'Morning', 'Afternoon', 'Evening', or 'Night'
  String get timePeriod {
    final lower = time.toLowerCase();
    final regExp = RegExp(r'(\d{1,2}):(\d{2})\s*(am|pm)', caseSensitive: false);
    final match = regExp.firstMatch(lower);
    if (match != null) {
      int hour = int.tryParse(match.group(1)!) ?? 12;
      final meridian = match.group(3)!.toLowerCase();
      if (meridian == 'am') {
        return 'Morning';
      } else {
        // PM
        if (hour == 12 || hour < 4) {
          return 'Afternoon';
        } else if (hour >= 4 && hour < 7) {
          return 'Evening';
        } else {
          return 'Night';
        }
      }
    }
    if (lower.contains('am')) return 'Morning';
    if (lower.contains('pm')) return 'Afternoon';
    return 'Scheduled';
  }

  /// Human-friendly time slot period range with Sinhala context
  String get timePeriodRange {
    switch (timePeriod) {
      case 'Morning':
        return '08:00 AM – 12:00 PM (Morning Slot / උදෑසන)';
      case 'Afternoon':
        return '12:00 PM – 04:00 PM (Afternoon Slot / දහවල්)';
      case 'Evening':
        return '04:00 PM – 07:00 PM (Evening Slot / සවස)';
      case 'Night':
        return '07:00 PM – 10:00 PM (Night Slot / රාත්‍රී)';
      default:
        return 'Scheduled Time Window';
    }
  }

  /// Short time period badge, e.g. "Evening Slot"
  String get timePeriodLabel => '$timePeriod Slot';

  /// Returns hour of the day as double (e.g. 16.5 for 04:30 PM, 10.5 for 10:30 AM)
  double get hourFraction {
    final lower = time.toLowerCase();
    final regExp = RegExp(r'(\d{1,2}):(\d{2})\s*(am|pm)', caseSensitive: false);
    final match = regExp.firstMatch(lower);
    if (match != null) {
      int hour = int.tryParse(match.group(1)!) ?? 0;
      final minute = int.tryParse(match.group(2)!) ?? 0;
      final meridian = match.group(3)!.toLowerCase();
      if (meridian == 'pm' && hour < 12) hour += 12;
      if (meridian == 'am' && hour == 12) hour = 0;
      return hour + (minute / 60.0);
    }
    return 9.0;
  }

  /// Formatted 1-hour slot range, e.g. "04:30 PM - 05:30 PM"
  String get timeSlotRange {
    final lower = time.toLowerCase();
    final regExp = RegExp(r'(\d{1,2}):(\d{2})\s*(am|pm)', caseSensitive: false);
    final match = regExp.firstMatch(lower);
    if (match != null) {
      int hour = int.tryParse(match.group(1)!) ?? 0;
      final minute = int.tryParse(match.group(2)!) ?? 0;
      final meridian = match.group(3)!.toUpperCase();
      int endHour = hour + 1;
      String endMeridian = meridian;
      if (endHour == 12 && meridian == 'AM') endMeridian = 'PM';
      if (endHour > 12) endHour -= 12;
      final minStr = minute.toString().padLeft(2, '0');
      return '$hour:$minStr $meridian - $endHour:$minStr $endMeridian';
    }
    return timeOnly;
  }

  /// Resolves the concrete date this job is scheduled for
  DateTime get scheduledDate {
    final ymdMatch = RegExp(r'(\d{4})-(\d{2})-(\d{2})').firstMatch(time);
    if (ymdMatch != null) {
      final parsed = DateTime.tryParse(ymdMatch.group(0)!);
      if (parsed != null) return parsed;
    }
    final explicitDate = DateTime.tryParse(time.split(',').first.trim());
    if (explicitDate != null) return explicitDate;
    final now = DateTime.now();
    final lower = time.toLowerCase();
    if (lower.contains('today')) {
      return DateTime(now.year, now.month, now.day);
    }
    if (lower.contains('tomorrow')) {
      return DateTime(
        now.year,
        now.month,
        now.day,
      ).add(const Duration(days: 1));
    }
    if (lower.contains('yesterday')) {
      return DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 1));
    }
    final inDaysMatch = RegExp(r'in\s+(\d+)\s+days?').firstMatch(lower);
    if (inDaysMatch != null) {
      final days = int.tryParse(inDaysMatch.group(1)!) ?? 0;
      return DateTime(now.year, now.month, now.day).add(Duration(days: days));
    }
    final daysAgoMatch = RegExp(r'(\d+)\s+days?\s+ago').firstMatch(lower);
    if (daysAgoMatch != null) {
      final days = int.tryParse(daysAgoMatch.group(1)!) ?? 0;
      return DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: days));
    }
    return DateTime(createdAt.year, createdAt.month, createdAt.day);
  }

  /// Checks if this job is scheduled on the given calendar date
  bool isScheduledOn(DateTime date) {
    final s = scheduledDate;
    return s.year == date.year && s.month == date.month && s.day == date.day;
  }

  /// Create [CustomerOrder] from backend JSON payload
  factory CustomerOrder.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'] ?? json['fee'];
    final rawAmountStr = (rawAmount ?? '').toString().trim();
    final isZeroOrEmpty = rawAmountStr.isEmpty ||
        rawAmountStr == '0' ||
        rawAmountStr == '0.0' ||
        rawAmountStr == '0.00' ||
        rawAmountStr == 'LKR 0.00';
    final formattedAmount = isZeroOrEmpty
        ? ''
        : rawAmount is num
        ? 'LKR ${rawAmount.toStringAsFixed(2)}'
        : (rawAmountStr.startsWith('LKR') || rawAmountStr.startsWith(r'$'))
        ? rawAmountStr
        : 'LKR $rawAmountStr';

    final clientName =
        (json['clientName'] ??
                json['customerName'] ??
                json['client_name'] ??
                'Customer')
            .toString();
    final clientPhone =
        (json['clientPhone'] ??
                json['customerPhone'] ??
                json['client_phone'] ??
                '')
            .toString();
    final clientAddress =
        (json['clientAddress'] ??
                json['address'] ??
                json['client_address'] ??
                'Colombo')
            .toString();
    final serviceType =
        (json['serviceType'] ??
                json['category'] ??
                json['title'] ??
                'General Service')
            .toString();
    final description =
        (json['description'] ?? json['notes'] ?? json['title'] ?? '')
            .toString();
    final timeStr =
        (json['time'] ?? json['scheduledTime'] ?? json['date'] ?? 'Flexible')
            .toString();

    final orderNumber = json['orderNumber']?.toString();
    final requestType = (json['requestType'] ?? 'customer_post').toString();
    final isDirect =
        json['isDirectBooking'] == true ||
        requestType == 'personal_request' ||
        (orderNumber != null && orderNumber.toUpperCase().startsWith('BK-'));
    final isQuick =
        json['isQuickBooking'] == true ||
        json['isImmediate'] == true ||
        json['is_immediate'] == true ||
        json['bookingType']?.toString().toLowerCase() == 'quick' ||
        (json['description'] ?? '').toString().toLowerCase().contains(
          'urgent',
        ) ||
        (json['description'] ?? '').toString().toLowerCase().contains(
          'quick',
        ) ||
        (json['time'] ?? '').toString().toLowerCase().contains('urgent');

    return CustomerOrder(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      clientName: clientName.isNotEmpty ? clientName : 'Customer',
      clientPhone: clientPhone,
      clientAddress: clientAddress,
      serviceType: serviceType,
      jobTitle: json['title']?.toString(),
      agreedWarrantyMonths: int.tryParse(
        '${json['agreedWarrantyMonths'] ?? ''}',
      ),
      description: description,
      time: timeStr,
      amount: formattedAmount,
      status: OrderStatusExtension.fromApiValue(json['status']?.toString()),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
      rejectionReason: (json['rejectionReason'] ?? json['rejection_reason'])
          ?.toString(),
      rating: json['rating'] != null
          ? double.tryParse(json['rating'].toString())
          : null,
      review: json['review']?.toString(),
      completionNotes: (json['completionNotes'] ?? json['completion_notes'])
          ?.toString(),
      cancellationReason: json['cancellationReason']?.toString(),
      rescheduleReason: json['rescheduleReason']?.toString(),
      workStartedAt: DateTime.tryParse('${json['workStartedAt'] ?? ''}'),
      workEndedAt: DateTime.tryParse('${json['workEndedAt'] ?? ''}'),
      workDurationSeconds:
          int.tryParse('${json['workDurationSeconds'] ?? 0}') ?? 0,
      paymentStatus: json['paymentStatus']?.toString(),
      paymentMethod: json['paymentMethod']?.toString(),
      isEnRoute: json['isEnRoute'] == true,
      enRouteAt: DateTime.tryParse('${json['enRouteAt'] ?? ''}'),
      hasArrived: json['hasArrived'] == true,
      arrivedAt: DateTime.tryParse('${json['arrivedAt'] ?? ''}'),
      isImmediate: isQuick,
      isDirectBooking: isDirect,
      requestType: requestType,
      orderNumber: orderNumber,
      bookingType:
          json['bookingType']?.toString() ??
          (isDirect ? (isQuick ? 'quick' : 'personal') : null),
      scheduledDateText: json['date']?.toString(),
      caregiverName: json['caregiverName']?.toString(),
    );
  }

  /// Convert [CustomerOrder] to JSON payload for REST API requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'clientName': clientName,
      'clientPhone': clientPhone,
      'clientAddress': clientAddress,
      'serviceType': serviceType,
      if (jobTitle != null) 'title': jobTitle,
      if (agreedWarrantyMonths != null)
        'agreedWarrantyMonths': agreedWarrantyMonths,
      'description': description,
      'time': time,
      'amount': numericAmount,
      'formattedAmount': amount,
      'isDirectBooking': isDirectBooking,
      'requestType': requestType,
      if (orderNumber != null) 'orderNumber': orderNumber,
      if (bookingType != null) 'bookingType': bookingType,
      if (scheduledDateText != null) 'date': scheduledDateText,
      if (caregiverName != null) 'caregiverName': caregiverName,
      'status': status.toApiValue(),
      'isImmediate': isImmediate,
      'isEnRoute': isEnRoute,
      'enRouteAt': enRouteAt?.toIso8601String(),
      'hasArrived': hasArrived,
      'arrivedAt': arrivedAt?.toIso8601String(),
      'workStartedAt': workStartedAt?.toIso8601String(),
      'workEndedAt': workEndedAt?.toIso8601String(),
      'workDurationSeconds': workDurationSeconds,
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      'cancellationReason': cancellationReason,
      'rescheduleReason': rescheduleReason,
      'createdAt': createdAt.toIso8601String(),
      if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (rating != null) 'rating': rating,
      if (review != null) 'review': review,
      if (completionNotes != null) 'completionNotes': completionNotes,
    };
  }

  /// Returns realistic Sri Lankan demo orders matching HomeEase platform standards
  static List<CustomerOrder> getInitialOrders() {
    final now = DateTime.now();

    return [
      // --- Matched Pending & Urgent Service Posts ---
      CustomerOrder(
        id: 'ORD-101',
        clientName: 'Praveen Rathnayake',
        clientPhone: '+94 77 555 4321',
        clientAddress: 'No. 42/B, Flower Road, Colombo 07',
        serviceType: 'Emergency Plumbing Repair',
        description: 'Bathroom pipe joint burst under sink, urgent shut-off and PVC fitting replacement needed.',
        time: 'Today, 02:00 PM',
        amount: 'LKR 3,500.00',
        status: OrderStatus.pending,
        createdAt: now.subtract(const Duration(minutes: 15)),
        isImmediate: true,
      ),
      CustomerOrder(
        id: 'ORD-102',
        clientName: 'Chamari Wickramasinghe',
        clientPhone: '+94 71 445 8899',
        clientAddress: 'No. 18, Havelock Road, Colombo 05',
        serviceType: 'Main Distribution Board Trip & Rewiring',
        description: 'Main 40A trip switch tripping intermittently when water pump or refrigerator starts.',
        time: 'Today, 03:30 PM',
        amount: 'LKR 4,500.00',
        status: OrderStatus.pending,
        createdAt: now.subtract(const Duration(minutes: 40)),
        isImmediate: true,
      ),
      CustomerOrder(
        id: 'ORD-103',
        clientName: 'Dilani Fernando',
        clientPhone: '+94 77 334 6655',
        clientAddress: '45, Galle Road, Dehiwala',
        serviceType: 'Inverter AC Chemical Wash & Gas Top-up',
        description: 'Master bedroom 12,000 BTU inverter AC cooling slowly, chemical wash and R32 pressure check.',
        time: 'Today, 04:30 PM',
        amount: 'LKR 4,800.00',
        status: OrderStatus.accepted,
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      CustomerOrder(
        id: 'ORD-104',
        clientName: 'Kavinda Senanayake',
        clientPhone: '+94 70 882 1133',
        clientAddress: '102/3, Stanley Thilakarathne Mw, Nugegoda',
        serviceType: 'Ceiling Fan & LED Panel Installation',
        description: 'Install 2 KDK ceiling fans and 4 recessed LED downlights in living hall.',
        time: 'Tomorrow, 09:30 AM',
        amount: 'LKR 3,200.00',
        status: OrderStatus.pending,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      CustomerOrder(
        id: 'ORD-105',
        clientName: 'Sachini Jayawardena',
        clientPhone: '+94 76 112 4499',
        clientAddress: '15/A, Nawala Road, Rajagiriya',
        serviceType: 'Overhead Water Tank Ball Valve Servicing',
        description: 'Water tank overflowing onto roof slab. High-pressure brass float valve needs replacement.',
        time: 'Tomorrow, 11:30 AM',
        amount: 'LKR 2,800.00',
        status: OrderStatus.accepted,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      CustomerOrder(
        id: 'ORD-106',
        clientName: 'Anura Wijesinghe',
        clientPhone: '+94 76 223 9911',
        clientAddress: '24/1, Peradeniya Road, Kandy',
        serviceType: 'Elderly Vitals Care & Mobility Support',
        description: 'Home nursing visit for senior patient: blood pressure check, sugar profile, and walking aid.',
        time: 'In 2 days, 10:00 AM',
        amount: 'LKR 4,000.00',
        status: OrderStatus.accepted,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      CustomerOrder(
        id: 'ORD-107',
        clientName: 'Mahesh Dissanayake',
        clientPhone: '+94 72 991 3344',
        clientAddress: '78, Negombo Road, Kurunegala',
        serviceType: 'Solar Hybrid Inverter Inspection',
        description: 'Check error 09 DC bus overvoltage and replace solar DC surge protector breaker.',
        time: 'In 3 days, 02:00 PM',
        amount: 'LKR 6,500.00',
        status: OrderStatus.accepted,
        createdAt: now,
      ),
      CustomerOrder(
        id: 'ORD-108',
        clientName: 'Tharindu Alwis',
        clientPhone: '+94 75 778 2211',
        clientAddress: '62, Matara Road, Galle',
        serviceType: 'Teak Pantry Cupboard Alignment & Lock Fix',
        description: 'Repair 3 misaligned kitchen pantry drawers and install hydraulic soft-close hinges.',
        time: 'In 5 days, 09:30 AM',
        amount: 'LKR 5,000.00',
        status: OrderStatus.accepted,
        createdAt: now,
      ),

      // --- Completed Jobs ---
      CustomerOrder(
        id: 'ORD-098',
        clientName: 'Niluka Samarasinghe',
        clientPhone: '+94 77 889 0011',
        clientAddress: '33/2, Ward Place, Colombo 07',
        serviceType: 'Main Water Distribution Pipeline Overhaul',
        description: 'Replaced 1-inch PPR pipeline from ground sump to pressure pump with pressure testing.',
        time: 'Yesterday, 02:00 PM',
        amount: 'LKR 7,500.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(days: 1, hours: 8)),
        completedAt: now.subtract(const Duration(days: 1)),
        rating: 5.0,
        review: 'Exceptional workmanship! Arrived promptly in Colombo 07, very clean and professional.',
        completionNotes: 'High-grade PPR pipe installed with brass unions. Zero pressure loss observed.',
      ),
      CustomerOrder(
        id: 'ORD-095',
        clientName: 'Harsha Jayakody',
        clientPhone: '+94 71 556 7788',
        clientAddress: '50, Kandy Road, Gampaha',
        serviceType: 'Bathroom Plumbing & Mixer Tap Fitting',
        description: 'Hot/cold mixer tap replacement with concealed angle valves in guest bathroom.',
        time: '2 days ago, 03:00 PM',
        amount: 'LKR 3,800.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(days: 2, hours: 4)),
        completedAt: now.subtract(const Duration(days: 2)),
        rating: 4.9,
        review: 'Fixed our leaking mixer tap cleanly and tested under pump pressure. Highly recommended!',
        completionNotes: 'Installed ceramic disc mixer and certified leak-free warranty for 6 months.',
      ),
      CustomerOrder(
        id: 'ORD-091',
        clientName: 'Chandana Abeyrathne',
        clientPhone: '+94 78 443 1122',
        clientAddress: '14/B, Cotta Road, Borella',
        serviceType: 'Air Conditioner Coil Repair & Gas Refill',
        description: 'Outdoor unit condenser leak repaired with silver brazing and replenished 600g R410A.',
        time: '3 days ago, 11:00 AM',
        amount: 'LKR 8,500.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(days: 3, hours: 5)),
        completedAt: now.subtract(const Duration(days: 3)),
        rating: 5.0,
        review: 'The technician explained everything clearly. AC is cooling perfectly now!',
        completionNotes: 'High pressure nitrogen pressure tested at 250 psi. Running ampere balanced at 4.2A.',
      ),

      // --- Declined / Cancelled Jobs ---
      CustomerOrder(
        id: 'ORD-097',
        clientName: 'Sunil Jayatissa',
        clientPhone: '+94 76 667 8899',
        clientAddress: '112, High Level Road, Maharagama',
        serviceType: 'Industrial 3-Phase Transformer Maintenance',
        description: 'Industrial factory main high-voltage step-down transformer maintenance.',
        time: 'Yesterday, 09:00 AM',
        amount: 'LKR 25,000.00',
        status: OrderStatus.declined,
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        completedAt: now.subtract(const Duration(days: 1, hours: 1)),
        rejectionReason: 'Outside domestic service coverage; requires factory industrial HV certification.',
      ),
      CustomerOrder(
        id: 'ORD-093',
        clientName: 'Nadeeka Bandara',
        clientPhone: '+94 71 223 3445',
        clientAddress: '47, Lake Road, Kurunegala',
        serviceType: 'Gas Geyser Water Heater Repair',
        description: 'Central LP gas geyser burner ignition sparking failed.',
        time: '4 days ago, 01:30 PM',
        amount: 'LKR 3,500.00',
        status: OrderStatus.declined,
        createdAt: now.subtract(const Duration(days: 4, hours: 3)),
        completedAt: now.subtract(const Duration(days: 4, hours: 2)),
        rejectionReason: 'Provider schedule was fully booked during requested emergency slot.',
      ),
    ];
  }
}
