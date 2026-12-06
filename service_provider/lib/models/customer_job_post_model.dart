/// Represents a Quotation submitted by a Service Provider in response to a Customer's Job Post.
class CustomerPostQuotation {
  final String? id;
  final String status;
  bool get isApproved => status == 'accepted';
  bool get isRejected => status == 'rejected';
  final String postId;
  final double proposedPrice;
  final String estimatedDuration;
  final int warrantyMonths;
  final String proposedDate;
  final String proposedTime;
  final String message;
  final String providerName;
  final String yearsOfExperience;
  final double providerRating;
  final int reviewCount;
  final List<String> customerReviews;
  final List<String> verifiedBadges;
  final DateTime submittedAt;

  CustomerPostQuotation({
    this.id,
    this.status = 'pending',
    required this.postId,
    required this.proposedPrice,
    required this.estimatedDuration,
    required this.warrantyMonths,
    this.proposedDate = '',
    this.proposedTime = '',
    required this.message,
    required this.providerName,
    required this.yearsOfExperience,
    required this.providerRating,
    required this.reviewCount,
    this.customerReviews = const [],
    this.verifiedBadges = const [],
    DateTime? submittedAt,
  }) : submittedAt = submittedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status,
    'postId': postId,
    'proposedPrice': proposedPrice,
    'estimatedDuration': estimatedDuration,
    'warrantyMonths': warrantyMonths,
    'proposedDate': proposedDate,
    'proposedTime': proposedTime,
    'message': message,
    'providerName': providerName,
    'yearsOfExperience': yearsOfExperience,
    'providerRating': providerRating,
    'reviewCount': reviewCount,
    'customerReviews': customerReviews,
    'verifiedBadges': verifiedBadges,
    'submittedAt': submittedAt.toIso8601String(),
  };

  factory CustomerPostQuotation.fromJson(Map<String, dynamic> json) {
    return CustomerPostQuotation(
      id: json['id']?.toString(),
      status: (json['status'] ?? 'pending').toString().toLowerCase(),
      postId: (json['postId'] ?? '').toString(),
      proposedPrice:
          double.tryParse(
            (json['proposedPrice'] ?? json['price'] ?? 0).toString(),
          ) ??
          0.0,
      estimatedDuration: (json['estimatedDuration'] ?? '1 - 2 Hours')
          .toString(),
      warrantyMonths:
          int.tryParse((json['warrantyMonths'] ?? 3).toString()) ?? 3,
      proposedDate: (json['proposedDate'] ?? '').toString(),
      proposedTime: (json['proposedTime'] ?? '').toString(),
      message: (json['message'] ?? json['note'] ?? '').toString(),
      providerName: (json['providerName'] ?? 'Service Provider').toString(),
      yearsOfExperience: (json['yearsOfExperience'] ?? '5+ Years').toString(),
      providerRating:
          double.tryParse((json['providerRating'] ?? 4.9).toString()) ?? 4.9,
      reviewCount: int.tryParse((json['reviewCount'] ?? 24).toString()) ?? 24,
      customerReviews: json['customerReviews'] is List
          ? (json['customerReviews'] as List).map((e) => e.toString()).toList()
          : [],
      verifiedBadges: json['verifiedBadges'] is List
          ? (json['verifiedBadges'] as List).map((e) => e.toString()).toList()
          : [],
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Represents a Service Job Post published by a Customer requesting service proposals.
class CustomerJobPost {
  final String id;
  final String customerName;
  final String customerPhone;
  final String customerAvatar;
  final String title;
  final String category;
  final String description;
  final String address;
  final String preferredDate;
  final String preferredTime;
  final List<String> images;
  final double? budgetEstimate;
  final DateTime createdAt;
  final String postStatus;
  final String? selectedProviderName;
  final DateTime? selectedAt;
  bool isQuoteSent;
  CustomerPostQuotation? quotation;

  bool get isCustomerSelectedProvider =>
      postStatus.toLowerCase() == 'accepted';

  bool get isExpiredByDate {
    if (isCustomerSelectedProvider) return false;
    final parsed = DateTime.tryParse(preferredDate.trim());
    if (parsed == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final postDay = DateTime(parsed.year, parsed.month, parsed.day);
    return postDay.isBefore(today);
  }

  CustomerJobPost({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    this.customerAvatar = '',
    required this.title,
    required this.category,
    required this.description,
    required this.address,
    required this.preferredDate,
    required this.preferredTime,
    this.images = const [],
    this.budgetEstimate,
    DateTime? createdAt,
    this.postStatus = 'open',
    this.selectedProviderName,
    this.selectedAt,
    this.isQuoteSent = false,
    this.quotation,
  }) : createdAt = createdAt ?? DateTime.now();

  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes <= 0 ? 1 : diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'customerName': customerName,
    'customerPhone': customerPhone,
    'customerAvatar': customerAvatar,
    'title': title,
    'category': category,
    'description': description,
    'address': address,
    'preferredDate': preferredDate,
    'preferredTime': preferredTime,
    'images': images,
    'budgetEstimate': budgetEstimate,
    'createdAt': createdAt.toIso8601String(),
    'postStatus': postStatus,
    'selectedProviderName': selectedProviderName,
    'selectedAt': selectedAt?.toIso8601String(),
    'isQuoteSent': isQuoteSent,
    'quotation': quotation?.toJson(),
  };

  factory CustomerJobPost.fromJson(Map<String, dynamic> json) {
    return CustomerJobPost(
      id: (json['id'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      customerPhone: (json['customerPhone'] ?? '').toString(),
      customerAvatar: (json['customerAvatar'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? 'Plumbing').toString(),
      description: (json['description'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      preferredDate: (json['preferredDate'] ?? '').toString(),
      preferredTime: (json['preferredTime'] ?? '').toString(),
      images: json['images'] is List
          ? (json['images'] as List).map((e) => e.toString()).toList()
          : [],
      budgetEstimate: json['budgetEstimate'] != null
          ? double.tryParse(json['budgetEstimate'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      postStatus: (json['postStatus'] ?? json['status'] ?? 'open').toString(),
      selectedProviderName: json['selectedProviderName']?.toString(),
      selectedAt: json['selectedAt'] != null
          ? DateTime.tryParse(json['selectedAt'].toString())
          : null,
      isQuoteSent: json['isQuoteSent'] == true,
      quotation: json['quotation'] is Map<String, dynamic>
          ? CustomerPostQuotation.fromJson(
              json['quotation'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}
