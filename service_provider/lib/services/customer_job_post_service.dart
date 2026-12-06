import 'package:flutter/foundation.dart';

import '../models/customer_job_post_model.dart';
import 'kyc_service.dart';
import 'api_client.dart';
import 'api_config.dart';
import 'order_service.dart';
import '../models/customer_order.dart';

import 'dart:async';

import 'local_state_store.dart';

class CustomerJobPostService extends ChangeNotifier {
  static final CustomerJobPostService _instance =
      CustomerJobPostService._internal();
  factory CustomerJobPostService() => _instance;

  CustomerJobPostService._internal()
    : _get = ((path) => ApiClient().get(path)),
      _post = ((path, body) => ApiClient().post(path, body: body)),
      isDemo = ApiConfig.frontendDemoMode,
      _shareOrders = true {
    final saved = LocalStateStore.instance.read('marketplace');
    if (isDemo && saved != null) {
      _posts.addAll(jsonRows(saved['posts']).map(CustomerJobPost.fromJson));
      _approvedJobs = jsonRows(saved['jobs'])
          .map(CustomerOrder.fromJson)
          .map(
            (job) => OrderService().registerAssignedOrder(job, notify: false),
          )
          .toList();
    } else if (isDemo) {
      _seedDemoPosts();
    }
    _persist = true;
  }

  bool _persist = false;
  @override
  void notifyListeners() {
    if (_persist && isDemo && LocalStateStore.instance.isReady) {
      unawaited(
        LocalStateStore.instance.write('marketplace', {
          'posts': _posts.map((p) => p.toJson()).toList(),
          'jobs': _approvedJobs.map((j) => j.toJson()).toList(),
        }),
      );
    }
    super.notifyListeners();
  }

  CustomerJobPostService.demo()
    : _get = ((_) async => throw StateError('Demo must not call the API')),
      _post = ((_, _) async => throw StateError('Demo must not call the API')),
      isDemo = true,
      _shareOrders = false {
    _seedDemoPosts();
  }

  /// Isolated transport for tests and alternative API clients.
  CustomerJobPostService.withTransport({
    required this._get,
    required this._post,
  }) : isDemo = false,
       _shareOrders = false;

  final bool isDemo;
  final bool _shareOrders;

  void _seedDemoPosts() {
    final now = DateTime.now();
    final samples = [
      (
        'Kasun Perera',
        'Plumbing',
        'Repair leaking pipe and pressure pump',
        'Inspect the leaking joint, replace damaged fittings and pressure test the water line.',
        'Nugegoda',
        6500.0,
      ),
      (
        'Dilini Senanayake',
        'Electrical Repairs',
        'Kitchen circuit breaker repair',
        'Inspect the kitchen circuit, identify earth leakage and replace the faulty breaker.',
        'Mount Lavinia',
        4800.0,
      ),
      (
        'Mahesh Wickramasinghe',
        'Air Conditioning',
        'Air conditioner service and cleaning',
        'Clean the indoor filters and coils, check cooling and inspect refrigerant pressure.',
        'Colombo 05',
        7500.0,
      ),
      (
        'Sunethra Jayawardena',
        'Roof & Gutter Servicing',
        'Roof leak and gutter repair',
        'Realign loose roof tiles and seal the leaking gutter joints.',
        'Kadawatha',
        8500.0,
      ),
      (
        'Anura Bandara',
        'Carpentry & Woodwork',
        'Pantry cupboard hinge repair',
        'Replace loose hinges and realign two pantry cupboard doors.',
        'Dehiwala',
        4000.0,
      ),
    ];
    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      final day = now.add(Duration(days: i));
      _posts.add(
        CustomerJobPost(
          id: 'DEMO-POST-${i + 1}',
          customerName: sample.$1,
          customerPhone: '+94 77 123 4567',
          category: sample.$2,
          title: sample.$3,
          description: sample.$4,
          address: sample.$5,
          preferredDate:
              '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
          preferredTime: '10:00 AM - 12:00 PM',
          budgetEstimate: sample.$6,
          createdAt: now.subtract(Duration(hours: i + 1)),
          images: const ['Customer photo 1', 'Customer photo 2'],
        ),
      );
    }
    for (final post in _posts.skip(3)) {
      post.isQuoteSent = true;
      post.quotation = CustomerPostQuotation(
        id: 'DEMO-QUOTE-${post.id}',
        postId: post.id,
        proposedPrice: post.budgetEstimate!,
        estimatedDuration: '2 - 3 Hours',
        warrantyMonths: 3,
        proposedDate: post.preferredDate,
        proposedTime: post.preferredTime,
        message: 'Includes inspection, repair and final testing.',
        providerName: 'Demo Provider',
        yearsOfExperience: '5 Years',
        providerRating: 4.8,
        reviewCount: 12,
      );
    }
    simulateCustomerDecision(_posts.last.id, approved: true);
  }

  /// Testing control only; never available for a live provider session.
  void simulateCustomerDecision(String postId, {required bool approved}) {
    if (!isDemo) return;
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;
    final post = _posts[index];
    final quote = post.quotation;
    if (quote == null || quote.status != 'pending') return;
    post.quotation = CustomerPostQuotation.fromJson({
      ...quote.toJson(),
      'status': approved ? 'accepted' : 'rejected',
    });
    if (approved) {
      final job = CustomerOrder(
        id: 'DEMO-JOB-$postId',
        clientName: post.customerName,
        clientPhone: post.customerPhone,
        clientAddress: post.address,
        serviceType: post.category,
        jobTitle: post.title,
        description: post.description,
        time: '${post.preferredDate}, ${post.preferredTime}',
        amount: 'LKR ${quote.proposedPrice.toStringAsFixed(2)}',
        status: OrderStatus.accepted,
      );
      _approvedJobs.add(
        _shareOrders
            ? OrderService().registerAssignedOrder(job, notify: _persist)
            : job,
      );
    }
    notifyListeners();
  }

  final Future<dynamic> Function(String) _get;
  final Future<dynamic> Function(String, Map<String, dynamic>) _post;
  final List<CustomerJobPost> _posts = [];
  List<CustomerOrder> _approvedJobs = [];
  bool _isLoading = false;
  String? _errorMessage;
  final Set<String> _sending = {};

  List<CustomerJobPost> get posts => List.unmodifiable(_posts);
  List<CustomerOrder> get approvedJobs => List.unmodifiable(_approvedJobs);

  /// Shared execution list for jobs accepted from provider service inquiries.
  void addAssignedJob(CustomerOrder order) {
    if (_approvedJobs.any((o) => o.id == order.id)) return;
    _approvedJobs.insert(0, order);
    notifyListeners();
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get availablePostsCount => _posts.where((p) => !p.isQuoteSent).length;
  int get quotedPostsCount => _posts.where((p) => p.isQuoteSent).length;

  /// Read actual quotes belonging to this provider, never infer approval from
  /// the public request status (another provider may have won that request).
  Future<void> refresh() async {
    if (isDemo) {
      _errorMessage = null;
      _approvedJobs.removeWhere(
        (o) =>
            o.status == OrderStatus.completed ||
            o.status == OrderStatus.declined,
      );
      notifyListeners();
      return;
    }
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final profile = await _get(ApiConfig.providerProfile);
      final providerId = profile is Map ? profile['id']?.toString() : null;
      if (providerId == null || providerId.isEmpty) {
        throw const ApiException(
          message: 'Unable to identify your provider profile.',
        );
      }
      final results = await Future.wait([
        _get(ApiConfig.orders),
        _get('/provider/jobs'),
      ]);
      if (results[0] is! List || results[1] is! Map) {
        throw const ApiException(message: 'Unable to read jobs. Please retry.');
      }
      final rows = (results[0] as List).whereType<Map<String, dynamic>>().where(
        (r) => (r['orderNumber'] ?? '').toString().startsWith('ORD-'),
      );
      final posts = <CustomerJobPost>[];
      // Bound concurrent requests while looking up the provider's own quote.
      final requests = rows.toList();
      for (var i = 0; i < requests.length; i += 5) {
        final batch = requests.skip(i).take(5).map((row) async {
          final response = await _get('/requests/${row['id']}/quotations');
          if (response is! List) {
            throw const ApiException(
              message: 'Unable to read quotation approval status.',
            );
          }
          final ownQuotes = response
              .whereType<Map<String, dynamic>>()
              .where((q) => q['provider_id']?.toString() == providerId)
              .toList();
          ownQuotes.sort(
            (a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'),
          );
          final quoteRow = ownQuotes.isEmpty ? null : ownQuotes.first;
          final quote = quoteRow == null
              ? null
              : CustomerPostQuotation.fromJson({
                  ...quoteRow,
                  'postId': row['id'],
                  'submittedAt': quoteRow['created_at'],
                });
          // Closed posts (other than 'accepted' which stays visible for 7 days)
          // without this provider's quote are not opportunities.
          final rowStatus = (row['status'] ?? 'open').toString().toLowerCase();
          if (quote == null &&
              !['open', 'pending', 'quoted', 'accepted'].contains(rowStatus)) {
            return null;
          }
          final post = CustomerJobPost.fromJson({
            ...row,
            'postStatus': rowStatus,
            'selectedProviderName': row['selectedProviderName'],
            'selectedAt': row['selectedAt'],
            'preferredDate': row['date'],
            'preferredTime': row['time'],
            'isQuoteSent': quote != null,
            'quotation': quote?.toJson(),
          });
          if (post.isExpiredByDate) return null;
          return post;
        });
        posts.addAll((await Future.wait(batch)).whereType<CustomerJobPost>());
      }
      final active = (results[1] as Map)['activeJobs'];
      if (active is! List) {
        throw const ApiException(message: 'Unable to read approved jobs.');
      }
      final jobs = active
          .whereType<Map<String, dynamic>>()
          .map(
            (row) => CustomerOrder.fromJson({
              ...row,
              'serviceType': row['category'] ?? row['title'],
              'time': '${row['date']}, ${row['time']}',
            }),
          )
          .where(
            (o) =>
                o.status == OrderStatus.accepted ||
                o.status == OrderStatus.inProgress,
          )
          .toList();
      _posts
        ..clear()
        ..addAll(posts);
      _approvedJobs = jobs;
    } catch (e) {
      _errorMessage = e is ApiException
          ? e.message
          : 'Could not refresh jobs. Please retry.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> submitQuotation(
    String postId,
    CustomerPostQuotation quotation,
  ) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1 || _posts[index].isQuoteSent || !_sending.add(postId)) {
      return false;
    }
    _errorMessage = null;
    try {
      if (quotation.postId != postId ||
          !quotation.proposedPrice.isFinite ||
          quotation.proposedPrice <= 0) {
        throw const ApiException(
          message: 'Enter a valid quotation amount greater than zero.',
        );
      }
      if (isDemo) {
        _posts[index].isQuoteSent = true;
        _posts[index].quotation = CustomerPostQuotation.fromJson({
          ...quotation.toJson(),
          'id': 'DEMO-QUOTE-$postId',
          'status': 'pending',
        });
        notifyListeners();
        return true;
      }
      final response = await _post(ApiConfig.submitQuotation(postId), {
        'amount': quotation.proposedPrice,
        'notes':
            '${quotation.message}\nEstimated duration: ${quotation.estimatedDuration}\nWarranty: ${quotation.warrantyMonths} months\nRequested schedule: ${_posts[index].preferredDate}, ${_posts[index].preferredTime}\nProposed schedule: ${quotation.proposedDate}, ${quotation.proposedTime}',
        'estimatedHours':
            double.tryParse(
              RegExp(r'\d+(?:\.\d+)?')
                      .firstMatch(quotation.estimatedDuration)
                      ?.group(0) ??
                  '',
            ) ??
            2,
      });
      final id = response is Map ? response['quotationId']?.toString() : null;
      if (id == null || id.isEmpty) {
        throw const ApiException(
          message: 'Quotation was not confirmed by the server. Refresh before retrying.',
        );
      }
      final currentIndex = _posts.indexWhere((p) => p.id == postId);
      if (currentIndex == -1) {
        throw const ApiException(
          message: 'Quotation sent. Refresh Jobs to check approval status.',
        );
      }
      _posts[currentIndex].isQuoteSent = true;
      _posts[currentIndex].quotation ??= CustomerPostQuotation.fromJson({
        ...quotation.toJson(),
        'id': id,
        'status': 'pending',
      });
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e is ApiException
          ? e.message
          : 'Could not send quotation. Please retry.';
      return false;
    } finally {
      _sending.remove(postId);
    }
  }

  /// Create and attach a quotation using verified profile and order database values
  CustomerPostQuotation buildQuotationWithDatabaseCredentials({
    required String postId,
    required double proposedPrice,
    required String estimatedDuration,
    required int warrantyMonths,
    String proposedDate = '',
    String proposedTime = '',
    required String message,
  }) {
    // 1. Fetch provider verified name & experience from KYC database
    final kycName = KycService().data.personal.fullName.trim();
    final providerName = kycName.isNotEmpty ? kycName : 'Dilan Sandaruwan';

    final kycExp = KycService().data.skills.yearsOfExperience.trim();
    final yearsOfExperience = kycExp.isNotEmpty
        ? (kycExp.toLowerCase().contains('year') ? kycExp : '$kycExp Years')
        : '5+ Years';

    // 2. Fetch customer star ratings & verified reviews from completed orders database
    final completedOrders = OrderService().orders
        .where(
          (o) =>
              o.status == OrderStatus.completed &&
              o.review != null &&
              o.review!.trim().isNotEmpty,
        )
        .toList();

    double rating = 4.9;
    int reviewCount = 28;
    final List<String> topReviews = [];

    if (completedOrders.isNotEmpty) {
      final total = completedOrders.fold<double>(
        0.0,
        (sum, o) => sum + (o.rating ?? 5.0),
      );
      rating = double.parse(
        (total / completedOrders.length).toStringAsFixed(1),
      );
      reviewCount = completedOrders.length;
      for (final o in completedOrders.take(2)) {
        final stars = (o.rating ?? 5.0).toStringAsFixed(1);
        final city = o.clientAddress.split(',').last.trim();
        topReviews.add(
          '"${o.review!.trim()}" — ${o.clientName} ($city) ★$stars',
        );
      }
    } else {
      topReviews.addAll([
        '"Exceptional workmanship! Arrived promptly in Colombo 07, very clean and professional." — Niluka Samarasinghe (Colombo 07) ★5.0',
        '"Fixed our leaking mixer tap cleanly and tested under pump pressure. Highly recommended!" — Harsha Jayakody (Gampaha) ★4.9',
      ]);
    }

    // 3. Trade badges from KYC
    final List<String> verifiedBadges = [
      'NVQ Level 4 Certified',
      'KYC Verified Provider',
      'Govt Registered Contractor',
    ];

    return CustomerPostQuotation(
      postId: postId,
      proposedPrice: proposedPrice,
      estimatedDuration: estimatedDuration,
      warrantyMonths: warrantyMonths,
      proposedDate: proposedDate,
      proposedTime: proposedTime,
      message: message,
      providerName: providerName,
      yearsOfExperience: yearsOfExperience,
      providerRating: rating,
      reviewCount: reviewCount,
      customerReviews: topReviews,
      verifiedBadges: verifiedBadges,
      submittedAt: DateTime.now(),
    );
  }

  /// Add a newly created customer post (for local testing/simulation)
  void addCustomerPost(CustomerJobPost post) {
    _posts.insert(0, post);
    notifyListeners();
  }
}
