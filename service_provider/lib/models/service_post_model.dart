class ServicePostModel {
  final String id;
  String title;
  String category;
  double price;
  String pricingType; // 'Fixed', 'Starting At', 'Hourly'
  String estimatedDuration;
  String description;
  List<String> inclusions;
  int warrantyMonths;
  bool isActive;
  List<String> sampleImages;
  DateTime createdAt;

  ServicePostModel({
    required this.id,
    required this.title,
    required this.category,
    required this.price,
    this.pricingType = 'Starting At',
    this.estimatedDuration = '1 - 2 Hours',
    required this.description,
    List<String>? inclusions,
    this.warrantyMonths = 3,
    this.isActive = true,
    List<String>? sampleImages,
    DateTime? createdAt,
  })  : inclusions = inclusions ?? [],
        sampleImages = sampleImages ?? [],
        createdAt = createdAt ?? DateTime.now();

  factory ServicePostModel.fromJson(Map<String, dynamic> json) {
    return ServicePostModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      price: double.tryParse((json['price'] ?? 0).toString()) ?? 0.0,
      pricingType: (json['pricingType'] ?? 'Starting At').toString(),
      estimatedDuration: (json['estimatedDuration'] ?? '1 - 2 Hours').toString(),
      description: (json['description'] ?? '').toString(),
      inclusions: json['inclusions'] is List
          ? List<String>.from((json['inclusions'] as List).map((e) => e.toString()))
          : [],
      warrantyMonths: int.tryParse((json['warrantyMonths'] ?? 3).toString()) ?? 3,
      isActive: json['isActive'] != false,
      sampleImages: json['sampleImages'] is List
          ? List<String>.from((json['sampleImages'] as List).map((e) => e.toString()))
          : [],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'price': price,
      'pricingType': pricingType,
      'estimatedDuration': estimatedDuration,
      'description': description,
      'inclusions': inclusions,
      'warrantyMonths': warrantyMonths,
      'isActive': isActive,
      'sampleImages': sampleImages,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  static List<ServicePostModel> getInitialServices() {
    return [
      ServicePostModel(
        id: 'POST-001',
        title: 'Complete Bathroom Plumbing & Leak Repair',
        category: 'Plumbing',
        price: 85.0,
        pricingType: 'Starting At',
        estimatedDuration: '2 - 3 Hours',
        description:
            'Professional end-to-end bathroom diagnosis, mixer tap fixing, PVC mainline leak fixing, and water pressure balancing with heavy-duty brass fixtures.',
        inclusions: [
          'High-pressure leak testing',
          'Free gasket replacement',
          'Drain clog clearing',
          '90-day HomeEase Guarantee'
        ],
        warrantyMonths: 3,
        isActive: true,
        sampleImages: ['Bathroom_Drain.jpg', 'Tap_Fitting.jpg'],
      ),
      ServicePostModel(
        id: 'POST-002',
        title: 'Circuit Breaker Upgrade & Short Circuit Troubleshooting',
        category: 'Electrical Repairs',
        price: 120.0,
        pricingType: 'Fixed',
        estimatedDuration: '1 - 2 Hours',
        description:
            'Rapid diagnosis of frequent tripping, residual current leakage, and 32A distribution board fuse upgrades with safety compliant cabling.',
        inclusions: [
          'Voltage & phase balance check',
          'Earthing resistance test',
          'Flame-retardant isolator fitting',
          '6 Months Electrical Warranty'
        ],
        warrantyMonths: 6,
        isActive: true,
        sampleImages: ['Breaker_Box.jpg'],
      ),
      ServicePostModel(
        id: 'POST-003',
        title: 'Emergency Water Pump Motor Servicing',
        category: 'Plumbing',
        price: 95.0,
        pricingType: 'Starting At',
        estimatedDuration: '2 Hours',
        description:
            'Submersible pump motor inspection, capacitor swaps, impeller de-clogging, and automatic float switch calibration.',
        inclusions: [
          'Run capacitor test',
          'Impeller cleanout',
          'Float switch alignment'
        ],
        warrantyMonths: 3,
        isActive: false, // Currently paused
        sampleImages: ['Water_Pump.jpg'],
      ),
    ];
  }
}

