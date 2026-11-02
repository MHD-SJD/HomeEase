enum OrderStatus {
  pending,
  accepted,
  inProgress,
  completed,
  declined,
}

extension OrderStatusExtension on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending Request';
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
      case 'accepted':
        return OrderStatus.accepted;
      case 'inprogress':
      case 'in_progress':
        return OrderStatus.inProgress;
      case 'completed':
        return OrderStatus.completed;
      case 'declined':
      case 'rejected':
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
  final String description;
  final String time;
  String amount;
  OrderStatus status;
  final DateTime createdAt;
  final DateTime? completedAt;
  final String? rejectionReason;
  final double? rating;
  final String? review;
  final String? completionNotes;
  final bool isImmediate;

  CustomerOrder({
    required this.id,
    required this.clientName,
    required this.clientPhone,
    required this.clientAddress,
    required this.serviceType,
    required this.description,
    required this.time,
    required this.amount,
    this.status = OrderStatus.pending,
    this.isImmediate = false,
    DateTime? createdAt,
    this.completedAt,
    this.rejectionReason,
    this.rating,
    this.review,
    this.completionNotes,
  }) : createdAt = createdAt ?? DateTime.now();

  double get numericAmount {
    final cleaned = amount.replaceAll(RegExp(r'[^0-9.]'), '');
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
    final now = DateTime.now();
    final lower = time.toLowerCase();
    if (lower.contains('today')) {
      return DateTime(now.year, now.month, now.day);
    }
    if (lower.contains('tomorrow')) {
      return DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    }
    if (lower.contains('yesterday')) {
      return DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
    }
    final inDaysMatch = RegExp(r'in\s+(\d+)\s+days?').firstMatch(lower);
    if (inDaysMatch != null) {
      final days = int.tryParse(inDaysMatch.group(1)!) ?? 0;
      return DateTime(now.year, now.month, now.day).add(Duration(days: days));
    }
    final daysAgoMatch = RegExp(r'(\d+)\s+days?\s+ago').firstMatch(lower);
    if (daysAgoMatch != null) {
      final days = int.tryParse(daysAgoMatch.group(1)!) ?? 0;
      return DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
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
    final rawAmount = json['amount'] ?? json['fee'] ?? 0;
    final formattedAmount = rawAmount is num
        ? '\$${rawAmount.toStringAsFixed(2)}'
        : rawAmount.toString().startsWith('\$')
            ? rawAmount.toString()
            : '\$$rawAmount';

    return CustomerOrder(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      clientName: (json['clientName'] ?? json['client_name'] ?? '').toString(),
      clientPhone:
          (json['clientPhone'] ?? json['client_phone'] ?? '').toString(),
      clientAddress:
          (json['clientAddress'] ?? json['client_address'] ?? '').toString(),
      serviceType:
          (json['serviceType'] ?? json['service_type'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      time: (json['time'] ?? json['scheduledTime'] ?? '').toString(),
      amount: formattedAmount,
      status: OrderStatusExtension.fromApiValue(json['status']?.toString()),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
      rejectionReason:
          (json['rejectionReason'] ?? json['rejection_reason'])?.toString(),
      rating: json['rating'] != null
          ? double.tryParse(json['rating'].toString())
          : null,
      review: json['review']?.toString(),
      completionNotes:
          (json['completionNotes'] ?? json['completion_notes'])?.toString(),
      isImmediate: json['isImmediate'] == true ||
          json['is_immediate'] == true ||
          (json['description'] ?? '').toString().toLowerCase().contains('urgent') ||
          (json['time'] ?? '').toString().toLowerCase().contains('urgent'),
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
      'description': description,
      'time': time,
      'amount': numericAmount,
      'formattedAmount': amount,
      'status': status.toApiValue(),
      'isImmediate': isImmediate,
      'createdAt': createdAt.toIso8601String(),
      if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (rating != null) 'rating': rating,
      if (review != null) 'review': review,
      if (completionNotes != null) 'completionNotes': completionNotes,
    };
  }

  static List<CustomerOrder> getInitialOrders() {
    final now = DateTime.now();

    return [
      CustomerOrder(
        id: 'ORD-101',
        clientName: 'Sarah Jenkins',
        clientPhone: '+1 (555) 234-5678',
        clientAddress: '42 Maple Street, Downtown',
        serviceType: 'Electrical Repair & Inspection',
        description:
            'Main circuit breaker trips frequently when high-power appliances are turned on. Needs urgent inspection.',
        time: 'Today, 10:30 AM (Urgent)',
        amount: '\$85.00',
        status: OrderStatus.pending,
        isImmediate: true,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      CustomerOrder(
        id: 'ORD-102',
        clientName: 'David Miller',
        clientPhone: '+1 (555) 345-6789',
        clientAddress: '15 Ocean Drive, Suite 4B',
        serviceType: 'Pipe Leak Inspection',
        description:
            'Under-sink pipe leak in the kitchen causing water pooling on the wooden cabinet floor.',
        time: 'Today, 02:00 PM (Urgent)',
        amount: '\$120.00',
        status: OrderStatus.pending,
        isImmediate: true,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      CustomerOrder(
        id: 'ORD-103',
        clientName: 'Emily Watson',
        clientPhone: '+1 (555) 456-7890',
        clientAddress: '88 Rosewood Lane',
        serviceType: 'AC Maintenance & Gas Refill',
        description:
            'Living room AC unit is blowing ambient air and making a low humming noise.',
        time: 'Today, 04:30 PM',
        amount: '\$95.00',
        status: OrderStatus.accepted,
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      CustomerOrder(
        id: 'ORD-104',
        clientName: 'Michael Brown',
        clientPhone: '+1 (555) 567-8901',
        clientAddress: '12 West Avenue',
        serviceType: 'Ceiling Fan Installation',
        description:
            'Need to replace an existing light fixture with a newly purchased smart ceiling fan.',
        time: 'Tomorrow, 09:00 AM',
        amount: '\$65.00',
        status: OrderStatus.pending,
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
      CustomerOrder(
        id: 'ORD-105',
        clientName: 'Jessica Taylor',
        clientPhone: '+1 (555) 678-9012',
        clientAddress: '74 Greenfield Blvd',
        serviceType: 'Water Heater Troubleshooting',
        description:
            'Water heater not heating properly, hot water only lasts for 2-3 minutes.',
        time: 'Tomorrow, 11:30 AM',
        amount: '\$110.00',
        status: OrderStatus.accepted,
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
      CustomerOrder(
        id: 'ORD-106',
        clientName: 'Liam Harrison',
        clientPhone: '+1 (555) 765-4321',
        clientAddress: '28 Birchwood Avenue',
        serviceType: 'Kitchen Sink & Garbage Disposal Repair',
        description:
            'Disposal motor making grinding sounds and water draining slowly.',
        time: 'In 2 days, 10:00 AM',
        amount: '\$90.00',
        status: OrderStatus.accepted,
        createdAt: now,
      ),
      CustomerOrder(
        id: 'ORD-107',
        clientName: 'Chloe Bennett',
        clientPhone: '+1 (555) 876-5432',
        clientAddress: '91 Grand Central Parkway',
        serviceType: 'Solar Inverter Inspection & Wiring',
        description:
            'Check string inverter error 403 and replace DC fuse breaker.',
        time: 'In 3 days, 02:30 PM',
        amount: '\$160.00',
        status: OrderStatus.accepted,
        createdAt: now,
      ),
      CustomerOrder(
        id: 'ORD-108',
        clientName: 'Ethan Wright',
        clientPhone: '+1 (555) 987-6543',
        clientAddress: '14 Magnolia Crescent',
        serviceType: 'Central AC Duct Cleaning & Sanitization',
        description:
            'Bi-annual ventilation duct cleaning and air filter swap.',
        time: 'In 5 days, 09:30 AM',
        amount: '\$140.00',
        status: OrderStatus.accepted,
        createdAt: now,
      ),
      CustomerOrder(
        id: 'ORD-109',
        clientName: 'Sophia Martinez',
        clientPhone: '+1 (555) 432-1098',
        clientAddress: '63 Oakridge Valley',
        serviceType: 'Smart Home Security Camera Setup',
        description:
            'Mount and wire 4 exterior PoE security cameras with NVR recorder.',
        time: 'In 7 days, 01:00 PM',
        amount: '\$220.00',
        status: OrderStatus.accepted,
        createdAt: now,
      ),
      CustomerOrder(
        id: 'ORD-110',
        clientName: 'Benjamin Clark',
        clientPhone: '+1 (555) 543-2109',
        clientAddress: '37 Willow Creek Road',
        serviceType: 'Bathroom Exhaust Fan Replacement',
        description:
            'Upgrade noisy bathroom fan to silent high-CFM humidity sensing unit.',
        time: 'In 10 days, 11:00 AM',
        amount: '\$95.00',
        status: OrderStatus.accepted,
        createdAt: now,
      ),
      CustomerOrder(
        id: 'ORD-111',
        clientName: 'Hannah Lee',
        clientPhone: '+1 (555) 654-3210',
        clientAddress: '82 Sunset Hills Drive',
        serviceType: 'Main Water Pressure Regulator Valve',
        description:
            'Replace noisy pressure reducer valve causing pipe hammering.',
        time: 'In 12 days, 03:00 PM',
        amount: '\$175.00',
        status: OrderStatus.accepted,
        createdAt: now,
      ),
      // --- Completed Jobs ---
      CustomerOrder(
        id: 'ORD-098',
        clientName: 'Robert Johnson',
        clientPhone: '+1 (555) 890-1234',
        clientAddress: '104 Sunset Boulevard, Apt 3',
        serviceType: 'Kitchen Distribution Board Upgrade',
        description:
            'Installed 32A residual current breaker and rewired stove circuitry.',
        time: 'Today, 01:15 PM',
        amount: '\$180.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(hours: 8)),
        completedAt: now.subtract(const Duration(hours: 3)),
        rating: 5.0,
        review:
            'Fantastic service! Arrived right on time and fixed our tripping issue cleanly.',
        completionNotes:
            'Replaced faulty circuit breaker and tested voltage balance across phases.',
      ),
      CustomerOrder(
        id: 'ORD-095',
        clientName: 'Samantha Green',
        clientPhone: '+1 (555) 321-7654',
        clientAddress: '23 Pine Crest Avenue',
        serviceType: 'Bathroom Plumbing & Tap Fitting',
        description:
            'Dual mixer tap replacement and pressure relief valve servicing.',
        time: 'Yesterday, 03:00 PM',
        amount: '\$145.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(days: 1, hours: 4)),
        completedAt: now.subtract(const Duration(days: 1)),
        rating: 4.8,
        review: 'Very professional plumber. No mess left behind.',
        completionNotes:
            'Installed new Grohe mixer cartridge and tested for leaks under high pressure.',
      ),
      CustomerOrder(
        id: 'ORD-091',
        clientName: 'Jonathan Davis',
        clientPhone: '+1 (555) 654-9870',
        clientAddress: '55 Victoria Way, Block B',
        serviceType: 'Inverter Air Conditioner Servicing',
        description:
            'Full chemical coil cleaning, fan motor lubrication, and R410A gas top-up.',
        time: '3 days ago, 11:00 AM',
        amount: '\$210.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(days: 3, hours: 5)),
        completedAt: now.subtract(const Duration(days: 3)),
        rating: 5.0,
        review: 'AC is freezing cold now. Great work and clear explanation.',
        completionNotes:
            'Performed chemical coil wash and replenished 450g R410A refrigerant.',
      ),
      CustomerOrder(
        id: 'ORD-088',
        clientName: 'Amanda Clarke',
        clientPhone: '+1 (555) 432-8765',
        clientAddress: '78 Palm Grove Terrace',
        serviceType: 'LED Recessed Downlights Installation',
        description:
            'Installed 8 dimmable warm-white recessed spotlights with smart switch.',
        time: '5 days ago, 02:30 PM',
        amount: '\$160.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(days: 5, hours: 3)),
        completedAt: now.subtract(const Duration(days: 5)),
        rating: 4.9,
        review: 'Super clean wiring job. Very happy with the ambiance.',
        completionNotes:
            'Drilled 75mm ceiling holes, routed fire-rated cables and paired with WiFi switch.',
      ),
      CustomerOrder(
        id: 'ORD-082',
        clientName: 'Daniel Evans',
        clientPhone: '+1 (555) 789-2345',
        clientAddress: '19 Harbor Point Marina',
        serviceType: 'Water Pump Capacitor Replacement',
        description: 'Submersible water pump motor hummed without rotating.',
        time: 'Last Week, 10:00 AM',
        amount: '\$135.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(days: 8)),
        completedAt: now.subtract(const Duration(days: 8)),
        rating: 4.7,
        review: 'Quick diagnosis and got our water running within an hour.',
        completionNotes:
            'Swapped blown 25uF run capacitor with heavy-duty aluminum casing unit.',
      ),
      CustomerOrder(
        id: 'ORD-076',
        clientName: 'Olivia Martinez',
        clientPhone: '+1 (555) 876-5432',
        clientAddress: '64 Hillcrest Road',
        serviceType: 'EV Charger 32A Dedicated Line',
        description:
            'Installed 7.4kW Wallbox Level 2 electric vehicle home charger.',
        time: '2 weeks ago, 09:30 AM',
        amount: '\$350.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(days: 14)),
        completedAt: now.subtract(const Duration(days: 14)),
        rating: 5.0,
        review: 'Top tier electrician. Certified installation done seamlessly.',
        completionNotes:
            'Pulled 6mm² armored cable with dedicated 40A Type-B RCBO in main DB.',
      ),
      CustomerOrder(
        id: 'ORD-069',
        clientName: 'Christopher Lee',
        clientPhone: '+1 (555) 234-9876',
        clientAddress: '31 Beacon Hill Court',
        serviceType: 'Emergency Sump Pump Drainage',
        description:
            'Basement sump pump stopped functioning during heavy rainstorm.',
        time: 'Last Month, 04:00 PM',
        amount: '\$195.00',
        status: OrderStatus.completed,
        createdAt: now.subtract(const Duration(days: 28)),
        completedAt: now.subtract(const Duration(days: 28)),
        rating: 4.8,
        review: 'Saved our basement from flooding on a Sunday evening!',
        completionNotes:
            'Unclogged impeller intake chamber and calibrated float switch trigger point.',
      ),
      // --- Declined / Rejected Jobs ---
      CustomerOrder(
        id: 'ORD-097',
        clientName: 'Brandon Walsh',
        clientPhone: '+1 (555) 765-4321',
        clientAddress: '112 Farview Heights (Out of Zone)',
        serviceType: 'High-Voltage Transformer Rewiring',
        description:
            'Industrial 3-phase high voltage transformer inspection and rewiring.',
        time: 'Yesterday, 09:00 AM',
        amount: '\$320.00',
        status: OrderStatus.declined,
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        completedAt: now.subtract(const Duration(days: 1, hours: 1)),
        rejectionReason:
            'Outside service coverage area and requires industrial HV certification.',
      ),
      CustomerOrder(
        id: 'ORD-093',
        clientName: 'Rachel Adams',
        clientPhone: '+1 (555) 543-2109',
        clientAddress: '47 Orchard Park Street',
        serviceType: 'Gas Boiler Burner Replacement',
        description:
            'Central gas boiler pilot light goes out with burner ignition failure.',
        time: '4 days ago, 01:30 PM',
        amount: '\$175.00',
        status: OrderStatus.declined,
        createdAt: now.subtract(const Duration(days: 4, hours: 3)),
        completedAt: now.subtract(const Duration(days: 4, hours: 2)),
        rejectionReason:
            'Provider schedule fully booked on requested emergency time slot.',
      ),
      CustomerOrder(
        id: 'ORD-085',
        clientName: 'Kevin Scott',
        clientPhone: '+1 (555) 987-1230',
        clientAddress: '90 Riverside Drive',
        serviceType: 'Solar Inverter System Repair',
        description:
            'Micro-inverter grid tie reporting communication error 102.',
        time: '10 days ago, 03:00 PM',
        amount: '\$240.00',
        status: OrderStatus.declined,
        createdAt: now.subtract(const Duration(days: 10)),
        completedAt: now.subtract(const Duration(days: 10)),
        rejectionReason:
            'Required proprietary brand replacement parts not currently in stock.',
      ),
      CustomerOrder(
        id: 'ORD-071',
        clientName: 'Melissa Wright',
        clientPhone: '+1 (555) 678-4321',
        clientAddress: '14 Elmwood Close',
        serviceType: 'Drain Mainline Excavation',
        description:
            'Tree root penetration requiring trench excavator machinery.',
        time: 'Last Month, 11:00 AM',
        amount: '\$450.00',
        status: OrderStatus.declined,
        createdAt: now.subtract(const Duration(days: 25)),
        completedAt: now.subtract(const Duration(days: 25)),
        rejectionReason:
            'Requires heavy excavation machinery outside service provider capacity.',
      ),
    ];
  }
}
