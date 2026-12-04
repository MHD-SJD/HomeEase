import 'package:flutter/foundation.dart';

import '../models/service_post_model.dart';
import '../models/post_inquiry_model.dart';
import '../models/customer_job_post_model.dart';
import 'api_client.dart';
import 'api_config.dart';
import 'customer_job_post_service.dart';
import 'order_service.dart';
import '../models/customer_order.dart';

import 'dart:async';

import 'local_state_store.dart';

class ServicePostService extends ChangeNotifier {
  static final ServicePostService _instance = ServicePostService._internal();
  factory ServicePostService() => _instance;
  final bool _isDemoMode;

  ServicePostService._internal() : _isDemoMode = ApiConfig.frontendDemoMode {
    if (_isDemoMode) {
      _services = ServicePostModel.getInitialServices();
      _inquiries = _demoInquiries();
      final saved = LocalStateStore.instance.read('service_posts');
      if (saved != null) {
        _services = jsonRows(saved['posts'])
            .map(ServicePostModel.fromJson)
            .toList();
        _inquiries = jsonRows(saved['inquiries'])
            .map(PostInquiryModel.fromJson)
            .toList();
      }
    } else {
      _services = [];
      _inquiries = [];
    }
    _persist = true;
  }

  bool _persist = false;
  @override
  void notifyListeners() {
    if (_persist && isDemo && LocalStateStore.instance.isReady) {
      unawaited(
        LocalStateStore.instance.write('service_posts', {
          'posts': _services.map((s) => s.toJson()).toList(),
          'inquiries': _inquiries.map((i) => i.toJson()).toList(),
        }),
      );
    }
    super.notifyListeners();
  }

  ServicePostService.demo() : _isDemoMode = true {
    _services = ServicePostModel.getInitialServices();
    _inquiries = _demoInquiries();
  }

  List<PostInquiryModel> _demoInquiries() {
    final now = DateTime.now();
    return PostInquiryModel.getInitialInquiries().indexed.map((entry) {
      final date = now.add(Duration(days: entry.$1 + 1));
      final dateText =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final row = entry.$2.toJson();
      return PostInquiryModel.fromJson({
        ...row,
        'preferredDate': dateText,
        if (entry.$2.quotation != null)
          'quotation': {
            ...entry.$2.quotation!.toJson(),
            'proposedDate': dateText,
          },
      });
    }).toList();
  }

  bool get isDemo => _isDemoMode;

  /// Fetch live customer quotation inquiries from PostgreSQL (`/api/provider/inquiries`)
  Future<List<PostInquiryModel>> fetchInquiries() async {
    if (isDemo) return _inquiries;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await _apiClient.get('/provider/inquiries');
      if (response is List) {
        _inquiries = response
            .whereType<Map<String, dynamic>>()
            .map(PostInquiryModel.fromJson)
            .toList();
      }
    } catch (e) {
      _errorMessage = e is ApiException
          ? e.message
          : 'Failed to load customer inquiries.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return _inquiries;
  }

  void simulateCustomerDecision(String inquiryId, {required bool approved}) {
    if (!isDemo) return;
    final inquiry = _inquiries.where((i) => i.id == inquiryId).firstOrNull;
    if (inquiry == null || inquiry.status != InquiryStatus.quoted) return;
    inquiry.status = approved ? InquiryStatus.accepted : InquiryStatus.declined;
    if (inquiry.quotation != null) {
      inquiry.quotation = CustomerPostQuotation.fromJson({
        ...inquiry.quotation!.toJson(),
        'status': approved ? 'accepted' : 'rejected',
      });
    }
    notifyListeners();
  }

  CustomerOrder? acceptInquiry(String inquiryId) {
    final inquiry = _inquiries.where((i) => i.id == inquiryId).firstOrNull;
    if (inquiry == null ||
        inquiry.status != InquiryStatus.accepted ||
        inquiry.quotedAmount == null) {
      return null;
    }
    if (!OrderService().canAccept(inquiry.toCustomerOrder())) return null;
    inquiry.status = InquiryStatus.assigned;
    final order = OrderService().registerAssignedOrder(
      inquiry.toCustomerOrder(),
    );
    CustomerJobPostService().addAssignedJob(order);
    notifyListeners();
    return order;
  }

  PostInquiryModel? simulateInquiry(String postId) {
    if (!isDemo) return null;
    final post = _services
        .where((s) => s.id == postId && s.isActive)
        .firstOrNull;
    if (post == null) return null;
    final day = DateTime.now().add(const Duration(days: 1));
    final inquiry = PostInquiryModel(
      id: 'DEMO-INQ-${DateTime.now().microsecondsSinceEpoch}',
      postId: post.id,
      postTitle: post.title,
      category: post.category,
      customerName: 'Nimal Perera',
      customerPhone: '+94 77 123 4567',
      customerAddress: post.serviceArea,
      problemTitle: '${post.category} service request',
      description: 'Please inspect the problem and carry out the repairs described in your service post. Send a quotation including labour and any required materials.',
      photos: const ['Customer problem photo 1', 'Customer problem photo 2'],
      preferredDate:
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
      estimatedBudget: post.formattedPrice,
    );
    addInquiry(inquiry);
    return inquiry;
  }

  final ApiClient _apiClient = ApiClient();

  List<ServicePostModel> _services = [];
  List<PostInquiryModel> _inquiries = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<ServicePostModel> get services => _services;
  List<PostInquiryModel> get inquiries => _inquiries;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get activeServicesCount => _services.where((s) => s.isActive).length;
  int get pendingInquiriesCount =>
      _inquiries.where((i) => i.status == InquiryStatus.pending).length;

  List<PostInquiryModel> getInquiriesForPost(String postId) =>
      _inquiries.where((i) => i.postId == postId).toList();

  int getPendingInquiriesCountForPost(String postId) => _inquiries
      .where((i) => i.postId == postId && i.status == InquiryStatus.pending)
      .length;

  /// Mark an inquiry as quoted
  bool submitQuotationForInquiry(
    String inquiryId,
    double amount, [
    CustomerPostQuotation? quotation,
  ]) {
    final index = _inquiries.indexWhere((i) => i.id == inquiryId);
    if (index != -1 &&
        _inquiries[index].status == InquiryStatus.pending &&
        amount.isFinite &&
        amount > 0 &&
        quotation != null &&
        quotation.postId == _inquiries[index].postId &&
        quotation.proposedPrice == amount) {
      _inquiries[index].status = InquiryStatus.quoted;
      _inquiries[index].quotedAmount = amount;
      _inquiries[index].quotation = quotation;
      if (!isDemo) {
        unawaited(
          _apiClient
              .post(
                ApiConfig.submitQuotation(inquiryId),
                body: {
                  'amount': amount,
                  'notes': quotation.message,
                },
              )
              .then((_) => fetchInquiries())
              .catchError((_) => _inquiries),
        );
      }
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Decline an inquiry
  void declineInquiry(String inquiryId) {
    final index = _inquiries.indexWhere((i) => i.id == inquiryId);
    if (index != -1 &&
        [
          InquiryStatus.pending,
          InquiryStatus.accepted,
        ].contains(_inquiries[index].status)) {
      _inquiries[index].status = InquiryStatus.declined;
      notifyListeners();
    }
  }

  /// Add a new customer inquiry
  void addInquiry(PostInquiryModel inquiry) {
    _inquiries.insert(0, inquiry);
    notifyListeners();
  }

  /// Fetch all published service posts
  Future<List<ServicePostModel>> fetchServices() async {
    if (isDemo) return _services;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.get(ApiConfig.providerServices);
      List<dynamic>? rawList;
      if (response is List) {
        rawList = response;
      } else if (response is Map<String, dynamic> && response['data'] is List) {
        rawList = response['data'] as List;
      }

      if (rawList != null) {
        _services = rawList
            .whereType<Map<String, dynamic>>()
            .map(ServicePostModel.fromJson)
            .toList();
      }

      _isLoading = false;
      notifyListeners();
      return _services;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        if (_services.isEmpty) {
          _services = ServicePostModel.getInitialServices();
        }
        _isLoading = false;
        notifyListeners();
        return _services;
      }

      _errorMessage = e is ApiException
          ? e.message
          : 'Failed to load services.';
      _isLoading = false;
      notifyListeners();
      return _services;
    }
  }

  /// Publish a new service post
  Future<bool> createService(ServicePostModel newService) async {
    _services.insert(0, newService);
    notifyListeners();
    if (isDemo) return true;

    try {
      await _apiClient.post(
        ApiConfig.providerServices,
        body: newService.toJson(),
      );
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      _services.remove(newService);
      _errorMessage = e is ApiException
          ? e.message
          : 'Failed to publish service.';
      notifyListeners();
      return false;
    }
  }

  /// Update an existing service post
  Future<bool> updateService(ServicePostModel updatedService) async {
    final index = _services.indexWhere((s) => s.id == updatedService.id);
    if (index != -1) {
      _services[index] = updatedService;
      notifyListeners();
    }

    if (isDemo) return index != -1;
    try {
      await _apiClient.put(
        ApiConfig.providerServiceById(updatedService.id),
        body: updatedService.toJson(),
      );
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      _errorMessage = e is ApiException
          ? e.message
          : 'Failed to update service.';
      notifyListeners();
      return false;
    }
  }

  /// Toggle Active / Pause state
  Future<bool> toggleServiceStatus(ServicePostModel service) async {
    final previousState = service.isActive;
    service.isActive = !service.isActive;
    notifyListeners();
    if (isDemo) return true;

    try {
      await _apiClient.patch(
        ApiConfig.providerServiceById(service.id),
        body: {'isActive': service.isActive},
      );
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      service.isActive = previousState;
      notifyListeners();
      return false;
    }
  }

  /// Delete a service post
  Future<bool> deleteService(String serviceId) async {
    final index = _services.indexWhere((s) => s.id == serviceId);
    if (index == -1) return false;
    final removed = _services.removeAt(index);
    notifyListeners();
    if (isDemo) return true;

    try {
      await _apiClient.delete(ApiConfig.providerServiceById(serviceId));
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      _services.insert(index, removed);
      _errorMessage = e is ApiException
          ? e.message
          : 'Failed to delete service.';
      notifyListeners();
      return false;
    }
  }
}
