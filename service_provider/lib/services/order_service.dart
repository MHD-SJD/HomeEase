import 'package:flutter/foundation.dart';

import '../models/customer_order.dart';
import '../models/warranty_and_quotation.dart';
import 'api_client.dart';
import 'api_config.dart';

import 'dart:async';

import 'local_state_store.dart';
import 'wallet_service.dart';
import '../models/job_schedule.dart';

/// Service managing Customer Orders, Bookings, and Provider Online Status via REST API.
class OrderService extends ChangeNotifier {
  static final OrderService _instance = OrderService._internal();
  factory OrderService() => _instance;
  OrderService._internal() {
    if (ApiConfig.frontendDemoMode) {
      _orders = CustomerOrder.getInitialOrders();
      restoreLocalState(LocalStateStore.instance.read('orders'));
    } else {
      _orders = [];
    }
    _persist = true;
  }

  OrderService.forTesting({
    List<CustomerOrder> orders = const [],
    Map<String, dynamic>? snapshot,
  }) {
    _orders = List.of(orders);
    restoreLocalState(snapshot);
  }
  bool _persist = false;

  Map<String, dynamic> exportLocalState() => {
    'orders': _orders.map((o) => o.toJson()).toList(),
    'quotations': _quotations.values.map((q) => q.toJson()).toList(),
    'warranties': _warranties.values.map((w) => w.toJson()).toList(),
    'invoices': _invoices.values.map((i) => i.toJson()).toList(),
    'photos': _orderEvidencePhotos,
    'tasks': _orderTaskLogs,
    'drafts': _invoiceDrafts,
  };
  void restoreLocalState(Map<String, dynamic>? data) {
    if (data == null) return;
    final drafts = data['drafts'];
    if (drafts is Map) {
      for (final entry in drafts.entries) {
        _invoiceDrafts[entry.key.toString()] = Map<String, dynamic>.from(
          entry.value as Map,
        );
      }
    }
    _orders = jsonRows(data['orders']).map(CustomerOrder.fromJson).toList();
    for (final row in jsonRows(data['quotations'])) {
      final q = QuotationModel.fromJson(row);
      _quotations[q.orderId] = q;
    }
    for (final row in jsonRows(data['warranties'])) {
      final w = WarrantyModel.fromJson(row);
      _warranties[w.orderId] = w;
    }
    for (final row in jsonRows(data['invoices'])) {
      final i = InvoiceModel.fromJson(row);
      _invoices[i.orderId] = i;
    }
    for (final key in ['photos', 'tasks']) {
      final rows = data[key];
      if (rows is Map) {
        for (final entry in rows.entries) {
          (key == 'photos' ? _orderEvidencePhotos : _orderTaskLogs)[entry.key
              .toString()] = jsonRows(
            entry.value,
          );
        }
      }
    }
  }

  @override
  void notifyListeners() {
    if (_persist &&
        ApiConfig.frontendDemoMode &&
        LocalStateStore.instance.isReady) {
      unawaited(LocalStateStore.instance.write('orders', exportLocalState()));
    }
    super.notifyListeners();
  }

  final ApiClient _apiClient = ApiClient();

  List<CustomerOrder> _orders = [];
  final Map<String, QuotationModel> _quotations = {};
  final Map<String, WarrantyModel> _warranties = {};
  final Map<String, InvoiceModel> _invoices = {};
  final Map<String, List<Map<String, dynamic>>> _orderEvidencePhotos = {};
  final Map<String, List<Map<String, dynamic>>> _orderTaskLogs = {};
  final Map<String, Map<String, dynamic>> _invoiceDrafts = {};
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

  List<Map<String, dynamic>> getOrderEvidencePhotos(String orderId) =>
      _orderEvidencePhotos[orderId] ?? [];

  void saveOrderEvidencePhotos(
    String orderId,
    List<Map<String, dynamic>> photos,
  ) {
    _orderEvidencePhotos[orderId] = List<Map<String, dynamic>>.from(photos);
    notifyListeners();
  }

  List<Map<String, dynamic>>? getOrderTaskLogs(String orderId) =>
      _orderTaskLogs[orderId];

  void saveOrderTaskLogs(String orderId, List<Map<String, dynamic>> tasks) {
    _orderTaskLogs[orderId] = List<Map<String, dynamic>>.from(tasks);
    notifyListeners();
  }

  /// Insert an accepted Quick Booking order at the top of the order list and notify UI
  CustomerOrder registerAssignedOrder(
    CustomerOrder order, {
    bool notify = true,
  }) {
    final existing = findOrderById(order.id);
    if (existing != null) return existing;
    _orders.insert(0, order);
    if (notify) notifyListeners();
    return order;
  }

  void addAcceptedQuickOrder(CustomerOrder order) {
    _orders.removeWhere((o) => o.id == order.id);
    _orders.insert(0, order);
    notifyListeners();
  }

  /// Mark that the provider is now on the way ("දැන් එනවා" / En Route) to the customer's workplace
  Future<bool> markEnRoute(CustomerOrder order) async {
    if (order.status != OrderStatus.accepted || order.hasArrived) return false;
    final previousEnRoute = order.isEnRoute;
    final previousEnRouteAt = order.enRouteAt;
    final departure = order.enRouteAt ?? DateTime.now();

    order.isEnRoute = true;
    order.enRouteAt = departure;
    notifyListeners();

    try {
      if (!ApiConfig.frontendDemoMode) {
        await _apiClient.patch(
          ApiConfig.orderById(order.id),
          body: {'isEnRoute': true, 'enRouteAt': departure.toIso8601String()},
        );
      }
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      order.isEnRoute = previousEnRoute;
      order.enRouteAt = previousEnRouteAt;
      _errorMessage = e is ApiException
          ? e.message
          : 'Could not save travel status.';
      notifyListeners();
      return false;
    }
  }

  /// Mark that the provider has arrived at the customer's workplace for pre-work inspection
  Future<bool> markArrivedAtWorkplace(CustomerOrder order) async {
    if (order.status != OrderStatus.accepted || !order.isEnRoute) return false;
    final previousEnRoute = order.isEnRoute;
    final previousEnRouteAt = order.enRouteAt;
    final previousArrived = order.hasArrived;
    final previousArrivedAt = order.arrivedAt;
    final arrival = order.arrivedAt ?? DateTime.now();

    order.isEnRoute = true;
    order.enRouteAt ??= arrival;
    order.hasArrived = true;
    order.arrivedAt = arrival;
    notifyListeners();

    try {
      if (!ApiConfig.frontendDemoMode) {
        await _apiClient.patch(
          ApiConfig.orderById(order.id),
          body: {
            'isEnRoute': true,
            'hasArrived': true,
            'arrivedAt': arrival.toIso8601String(),
          },
        );
      }
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      order.isEnRoute = previousEnRoute;
      order.enRouteAt = previousEnRouteAt;
      order.hasArrived = previousArrived;
      order.arrivedAt = previousArrivedAt;
      _errorMessage = e is ApiException
          ? e.message
          : 'Could not save arrival status.';
      notifyListeners();
      return false;
    }
  }

  int elapsedWorkSeconds(CustomerOrder order, {DateTime? at}) {
    if (order.workStartedAt == null) return order.workDurationSeconds;
    final seconds = (order.workEndedAt ?? at ?? DateTime.now())
        .difference(order.workStartedAt!)
        .inSeconds;
    return seconds < 0 ? 0 : seconds;
  }

  void saveWorkNotes(CustomerOrder order, String notes) {
    order.completionNotes = notes;
    notifyListeners();
  }

  Future<bool> startJobWork(CustomerOrder order) async {
    final before = getOrderEvidencePhotos(order.id).any(
      (p) =>
          p['category'] == 'Before Work' &&
          (p['imageData'] ?? '').toString().isNotEmpty,
    );
    if (order.status != OrderStatus.accepted || !order.hasArrived || !before) {
      _errorMessage = 'Arrive at the workplace and add a Before Work photo before starting.';
      return false;
    }
    order.workStartedAt = DateTime.now();
    order.workEndedAt = null;
    order.workDurationSeconds = 0;
    final saved = await updateOrderStatus(order, OrderStatus.inProgress);
    if (!saved) {
      order.workStartedAt = null;
      notifyListeners();
    }
    return saved;
  }

  Future<bool> recordCustomerPayment(
    CustomerOrder order, {
    required String paymentMethod,
  }) async {
    final invoice = _invoices[order.id];
    if (order.status != OrderStatus.completed ||
        invoice == null ||
        invoice.isPaid ||
        !['Cash', 'Online', 'Card Pay'].contains(paymentMethod)) {
      return false;
    }
    order.paymentMethod = paymentMethod;
    order.paymentStatus = 'Paid';
    invoice.paymentMethod = paymentMethod;
    invoice.isPaid = true;
    invoice.paidAt = DateTime.now();
    notifyListeners();
    return true;
  }

  Map<String, dynamic>? invoiceDraft(String id) => _invoiceDrafts[id];
  void saveInvoiceDraft(String id, Map<String, dynamic> draft) {
    _invoiceDrafts[id] = draft;
    notifyListeners();
  }

  String? scheduleConflict(
    CustomerOrder candidate, {
    DateTime? start,
    DateTime? end,
  }) {
    final proposed = start != null && end != null
        ? JobSchedule(start, end)
        : JobSchedule.fromOrder(candidate);
    if (proposed == null) return null;
    for (final job in _orders) {
      if (job.id == candidate.id ||
          ![
            OrderStatus.accepted,
            OrderStatus.inProgress,
          ].contains(job.status)) {
        continue;
      }
      final schedule = JobSchedule.fromOrder(job);
      if (schedule != null && proposed.overlaps(schedule)) {
        return 'Time overlaps with ${job.jobTitle ?? job.serviceType} for ${job.clientName} (${job.time}).';
      }
    }
    return null;
  }

  bool canAccept(CustomerOrder order) {
    _errorMessage = scheduleConflict(order);
    return _errorMessage == null;
  }

  bool rescheduleJob(
    CustomerOrder order,
    DateTime start,
    DateTime end,
    String reason,
  ) {
    _errorMessage = null;
    if (order.status != OrderStatus.accepted ||
        order.workStartedAt != null ||
        order.isEnRoute ||
        !end.isAfter(start) ||
        start.isBefore(DateTime.now()) ||
        reason.trim().isEmpty) {
      _errorMessage = 'Choose a future visit time and provide a reason before travelling to the job.';
      return false;
    }
    _errorMessage = scheduleConflict(order, start: start, end: end);
    if (_errorMessage != null) return false;
    order.time = JobSchedule.format(start, end);
    order.rescheduleReason = reason.trim();
    notifyListeners();
    return true;
  }

  bool cancelJob(CustomerOrder order, String reason) {
    if (![
          OrderStatus.accepted,
          OrderStatus.inProgress,
        ].contains(order.status) ||
        reason.trim().isEmpty) {
      return false;
    }
    order.workDurationSeconds = elapsedWorkSeconds(order);
    order.workEndedAt = DateTime.now();
    order.cancellationReason = reason.trim();
    order.status = OrderStatus.declined;
    notifyListeners();
    return true;
  }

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
    if (ApiConfig.frontendDemoMode) {
      return status == null
          ? _orders
          : _orders.where((o) => o.status.toApiValue() == status).toList();
    }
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
        final seenIds = <String>{};
        _orders = rawList
            .whereType<Map<String, dynamic>>()
            .where((raw) {
              // Exclude public marketplace posts (ORD-...) from provider bookings;
              // accepted posts already have a real booking row (BK-...) in PostgreSQL,
              // while marketplace posts are handled separately by CustomerJobPostService.
              final orderNum = (raw['orderNumber'] ?? '').toString().trim();
              final isDirect = raw['isDirectBooking'] == true;
              if (!isDirect && orderNum.startsWith('ORD-')) {
                return false;
              }
              final id = (raw['id'] ?? raw['_id'] ?? '').toString().trim();
              if (id.isNotEmpty && !seenIds.add(id)) {
                return false;
              }
              return true;
            })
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

      _errorMessage = e is ApiException
          ? e.message
          : 'Failed to load customer orders.';
      _isLoading = false;
      notifyListeners();
      return _orders;
    }
  }

  /// Accept a pending order via `POST /api/orders/:id/accept`
  Future<bool> acceptOrder(CustomerOrder order, {double? amount}) async {
    _errorMessage = scheduleConflict(order);
    if (_errorMessage != null) return false;
    final previousStatus = order.status;
    final previousAmount = order.amount;
    if (amount != null && amount > 0) {
      order.status = OrderStatus.awaitingCustomer;
      order.amount = 'LKR ${amount.toStringAsFixed(2)}';
    } else {
      order.status = OrderStatus.accepted;
    }
    notifyListeners();

    try {
      if (!ApiConfig.frontendDemoMode) {
        await _apiClient.post(
          ApiConfig.acceptOrder(order.id),
          body: {
            'status': order.status.toApiValue(),
            if (amount != null && amount > 0) 'amount': amount,
          },
        );
        await fetchOrders();
      }
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      order.status = previousStatus;
      order.amount = previousAmount;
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
      if (!ApiConfig.frontendDemoMode) {
        await _apiClient.patch(
          ApiConfig.orderById(order.id),
          body: {'status': newStatus.toApiValue(), 'reason': ?reason},
        );
      }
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
      if (!ApiConfig.frontendDemoMode) {
        await _apiClient.post(
          ApiConfig.declineOrder(order.id),
          body: {
            'status': OrderStatus.declined.toApiValue(),
            'rejectionReason': ?reason,
          },
        );
      }
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      order.status = previousStatus;
      _errorMessage = e is ApiException
          ? e.message
          : 'Failed to decline order.';
      notifyListeners();
      return false;
    }
  }

  /// Complete an active/in-progress job via `POST /api/orders/:id/complete`
  Future<bool> completeJob(
    CustomerOrder order, {
    String? completionNotes,
    List<String>? evidencePhotos,
  }) async {
    if (order.status == OrderStatus.completed) return true;
    if (order.status != OrderStatus.inProgress &&
        order.status != OrderStatus.accepted) {
      return false;
    }
    order.workDurationSeconds = elapsedWorkSeconds(order);
    order.workEndedAt = DateTime.now();
    order.completedAt = order.workEndedAt;
    order.completionNotes = completionNotes ?? order.completionNotes;
    order.paymentStatus = 'Pending';
    final previousStatus = order.status;
    order.status = OrderStatus.completed;
    notifyListeners();

    try {
      if (!ApiConfig.frontendDemoMode) {
        await _apiClient.post(
          ApiConfig.completeOrder(order.id),
          body: {
            'status': OrderStatus.completed.toApiValue(),
            'completionNotes': ?completionNotes,
            'evidencePhotos': ?evidencePhotos,
          },
        );
        unawaited(WalletService.instance.fetchWallet());
      }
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
      if (!ApiConfig.frontendDemoMode) {
        await _apiClient.post(
          ApiConfig.submitQuotation(quotation.orderId),
          body: quotation.toJson(),
        );
      }
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      _errorMessage = e is ApiException
          ? e.message
          : 'Failed to submit quotation.';
      notifyListeners();
      return false;
    }
  }

  /// Save digital warranty record via `POST /api/orders/:id/warranty`
  Future<bool> saveWarranty(WarrantyModel warranty) async {
    _warranties[warranty.orderId] = warranty;
    notifyListeners();

    try {
      if (!ApiConfig.frontendDemoMode) {
        await _apiClient.post(
          ApiConfig.generateWarranty(warranty.orderId),
          body: warranty.toJson(),
        );
      }
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        return true;
      }
      _errorMessage = e is ApiException
          ? e.message
          : 'Failed to save warranty.';
      notifyListeners();
      return false;
    }
  }

  /// Save final job invoice record
  Future<bool> saveInvoice(
    InvoiceModel invoice, {
    CustomerOrder? fallbackOrder,
  }) async {
    final order = findOrderById(invoice.orderId) ?? fallbackOrder;
    if (order == null) {
      _errorMessage = 'Could not locate this job order.';
      return false;
    }
    if (order.status != OrderStatus.completed) {
      final completed = await completeJob(
        order,
        completionNotes: invoice.notes,
      );
      if (!completed) {
        _errorMessage ??= 'Could not complete job before saving invoice.';
        return false;
      }
    }
    if (_invoices[order.id]?.isPaid == true) {
      _errorMessage = 'Invoice has already been paid.';
      return false;
    }
    _invoices[invoice.orderId] = invoice;
    order.paymentStatus = 'Invoice Sent';
    order.paymentMethod = null;
    _invoiceDrafts.remove(order.id);
    notifyListeners();
    return true;
  }

  /// Update provider online/offline availability via `PATCH /api/provider/online-status`
  Future<bool> toggleOnlineStatus(bool isOnline) async {
    final previous = _isOnline;
    _isOnline = isOnline;
    notifyListeners();

    try {
      if (!ApiConfig.frontendDemoMode) {
        await _apiClient.patch(
          ApiConfig.providerOnlineStatus,
          body: {'isOnline': isOnline},
        );
      }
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
