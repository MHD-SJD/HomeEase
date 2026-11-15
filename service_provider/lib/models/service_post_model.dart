class ServicePostModel {
  final String id;
  String title;
  String category;
  String providerName;
  String serviceArea;
  int completedServicesCount;
  String yearsOfExperience;
  double price;
  String pricingType; // 'Starting At', 'Fixed Price', 'Hourly Rate'
  String estimatedDuration;
  String description;
  List<String> inclusions;
  List<String> serviceProofs;
  double rating;
  int reviewCount;
  List<String> recentReviews;
  int warrantyMonths;
  bool isActive;
  List<String> sampleImages;
  DateTime createdAt;

  ServicePostModel({
    required this.id,
    required this.title,
    required this.category,
    this.providerName = 'Dilan Sandaruwan',
    this.serviceArea = 'Colombo & Greater Western Province',
    this.completedServicesCount = 35,
    this.yearsOfExperience = '5+ Years',
    required this.price,
    this.pricingType = 'Starting At',
    this.estimatedDuration = '1 - 2 Hours',
    required this.description,
    List<String>? inclusions,
    List<String>? serviceProofs,
    this.rating = 4.9,
    this.reviewCount = 28,
    List<String>? recentReviews,
    this.warrantyMonths = 3,
    this.isActive = true,
    List<String>? sampleImages,
    DateTime? createdAt,
  })  : inclusions = inclusions ?? [],
        serviceProofs = serviceProofs ?? [],
        recentReviews = recentReviews ?? [],
        sampleImages = sampleImages ?? [],
        createdAt = createdAt ?? DateTime.now();

  String get formattedPrice {
    final formatted = price.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return 'Rs. $formatted';
  }

  factory ServicePostModel.fromJson(Map<String, dynamic> json) {
    return ServicePostModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      providerName: (json['providerName'] ?? 'Dilan Sandaruwan').toString(),
      serviceArea: (json['serviceArea'] ?? 'Colombo & Suburbs').toString(),
      completedServicesCount:
          int.tryParse((json['completedServicesCount'] ?? 25).toString()) ?? 25,
      yearsOfExperience:
          (json['yearsOfExperience'] ?? '4+ Years').toString(),
      price: double.tryParse((json['price'] ?? 0).toString()) ?? 0.0,
      pricingType: (json['pricingType'] ?? 'Starting At').toString(),
      estimatedDuration:
          (json['estimatedDuration'] ?? '1 - 2 Hours').toString(),
      description: (json['description'] ?? '').toString(),
      inclusions: json['inclusions'] is List
          ? List<String>.from(
              (json['inclusions'] as List).map((e) => e.toString()),
            )
          : [],
      serviceProofs: json['serviceProofs'] is List
          ? List<String>.from(
              (json['serviceProofs'] as List).map((e) => e.toString()),
            )
          : [],
      rating: double.tryParse((json['rating'] ?? 4.9).toString()) ?? 4.9,
      reviewCount:
          int.tryParse((json['reviewCount'] ?? 15).toString()) ?? 15,
      recentReviews: json['recentReviews'] is List
          ? List<String>.from(
              (json['recentReviews'] as List).map((e) => e.toString()),
            )
          : [],
      warrantyMonths:
          int.tryParse((json['warrantyMonths'] ?? 3).toString()) ?? 3,
      isActive: json['isActive'] != false,
      sampleImages: json['sampleImages'] is List
          ? List<String>.from(
              (json['sampleImages'] as List).map((e) => e.toString()),
            )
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
      'providerName': providerName,
      'serviceArea': serviceArea,
      'completedServicesCount': completedServicesCount,
      'yearsOfExperience': yearsOfExperience,
      'price': price,
      'pricingType': pricingType,
      'estimatedDuration': estimatedDuration,
      'description': description,
      'inclusions': inclusions,
      'serviceProofs': serviceProofs,
      'rating': rating,
      'reviewCount': reviewCount,
      'recentReviews': recentReviews,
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
        providerName: 'Dilan Sandaruwan',
        serviceArea: 'Colombo 01-15, Dehiwala & Mount Lavinia',
        completedServicesCount: 84,
        yearsOfExperience: '6+ Years',
        price: 4500.0,
        pricingType: 'Starting At',
        estimatedDuration: '2 - 3 Hours',
        description:
            'Professional end-to-end bathroom diagnosis, mixer tap fixing, PVC mainline leak repair, and water pressure balancing with heavy-duty brass fixtures. Emergency same-day visits available.',
        inclusions: [
          'High-pressure leak testing',
          'Free washer & gasket replacement',
          'Drain clog clearing with drain auger',
          '90-Day HomeEase Guarantee'
        ],
        serviceProofs: [
          'NVQ Level 4 Certified Plumber',
          'National Water Supply & Drainage Board Registered',
          '80+ Verified 5-Star Reviews'
        ],
        rating: 4.9,
        reviewCount: 42,
        recentReviews: [
          'Fixed a hidden pipe leak in under 45 mins. Very neat job and polite technician! - Samantha P., Colombo 05',
          'Fair price and came right on time. Highly recommended! - Ruwan Silva, Dehiwala'
        ],
        warrantyMonths: 3,
        isActive: true,
        sampleImages: ['Bathroom_Drain.jpg', 'Tap_Fitting.jpg'],
      ),
      ServicePostModel(
        id: 'POST-002',
        title: 'Circuit Breaker Upgrade & Short Circuit Troubleshooting',
        category: 'Electrical Repairs',
        providerName: 'Dilan Sandaruwan',
        serviceArea: 'Colombo, Gampaha & Suburbs',
        completedServicesCount: 112,
        yearsOfExperience: '7+ Years',
        price: 6500.0,
        pricingType: 'Starting At',
        estimatedDuration: '1 - 2 Hours',
        description:
            'Rapid diagnosis of frequent tripping, residual current leakage (RCCB), and 32A/63A distribution board fuse upgrades with safety-compliant flame retardant cabling.',
        inclusions: [
          'Voltage & 3-phase balance check',
          'Earthing resistance test',
          'Flame-retardant isolator fitting',
          '6 Months Electrical Safety Warranty'
        ],
        serviceProofs: [
          'CEB / LECO Registered Wireman',
          'Certified Industrial Electrician (City & Guilds)',
          '100+ DB Upgrades Completed'
        ],
        rating: 5.0,
        reviewCount: 56,
        recentReviews: [
          'Saved our house from a dangerous burnt main switch wire. Very professional. - Nimal Fernando, Nugegoda',
          'Prompt and very clean work. Even replaced a faulty breaker with genuine parts. - Dr. Jayawardena, Battaramulla'
        ],
        warrantyMonths: 6,
        isActive: true,
        sampleImages: ['Breaker_Box.jpg'],
      ),
      ServicePostModel(
        id: 'POST-003',
        title: 'Emergency Water Pump Motor Servicing & Rewinding',
        category: 'Plumbing',
        providerName: 'Dilan Sandaruwan',
        serviceArea: 'Colombo, Kalutara & Gampaha',
        completedServicesCount: 46,
        yearsOfExperience: '5+ Years',
        price: 5200.0,
        pricingType: 'Starting At',
        estimatedDuration: '2 Hours',
        description:
            'Submersible and surface water pump motor inspection, capacitor swaps, impeller de-clogging, bearing replacement, and automatic float switch calibration.',
        inclusions: [
          'Run capacitor load test',
          'Impeller cleanout & descaling',
          'Automatic float switch alignment',
          'Motor vibration & heat test'
        ],
        serviceProofs: [
          'Authorized Motor Tech Specialist',
          '5 Years Warranty on New Capacitors'
        ],
        rating: 4.8,
        reviewCount: 19,
        recentReviews: [
          'Water supply restored within an hour of call. Life saver! - Mahela K., Rajagiriya'
        ],
        warrantyMonths: 3,
        isActive: false, // Currently paused
        sampleImages: ['Water_Pump.jpg'],
      ),
    ];
  }
}
