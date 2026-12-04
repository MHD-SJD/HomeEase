class QuotationModel {
  final String orderId;
  final double laborCost;
  final double materialsCost;
  final int estimatedHours;
  final String notes;
  final DateTime createdAt;

  QuotationModel({
    required this.orderId,
    required this.laborCost,
    required this.materialsCost,
    required this.estimatedHours,
    required this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get totalAmount => laborCost + materialsCost;

  factory QuotationModel.fromJson(Map<String, dynamic> json) {
    return QuotationModel(
      orderId: (json['orderId'] ?? '').toString(),
      laborCost: double.tryParse((json['laborCost'] ?? 0).toString()) ?? 0.0,
      materialsCost:
          double.tryParse((json['materialsCost'] ?? 0).toString()) ?? 0.0,
      estimatedHours:
          int.tryParse((json['estimatedHours'] ?? 1).toString()) ?? 1,
      notes: (json['notes'] ?? '').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'laborCost': laborCost,
      'materialsCost': materialsCost,
      'estimatedHours': estimatedHours,
      'totalAmount': totalAmount,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class WarrantyModel {
  final String id;
  final String orderId;
  final String clientName;
  final String serviceType;
  final int warrantyDurationMonths;
  final List<String> partsReplaced;
  final List<String> coveredTasks;
  final String terms;
  final DateTime issuedDate;
  final DateTime expiryDate;

  WarrantyModel({
    required this.id,
    required this.orderId,
    required this.clientName,
    required this.serviceType,
    required this.warrantyDurationMonths,
    required this.partsReplaced,
    this.coveredTasks = const [],
    required this.terms,
    required this.issuedDate,
    required this.expiryDate,
  });

  String get durationLabel {
    if (warrantyDurationMonths >= 12 && warrantyDurationMonths % 12 == 0) {
      final years = warrantyDurationMonths ~/ 12;
      return '$years Year${years > 1 ? 's' : ''}';
    }
    return '$warrantyDurationMonths Month${warrantyDurationMonths > 1 ? 's' : ''}';
  }

  factory WarrantyModel.create({
    required String orderId,
    required String clientName,
    required String serviceType,
    required int warrantyDurationMonths,
    required List<String> partsReplaced,
    List<String> coveredTasks = const [],
    required String terms,
    DateTime? issuedDate,
  }) {
    final now = issuedDate ?? DateTime.now();
    final expiry = DateTime(
      now.year,
      now.month + warrantyDurationMonths,
      now.day,
    );
    final id = 'WAR-${now.millisecondsSinceEpoch.toString().substring(7)}';
    return WarrantyModel(
      id: id,
      orderId: orderId,
      clientName: clientName,
      serviceType: serviceType,
      warrantyDurationMonths: warrantyDurationMonths,
      partsReplaced: partsReplaced,
      coveredTasks: coveredTasks,
      terms: terms,
      issuedDate: now,
      expiryDate: expiry,
    );
  }

  factory WarrantyModel.fromJson(Map<String, dynamic> json) {
    return WarrantyModel(
      id: (json['id'] ?? '').toString(),
      orderId: (json['orderId'] ?? '').toString(),
      clientName: (json['clientName'] ?? '').toString(),
      serviceType: (json['serviceType'] ?? '').toString(),
      warrantyDurationMonths:
          int.tryParse((json['warrantyDurationMonths'] ?? 3).toString()) ?? 3,
      partsReplaced: json['partsReplaced'] is List
          ? List<String>.from(
              (json['partsReplaced'] as List).map((e) => e.toString()),
            )
          : [],
      coveredTasks: json['coveredTasks'] is List
          ? List<String>.from(
              (json['coveredTasks'] as List).map((e) => e.toString()),
            )
          : [],
      terms: (json['terms'] ?? '').toString(),
      issuedDate: json['issuedDate'] != null
          ? DateTime.tryParse(json['issuedDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      expiryDate: json['expiryDate'] != null
          ? DateTime.tryParse(json['expiryDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'clientName': clientName,
      'serviceType': serviceType,
      'warrantyDurationMonths': warrantyDurationMonths,
      'partsReplaced': partsReplaced,
      'coveredTasks': coveredTasks,
      'terms': terms,
      'issuedDate': issuedDate.toIso8601String(),
      'expiryDate': expiryDate.toIso8601String(),
    };
  }
}

class InvoiceItem {
  String name;
  double price;
  int quantity;

  InvoiceItem({required this.name, required this.price, this.quantity = 1});

  double get total => price * quantity;

  Map<String, dynamic> toJson() => {
    'name': name,
    'price': price,
    'quantity': quantity,
    'total': total,
  };

  factory InvoiceItem.fromJson(Map<String, dynamic> json) => InvoiceItem(
    name: (json['name'] ?? '').toString(),
    price: double.tryParse((json['price'] ?? 0).toString()) ?? 0.0,
    quantity: int.tryParse((json['quantity'] ?? 1).toString()) ?? 1,
  );
}

class InvoiceModel {
  final String invoiceNumber;
  final String orderId;
  final String clientName;
  final String serviceType;
  final double baseEstimatePrice;
  final double additionalLaborCost;
  final String additionalCostReason;
  final List<InvoiceItem> partsItems;
  final String warrantyId;
  final String warrantyDuration;
  String paymentMethod;
  bool isPaid;
  DateTime? paidAt;
  final String notes;
  final DateTime createdAt;

  InvoiceModel({
    required this.invoiceNumber,
    required this.orderId,
    required this.clientName,
    required this.serviceType,
    required this.baseEstimatePrice,
    this.additionalLaborCost = 0.0,
    this.additionalCostReason = '',
    required this.partsItems,
    this.warrantyId = '',
    this.warrantyDuration = '',
    this.paymentMethod = 'Cash Payment',
    this.isPaid = false,
    this.paidAt,
    this.notes = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get partsTotal =>
      partsItems.fold(0.0, (sum, item) => sum + item.total);
  double get grandTotal => baseEstimatePrice + additionalLaborCost + partsTotal;

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    return InvoiceModel(
      invoiceNumber: (json['invoiceNumber'] ?? '').toString(),
      orderId: (json['orderId'] ?? '').toString(),
      clientName: (json['clientName'] ?? '').toString(),
      serviceType: (json['serviceType'] ?? '').toString(),
      baseEstimatePrice:
          double.tryParse((json['baseEstimatePrice'] ?? 0).toString()) ?? 0.0,
      additionalLaborCost:
          double.tryParse((json['additionalLaborCost'] ?? 0).toString()) ?? 0.0,
      additionalCostReason: (json['additionalCostReason'] ?? '').toString(),
      partsItems: json['partsItems'] is List
          ? (json['partsItems'] as List)
                .map((i) => InvoiceItem.fromJson(i as Map<String, dynamic>))
                .toList()
          : [],
      warrantyId: (json['warrantyId'] ?? '').toString(),
      warrantyDuration: (json['warrantyDuration'] ?? '').toString(),
      paymentMethod: (json['paymentMethod'] ?? 'In-App Online Payment')
          .toString(),
      isPaid: json['isPaid'] == true,
      paidAt: DateTime.tryParse('${json['paidAt'] ?? ''}'),
      notes: (json['notes'] ?? '').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'invoiceNumber': invoiceNumber,
      'orderId': orderId,
      'clientName': clientName,
      'serviceType': serviceType,
      'baseEstimatePrice': baseEstimatePrice,
      'additionalLaborCost': additionalLaborCost,
      'additionalCostReason': additionalCostReason,
      'partsItems': partsItems.map((e) => e.toJson()).toList(),
      'partsTotal': partsTotal,
      'grandTotal': grandTotal,
      'warrantyId': warrantyId,
      'warrantyDuration': warrantyDuration,
      'paymentMethod': paymentMethod,
      'isPaid': isPaid,
      'paidAt': paidAt?.toIso8601String(),
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
