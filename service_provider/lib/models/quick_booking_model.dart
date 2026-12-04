import 'customer_order.dart';

enum QuickBookingStatus {
  pending,
  accepted,
  declined,
  timedOut,
}

class QuickBookingModel {
  final String id;
  final String customerName;
  final String customerPhone;
  final String address;
  final String category;
  final String serviceTitle;
  final String description;
  final String date;
  final String time;
  final double estimatedAmount;
  final double distanceKm;
  final DateTime createdAt;
  final int timeoutSeconds; // 300 seconds = 5 minutes total
  final int popupSeconds; // 60 seconds = 1 minute popup time
  QuickBookingStatus status;

  QuickBookingModel({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.address,
    required this.category,
    required this.serviceTitle,
    required this.description,
    required this.date,
    required this.time,
    required this.estimatedAmount,
    this.distanceKm = 1.8,
    DateTime? createdAt,
    this.timeoutSeconds = 300,
    this.popupSeconds = 60,
    this.status = QuickBookingStatus.pending,
  }) : createdAt = createdAt ?? DateTime.now();

  int get remainingSeconds {
    final elapsed = DateTime.now().difference(createdAt).inSeconds;
    final left = timeoutSeconds - elapsed;
    return left > 0 ? left : 0;
  }

  int get popupRemainingSeconds {
    final elapsed = DateTime.now().difference(createdAt).inSeconds;
    final left = popupSeconds - elapsed;
    return left > 0 ? left : 0;
  }

  bool get isPopupPhase => popupRemainingSeconds > 0 && isPending;
  bool get isTopBannerPhase => popupRemainingSeconds <= 0 && isPending;

  bool get isExpired => remainingSeconds <= 0;
  bool get isPending => status == QuickBookingStatus.pending && !isExpired;

  String get formattedTimeLeft {
    final rem = remainingSeconds;
    final mins = rem ~/ 60;
    final secs = rem % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String get formattedPopupTimeLeft {
    final rem = popupRemainingSeconds;
    final secs = rem % 60;
    return '00:${secs.toString().padLeft(2, '0')}';
  }

  CustomerOrder toCustomerOrder({bool isEnRoute = false}) {
    return CustomerOrder(
      id: id,
      clientName: customerName,
      clientPhone: customerPhone,
      clientAddress: address,
      serviceType: '$category • $serviceTitle',
      description: description,
      time: '$date ($time)',
      amount: 'LKR ${estimatedAmount.toStringAsFixed(2)}',
      status: OrderStatus.accepted,
      isImmediate: true,
      isEnRoute: isEnRoute,
      enRouteAt: isEnRoute ? DateTime.now() : null,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'address': address,
        'category': category,
        'serviceTitle': serviceTitle,
        'description': description,
        'date': date,
        'time': time,
        'estimatedAmount': estimatedAmount,
        'distanceKm': distanceKm,
        'createdAt': createdAt.toIso8601String(),
        'timeoutSeconds': timeoutSeconds,
        'status': status.name,
      };

  factory QuickBookingModel.fromJson(Map<String, dynamic> json) {
    return QuickBookingModel(
      id: (json['id'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      customerPhone: (json['customerPhone'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      category: (json['category'] ?? 'Plumbing').toString(),
      serviceTitle: (json['serviceTitle'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      date: (json['date'] ?? 'Today').toString(),
      time: (json['time'] ?? 'Immediate').toString(),
      estimatedAmount: double.tryParse((json['estimatedAmount'] ?? 4500).toString()) ?? 4500.0,
      distanceKm: double.tryParse((json['distanceKm'] ?? 1.8).toString()) ?? 1.8,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      timeoutSeconds: int.tryParse((json['timeoutSeconds'] ?? 300).toString()) ?? 300,
      status: _statusFromString((json['status'] ?? 'pending').toString()),
    );
  }

  static QuickBookingStatus _statusFromString(String val) {
    switch (val.toLowerCase()) {
      case 'accepted':
        return QuickBookingStatus.accepted;
      case 'declined':
        return QuickBookingStatus.declined;
      case 'timedout':
        return QuickBookingStatus.timedOut;
      case 'pending':
      default:
        return QuickBookingStatus.pending;
    }
  }
}
