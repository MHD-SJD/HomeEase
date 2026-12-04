import 'customer_order.dart';
import 'customer_job_post_model.dart';

enum InquiryStatus { pending, quoted, declined, accepted, assigned }

extension InquiryStatusExtension on InquiryStatus {
  String get label {
    switch (this) {
      case InquiryStatus.pending:
        return 'New Inquiry';
      case InquiryStatus.quoted:
        return 'Quotation Sent';
      case InquiryStatus.declined:
        return 'Declined';
      case InquiryStatus.accepted:
        return 'Customer approved • Accept job';
      case InquiryStatus.assigned:
        return 'Job accepted';
    }
  }
}

class PostInquiryModel {
  final String id;
  final String postId;
  final String postTitle;
  final String category;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final String problemTitle;
  final String description;
  final List<String> photos;
  final String preferredDate;
  final String preferredTime;
  final String estimatedBudget;
  InquiryStatus status;
  double? quotedAmount;
  CustomerPostQuotation? quotation;
  final DateTime createdAt;

  PostInquiryModel({
    required this.id,
    required this.postId,
    required this.postTitle,
    required this.category,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.problemTitle,
    required this.description,
    List<String>? photos,
    required this.preferredDate,
    this.preferredTime = '10:00 AM - 12:30 PM',
    this.estimatedBudget = 'Rs. 4,000 - 6,000',
    this.status = InquiryStatus.pending,
    this.quotedAmount,
    this.quotation,
    DateTime? createdAt,
  }) : photos = photos ?? [],
       createdAt = createdAt ?? DateTime.now();

  /// Converts this post inquiry into a CustomerOrder object so it can
  /// be quoted and managed seamlessly via SubmitQuotationPage and OrderService.
  CustomerOrder toCustomerOrder() {
    return CustomerOrder(
      id: id,
      clientName: customerName,
      clientPhone: customerPhone,
      clientAddress: customerAddress,
      serviceType: category,
      jobTitle: problemTitle,
      agreedWarrantyMonths: quotation?.warrantyMonths,
      description: '$problemTitle: $description',
      time:
          '${quotation?.proposedDate.isNotEmpty == true ? quotation!.proposedDate : preferredDate}, ${quotation?.proposedTime.isNotEmpty == true ? quotation!.proposedTime : preferredTime}',
      amount: quotedAmount != null
          ? 'Rs. ${quotedAmount!.toStringAsFixed(0)}'
          : estimatedBudget,
      status: status == InquiryStatus.assigned
          ? OrderStatus.accepted
          : (status == InquiryStatus.declined
                ? OrderStatus.declined
                : OrderStatus.pending),
      createdAt: createdAt,
    );
  }

  factory PostInquiryModel.fromJson(Map<String, dynamic> json) {
    return PostInquiryModel(
      id: (json['id'] ?? '').toString(),
      postId: (json['postId'] ?? '').toString(),
      postTitle: (json['postTitle'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      customerPhone: (json['customerPhone'] ?? '').toString(),
      customerAddress: (json['customerAddress'] ?? '').toString(),
      problemTitle: (json['problemTitle'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      photos: json['photos'] is List
          ? List<String>.from((json['photos'] as List).map((e) => e.toString()))
          : [],
      preferredDate: (json['preferredDate'] ?? 'Today').toString(),
      preferredTime: (json['preferredTime'] ?? '10:00 AM - 12:30 PM')
          .toString(),
      estimatedBudget: (json['estimatedBudget'] ?? 'Rs. 5,000').toString(),
      status: _statusFromString((json['status'] ?? 'pending').toString()),
      quotedAmount: json['quotedAmount'] != null
          ? double.tryParse(json['quotedAmount'].toString())
          : null,
      quotation: json['quotation'] is Map<String, dynamic>
          ? CustomerPostQuotation.fromJson(
              json['quotation'] as Map<String, dynamic>,
            )
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'postId': postId,
      'postTitle': postTitle,
      'category': category,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerAddress': customerAddress,
      'problemTitle': problemTitle,
      'description': description,
      'photos': photos,
      'preferredDate': preferredDate,
      'preferredTime': preferredTime,
      'estimatedBudget': estimatedBudget,
      'status': status.name,
      'quotedAmount': quotedAmount,
      if (quotation != null) 'quotation': quotation!.toJson(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  static InquiryStatus _statusFromString(String val) {
    switch (val.toLowerCase()) {
      case 'quoted':
        return InquiryStatus.quoted;
      case 'declined':
        return InquiryStatus.declined;
      case 'accepted':
        return InquiryStatus.accepted;
      case 'assigned':
        return InquiryStatus.assigned;
      case 'pending':
      default:
        return InquiryStatus.pending;
    }
  }

  static List<PostInquiryModel> getInitialInquiries() {
    return [
      PostInquiryModel(
        id: 'INQ-101',
        postId: 'POST-001',
        postTitle: 'Complete Bathroom Plumbing & Leak Repair',
        category: 'Plumbing',
        customerName: 'Kavinda Senanayake',
        customerPhone: '+94 77 821 4432',
        customerAddress: 'No. 24/B, Flower Road, Maharagama',
        problemTitle: 'Main Mixer Valve Leak & Low Shower Pressure',
        description: 'The shower hot/cold mixer handle got loose yesterday and water is continuously dripping behind the tile joint. Need emergency replacement or washer fix.',
        photos: ['mixer_valve_leak.jpg', 'pipe_joint_damage.jpg'],
        preferredDate: 'Today, 03:30 PM',
        estimatedBudget: 'Rs. 4,500 - 6,000',
        status: InquiryStatus.pending,
      ),
      PostInquiryModel(
        id: 'INQ-102',
        postId: 'POST-002',
        postTitle: 'Circuit Breaker Upgrade & Short Circuit Troubleshooting',
        category: 'Electrical Repairs',
        customerName: 'Priyantha Jayakody',
        customerPhone: '+94 71 332 9811',
        customerAddress: 'No. 110, High Level Rd, Nugegoda',
        problemTitle: 'Frequent RCCB Tripping Whenever A/C Turns On',
        description: 'Whenever the living room 18000BTU AC starts up, the main 40A RCCB breaker trips. Suspect an earth leakage or overloaded circuit board.',
        photos: ['breaker_panel.jpg', 'burnt_fuse_wire.jpg'],
        preferredDate: 'Tomorrow, 10:00 AM',
        estimatedBudget: 'Rs. 6,000 - 8,500',
        status: InquiryStatus.pending,
      ),
      PostInquiryModel(
        id: 'INQ-103',
        postId: 'POST-001',
        postTitle: 'Complete Bathroom Plumbing & Leak Repair',
        category: 'Plumbing',
        customerName: 'Niluka Madushani',
        customerPhone: '+94 76 990 1204',
        customerAddress: 'No. 8, Station Road, Dehiwala',
        problemTitle: 'Kitchen Sink Drainage Pipe Blocked & Overflowing',
        description: 'Water draining very slowly and backing up into the second sink basin. Used drain cleaner but did not clear.',
        photos: ['sink_drain_clog.jpg'],
        preferredDate: 'Yesterday',
        preferredTime: '05:00 PM',
        estimatedBudget: 'Rs. 3,500',
        status: InquiryStatus.quoted,
        quotedAmount: 4200.0,
        quotation: CustomerPostQuotation(
          postId: 'POST-001',
          proposedPrice: 4200.0,
          estimatedDuration: '1 - 2 Hours',
          warrantyMonths: 3,
          proposedDate: 'Yesterday',
          proposedTime: '05:00 PM',
          message: 'I have motorized snake rod equipment to clear kitchen grease blockage without breaking pipes. Guaranteed free flow.',
          providerName: 'Dilan Sandaruwan',
          yearsOfExperience: '5+ Years',
          providerRating: 4.9,
          reviewCount: 28,
          customerReviews: [
            '"Fixed our leaking mixer tap cleanly and tested under pump pressure. Highly recommended!" — Harsha Jayakody (Gampaha) ★4.9',
          ],
          verifiedBadges: ['NVQ Level 4 Certified', 'KYC Verified Provider'],
        ),
      ),
    ];
  }
}
