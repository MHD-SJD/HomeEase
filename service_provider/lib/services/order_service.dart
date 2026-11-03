import 'package:flutter/foundation.dart';
import '../models/customer_order.dart';
import '../models/warranty_and_quotation.dart';
import 'api_client.dart';
import 'api_config.dart';

/// Service managing Customer Orders, Bookings, and Provider Online Status via REST API.
class OrderService extends ChangeNotifier {
  static final OrderService _instance = OrderService._internal();
  factory OrderService() => _instance;
  OrderService._internal() {
    _orders = CustomerOrder.getInitialOrders();
  }

  final ApiClient _apiClient = ApiClient();

  List<CustomerOrder> _orders = [];
  final Map<String, QuotationModel> _quotations = {};
  final Map<String, WarrantyModel> _warranties = {};
  final Map<String, InvoiceModel> _invoices = {};
  bool _isLoading = false;
  bool _isOnline = true;
  bool _isImmediateWorkActive = true;
  String? _errorMessage;

  List<CustomerOrder> get orders => _orders;
  Map<String, QuotationModel> get quotations => _quotations;
  Map<String, WarrantyModel> get warranties => _warranties;
  Map<String, InvoiceModel> get invoices => _invoices;
  bool get isLoading => _isLoading;
  bool get isOnline => _isOnline;
  bool get isImmediateWorkActive => _isImmediateWorkActive;
  String? get errorMessage => _errorMessage;

  CustomerOrder? findOrderById(String id) {
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  QuotationModel? getQuotation(String orderId) => _quotations[orderId];
  WarrantyModel? getWarranty(String orderId) => _warranties[orderId];
  InvoiceModel? getInvoice(String orderId) => _invoices[orderId];

  /// Fetch all orders for the provider via `GET /api/orders`
  Future<List<CustomerOrder>> fetchOrders({String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.get(
        ApiConfig.orders,
        queryParameters: status != null ? {'status': status} : null,
      );

      List<dynamic>? rawList;
      if (response is List) {
        rawList = response;
      } else if (response is Map<String, dynamic>) {
        if (response['orders'] is List) {
          rawList = response['orders'] as List;
        } else if (response['data'] is List) {
          rawList = response['data'] as List;
        }
      }

      if (rawList != null) {
        _orders = rawList
            .whereType<Map<String, dynamic>>()
            .map(CustomerOrder.fromJson)
            .toList();
      }

      _isLoading = false;
      notifyListeners();
      return _orders;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        if (_orders.isEmpty) {
          _orders = CustomerOrder.getInitialOrders();
        }
        _isLoading = false;
        notifyListeners();
        return _orders;
      }

      _errorMessage =
          e is ApiException ? e.message : 'Failed to load customer orders.';
      _isLoading = false;
      notifyListeners();
      return _orders;
    }
  }

  /// Accept a pending order via `POST /api/orders/:id/accept`
  Future<bool> acceptOrder(CustomerOrder order) async {
    final previousStatus = order.status;
    order.status = OrderStatus.accepted;
    notifyListeners();

    try {
      await _apiClient.post(
        ApiConfig.acceptOrder(order.id),
        body: {'status': OrderStatus.accepted.toApiValue()},
      );
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      order.status = previousStatus;
      _errorMessage = e is ApiException ? e.message : 'Failed to accept order.';
      notifyListeners();
      return false;
    }
  }

  /// Undo / revert an order status via `PATCH /api/orders/:id`
  Future<bool> updateOrderStatus(
    CustomerOrder order,
    OrderStatus newStatus, {
    String? reason,
  }) async {
    final previousStatus = order.status;
    order.status = newStatus;
    notifyListeners();

    try {
      await _apiClient.patch(
        ApiConfig.orderById(order.id),
        body: {
          'status': newStatus.toApiValue(),
          'reason': ?reason,
        },
      );
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      order.status = previousStatus;
      _errorMessage = e is ApiException ? e.message : 'Failed to update order.';
      notifyListeners();
      return false;
    }
  }

  /// Decline an order via `POST /api/orders/:id/decline`
  Future<bool> declineOrder(CustomerOrder order, {String? reason}) async {
    final previousStatus = order.status;
    order.status = OrderStatus.declined;
    notifyListeners();

    try {
      await _apiClient.post(
        ApiConfig.declineOrder(order.id),
        body: {
          'status': OrderStatus.declined.toApiValue(),
          'rejectionReason': ?reason,
        },
      );
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      order.status = previousStatus;
      _errorMessage =
          e is ApiException ? e.message : 'Failed to decline order.';
      notifyListeners();
      return false;
    }
  }

  /// Complete an in-progress job via `POST /api/orders/:id/complete`
  Future<bool> completeJob(
    CustomerOrder order, {
    String? completionNotes,
    List<String>? evidencePhotos,
  }) async {
    final previousStatus = order.status;
    order.status = OrderStatus.completed;
    notifyListeners();

    try {
      await _apiClient.post(
        ApiConfig.completeOrder(order.id),
        body: {
          'status': OrderStatus.completed.toApiValue(),
          'completionNotes': ?completionNotes,
          'evidencePhotos': ?evidencePhotos,
        },
      );
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      order.status = previousStatus;
      _errorMessage = e is ApiException ? e.message : 'Failed to complete job.';
      notifyListeners();
      return false;
    }
  }

  /// Submit custom quotation for an order via `POST /api/orders/:id/quotation`
  Future<bool> submitQuotation(QuotationModel quotation) async {
    _quotations[quotation.orderId] = quotation;
    final order = findOrderById(quotation.orderId);
    if (order != null) {
      order.status = OrderStatus.accepted;
    }
    notifyListeners();

    try {
      await _apiClient.post(
        ApiConfig.submitQuotation(quotation.orderId),
        body: quotation.toJson(),
      );
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      _errorMessage = e is ApiException ? e.message : 'Failed to submit quotation.';
      notifyListeners();
      return false;
    }
  }

  /// Save digital warranty record via `POST /api/orders/:id/warranty`
  Future<bool> saveWarranty(WarrantyModel warranty) async {
    _warranties[warranty.orderId] = warranty;
    notifyListeners();

    try {
      await _apiClient.post(
        ApiConfig.generateWarranty(warranty.orderId),
        body: warranty.toJson(),
      );
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      _errorMessage = e is ApiException ? e.message : 'Failed to save warranty.';
      notifyListeners();
      return false;
    }
  }

  /// Save final job invoice record
  Future<bool> saveInvoice(InvoiceModel invoice) async {
    _invoices[invoice.orderId] = invoice;
    final order = findOrderById(invoice.orderId);
    if (order != null) {
      order.amount = '\$${invoice.grandTotal.toStringAsFixed(2)}';
    }
    notifyListeners();
    return true;
  }

  /// Update provider online/offline availability via `PATCH /api/provider/online-status`
  Future<bool> toggleOnlineStatus(bool isOnline) async {
    final previous = _isOnline;
    _isOnline = isOnline;
    notifyListeners();

    try {
      await _apiClient.patch(
        ApiConfig.providerOnlineStatus,
        body: {'isOnline': isOnline},
      );
      return true;
    } catch (_) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      _isOnline = previous;
      notifyListeners();
      return false;
    }
  }

  /// Toggle immediate/emergency on-demand service mode
  void toggleImmediateWork(bool active) {
    _isImmediateWorkActive = active;
    notifyListeners();
  }
}
