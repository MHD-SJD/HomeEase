import 'package:flutter/foundation.dart';
import '../models/service_post_model.dart';
import '../models/post_inquiry_model.dart';
import '../models/customer_job_post_model.dart';
import 'api_client.dart';
import 'api_config.dart';

class ServicePostService extends ChangeNotifier {
  static final ServicePostService _instance = ServicePostService._internal();
  factory ServicePostService() => _instance;
  ServicePostService._internal() {
    _services = ServicePostModel.getInitialServices();
    _inquiries = PostInquiryModel.getInitialInquiries();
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

  int getPendingInquiriesCountForPost(String postId) =>
      _inquiries.where((i) => i.postId == postId && i.status == InquiryStatus.pending).length;

  /// Mark an inquiry as quoted
  void submitQuotationForInquiry(String inquiryId, double amount, [CustomerPostQuotation? quotation]) {
    final index = _inquiries.indexWhere((i) => i.id == inquiryId);
    if (index != -1) {
      _inquiries[index].status = InquiryStatus.quoted;
      _inquiries[index].quotedAmount = amount;
      if (quotation != null) {
        _inquiries[index].quotation = quotation;
      }
      notifyListeners();
    }
  }

  /// Decline an inquiry
  void declineInquiry(String inquiryId) {
    final index = _inquiries.indexWhere((i) => i.id == inquiryId);
    if (index != -1) {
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

      _errorMessage = e is ApiException ? e.message : 'Failed to load services.';
      _isLoading = false;
      notifyListeners();
      return _services;
    }
  }

  /// Publish a new service post
  Future<bool> createService(ServicePostModel newService) async {
    _services.insert(0, newService);
    notifyListeners();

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
      _errorMessage = e is ApiException ? e.message : 'Failed to publish service.';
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
      _errorMessage = e is ApiException ? e.message : 'Failed to update service.';
      notifyListeners();
      return false;
    }
  }

  /// Toggle Active / Pause state
  Future<bool> toggleServiceStatus(ServicePostModel service) async {
    final previousState = service.isActive;
    service.isActive = !service.isActive;
    notifyListeners();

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

    try {
      await _apiClient.delete(ApiConfig.providerServiceById(serviceId));
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      _services.insert(index, removed);
      _errorMessage = e is ApiException ? e.message : 'Failed to delete service.';
      notifyListeners();
      return false;
    }
  }
}

