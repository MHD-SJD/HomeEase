import 'package:flutter/material.dart';

import '../components/nav_bar.dart';
import '../models/customer_order.dart';
import '../models/kyc_model.dart';
import '../routers/app_routes.dart';
import '../services/auth_service.dart';
import '../services/kyc_service.dart';
import '../services/order_service.dart';
import '../services/wallet_service.dart';
import '../services/language_service.dart';
import '../components/top_up_wallet_modal.dart';
import '../components/language_selection_dialog.dart';
import '../theme/app_colors.dart';
import 'job_details_page.dart';
import 'my_jobs.dart';
import 'order_list_detail_page.dart';
import 'requests.dart';
import 'submit_quotation_page.dart';
import 'kyc/verified_profile_page.dart';
import '../components/service_request_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.title = 'Provider Dashboard'});

  final String title;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  String get _providerName {
    final name = KycService().data.personal.fullName.trim();
    return name.isNotEmpty ? name : 'Service Provider';
  }

  String get _providerRole {
    final categories = KycService().data.skills.selectedCategories;
    if (categories.isNotEmpty) {
      return categories.join(' • ');
    }
    return 'Home Service Provider';
  }

  final OrderService _orderService = OrderService();
  bool get _isOnline => _orderService.isOnline;
  String _orderFilter = 'All';
  final WalletService _walletService = WalletService.instance;
  String _earningsHistoryFilter = 'All';

  List<CustomerOrder> get _orders => _orderService.orders;

  @override
  void initState() {
    super.initState();
    KycService().addListener(_onServiceChange);
    OrderService().addListener(_onServiceChange);
    WalletService.instance.addListener(_onServiceChange);
    LanguageService.instance.addListener(_onServiceChange);
    OrderService().fetchOrders();
    KycService().fetchKycProfile();
  }

  @override
  void dispose() {
    KycService().removeListener(_onServiceChange);
    OrderService().removeListener(_onServiceChange);
    WalletService.instance.removeListener(_onServiceChange);
    LanguageService.instance.removeListener(_onServiceChange);
    super.dispose();
  }

  void _onServiceChange() {
    if (mounted) setState(() {});
  }

  int get _totalJobs =>
      _orders.where((o) => o.status == OrderStatus.completed).length;
  int get _todayJobs => _orders
      .where(
        (o) =>
            o.time.toLowerCase().contains('today') &&
            (o.status == OrderStatus.accepted ||
                o.status == OrderStatus.inProgress),
      )
      .length;
  String get _todayJobsSubtitle {
    final todayList = _orders
        .where(
          (o) =>
              o.time.toLowerCase().contains('today') &&
              (o.status == OrderStatus.accepted ||
                  o.status == OrderStatus.inProgress),
        )
        .toList();
    if (todayList.isNotEmpty) {
      final first = todayList.first;
      return '${first.timeOnly} (${first.timePeriod})';
    }
    return 'Scheduled today';
  }
  int get _upcomingBookings => _orders
      .where(
        (o) =>
            o.status == OrderStatus.accepted ||
            o.status == OrderStatus.inProgress,
      )
      .length;
  int get _pendingRequests =>
      _orders.where((o) => o.status == OrderStatus.pending).length;
  int get _immediatePendingRequests => _orders
      .where((o) => o.status == OrderStatus.pending && o.isImmediate)
      .length;
  List<CustomerOrder> get _todayAndImmediateOrders {
    final now = DateTime.now();
    return _orders.where((order) {
      final isToday = order.time.toLowerCase().contains('today') ||
          order.isScheduledOn(now);
      return isToday || order.isImmediate;
    }).toList();
  }
  String get _earnings {
    final completedTotal = _orders
        .where((o) => o.status == OrderStatus.completed)
        .fold(0.0, (sum, o) => sum + o.numericAmount);
    return '\$${(completedTotal > 0 ? completedTotal : 1420.0).toStringAsFixed(0)}';
  }

  void _acceptOrder(CustomerOrder order) async {
    await OrderService().acceptOrder(order);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Order from ${order.clientName} accepted! Added to Today\'s Schedule.',
        ),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: Colors.white,
          onPressed: () {
            OrderService().updateOrderStatus(order, OrderStatus.pending);
          },
        ),
      ),
    );
  }

  void _declineOrder(CustomerOrder order) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline Request?'),
        content: Text(
          'Are you sure you want to decline the request from ${order.clientName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(ctx);
              await OrderService().declineOrder(order);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Order from ${order.clientName} declined.'),
                  backgroundColor: Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Decline', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showOrderDetails(CustomerOrder order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            top: 16,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Order ID: #${order.id}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    _buildStatusBadge(order.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  order.serviceType,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                // Customer Information Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: Colors.indigo.shade100,
                            child: Text(
                              order.clientName.substring(0, 1),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.indigo.shade800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.clientName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  order.clientPhone,
                                  style: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: Colors.indigo,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              order.clientAddress,
                              style: TextStyle(
                                color: Colors.grey.shade800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 18,
                            color: Colors.indigo,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            order.time,
                            style: TextStyle(
                              color: Colors.grey.shade800,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Problem / Requirements Description
                const Text(
                  'Customer Problem & Notes',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade50.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.indigo.shade100),
                  ),
                  child: Text(
                    order.description,
                    style: TextStyle(
                      color: Colors.grey.shade800,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Amount
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Estimated Fee',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      order.amount,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Action Buttons
                if (order.status == OrderStatus.pending) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _declineOrder(order);
                          },
                          child: const Text('Decline'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryGreen,
                            side: const BorderSide(color: AppColors.primaryGreen),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SubmitQuotationPage(order: order),
                              ),
                            ).then((_) => setState(() {}));
                          },
                          child: const Text('Quote'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _acceptOrder(order);
                          },
                          child: const Text('Accept'),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryGreen,
                            side: const BorderSide(color: AppColors.primaryGreen),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.manage_accounts_rounded, size: 18),
                          label: const Text('Job Lifecycle'),
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => JobDetailsPage(order: order),
                              ),
                            ).then((_) => setState(() {}));
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(OrderStatus status) {
    Color bg;
    Color text;
    String label;

    switch (status) {
      case OrderStatus.pending:
        bg = const Color(0xFFFEF3C7);
        text = const Color(0xFFB45309);
        label = 'Pending Request';
        break;
      case OrderStatus.accepted:
        bg = AppColors.lightMint;
        text = AppColors.primaryGreen;
        label = 'Accepted';
        break;
      case OrderStatus.inProgress:
        bg = AppColors.softSage.withValues(alpha: 0.25);
        text = AppColors.richForest;
        label = 'In Progress';
        break;
      case OrderStatus.completed:
        bg = AppColors.lightMint;
        text = AppColors.primaryGreen;
        label = 'Completed';
        break;
      case OrderStatus.declined:
        bg = Colors.red.shade50;
        text = Colors.red.shade800;
        label = 'Declined';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: text.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: text,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: _currentIndex == 0
          ? null
          : AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              title: Text(_getTitleForIndex(_currentIndex)),
              actions: [
                IconButton(
                  icon: const Icon(Icons.language_rounded),
                  tooltip: 'Change Language / භාෂාව / மொழி',
                  onPressed: () => LanguageSelectionModal.show(context),
                ),
                IconButton(
                  icon: const Icon(Icons.verified_user_outlined),
                  tooltip: 'KYC Verification',
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.kycStatus);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.logout_rounded),
                  tooltip: 'Sign Out',
                  onPressed: () {
                    AuthService().logout();
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.login,
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
      body: SafeArea(
        top: _currentIndex == 0,
        bottom: false,
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildHomeDashboard(theme),
            RequestsPage(
              orders: _orders,
              onOrderAccepted: (order) {
                setState(() {});
              },
              onOrderDeclined: (order) {
                setState(() {});
              },
            ),
            MyJobsPage(
              orders: _orders,
              showAppBar: false,
              onOrderUpdated: (order) {
                setState(() {});
              },
            ),
            _buildEarningsTab(theme),
            _buildProfileTab(theme),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }

  String _getTitleForIndex(int index) {
    switch (index) {
      case 1:
        return LanguageService.tr('nav_requests');
      case 2:
        return LanguageService.tr('nav_jobs');
      case 3:
        return LanguageService.tr('nav_earnings');
      case 4:
        return LanguageService.tr('nav_profile');
      case 0:
      default:
        return widget.title;
    }
  }

  // Tab 0: Home Dashboard
  Widget _buildHomeDashboard(ThemeData theme) {
    final baseOrders = _todayAndImmediateOrders;

    final filteredOrders =
        baseOrders.where((order) {
          if (_orderFilter == 'Pending') {
            return order.status == OrderStatus.pending;
          }
          if (_orderFilter == 'Accepted') {
            return order.status == OrderStatus.accepted;
          }
          return true;
        }).toList()..sort((a, b) {
          // Prioritize Immediate works at the top
          if (a.isImmediate != b.isImmediate) {
            return a.isImmediate ? -1 : 1;
          }
          if (_orderFilter == 'All') {
            final pA = a.status == OrderStatus.pending ? 0 : 1;
            final pB = b.status == OrderStatus.pending ? 0 : 1;
            if (pA != pB) return pA.compareTo(pB);
          }
          return b.createdAt.compareTo(a.createdAt);
        });
    final displayedOrders = filteredOrders.take(3).toList();
    final todayImmediatePending =
        baseOrders.where((o) => o.status == OrderStatus.pending).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Provider Welcome Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18.0),
            decoration: BoxDecoration(
              gradient: AppColors.welcomeGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.deepEvergreen.withValues(alpha: 0.32),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.lightMint,
                          child: Text(
                            _providerName.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.deepEvergreen,
                            ),
                          ),
                        ),
                        if (KycService().data.status == KycStatus.approved)
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              size: 10,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Welcome back,',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _providerName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (KycService().data.status ==
                                  KycStatus.approved) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 20,
                                  color: Color(0xFF4ADE80),
                                ),
                              ] else ...[
                                const SizedBox(width: 4),
                                const Text(
                                  ' 👋',
                                  style: TextStyle(fontSize: 18),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _providerRole,
                            style: TextStyle(
                              color: AppColors.lightMint.withValues(alpha: 0.9),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => LanguageSelectionModal.show(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.language_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              LanguageService.instance.currentLanguage.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _currentIndex = 4;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text(
                              'Profile',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        AuthService().logout();
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          AppRoutes.login,
                          (route) => false,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _isOnline
                                  ? const Color(0xFF4ADE80)
                                  : Colors.grey,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isOnline
                                ? 'Active • Receiving Customer Orders'
                                : 'Offline • Paused',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(context, AppRoutes.availability);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.lightMint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.tune_rounded, size: 12, color: AppColors.deepEvergreen),
                              SizedBox(width: 4),
                              Text(
                                'Manage Hours',
                                style: TextStyle(
                                  color: AppColors.deepEvergreen,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Immediate / Emergency Works Quick Toggle Card
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _orderService.isImmediateWorkActive
                        ? const Color(0xFFFEF3C7)
                        : Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _orderService.isImmediateWorkActive
                          ? const Color(0xFFF59E0B)
                          : Colors.white.withValues(alpha: 0.25),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: _orderService.isImmediateWorkActive
                                  ? const Color(0xFFD97706)
                                  : Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.bolt_rounded,
                              size: 15,
                              color: _orderService.isImmediateWorkActive
                                  ? Colors.white
                                  : Colors.white70,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    _orderService.isImmediateWorkActive
                                        ? 'Immediate Works: ACTIVE'
                                        : 'Immediate Works: OFF',
                                    style: TextStyle(
                                      color: _orderService.isImmediateWorkActive
                                          ? const Color(0xFF92400E)
                                          : Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (_orderService.isImmediateWorkActive) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDC2626),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        '⚡ Rapid 30m',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 1),
                              Text(
                                _orderService.isImmediateWorkActive
                                    ? 'Ready for urgent customer dispatch'
                                    : 'Switch on to accept emergency calls',
                                style: TextStyle(
                                  color: _orderService.isImmediateWorkActive
                                      ? const Color(0xFFB45309)
                                      : Colors.white.withValues(alpha: 0.75),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Switch(
                        value: _orderService.isImmediateWorkActive,
                        activeThumbColor: Colors.white,
                        activeTrackColor: const Color(0xFFF59E0B),
                        inactiveThumbColor: Colors.grey.shade400,
                        inactiveTrackColor: Colors.white.withValues(alpha: 0.3),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (val) {
                          setState(() {
                            _orderService.toggleImmediateWork(val);
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                val
                                    ? '⚡ Immediate Works Mode is now ACTIVE! Homeowners nearby can book you for emergency requests.'
                                    : 'Immediate Works Mode paused.',
                              ),
                              backgroundColor: val
                                  ? const Color(0xFFD97706)
                                  : AppColors.deepEvergreen,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // KYC Status Banner (only shown if not yet verified/approved)
          if (KycService().data.status != KycStatus.approved) ...[
            _buildKycStatusBanner(theme),
            const SizedBox(height: 20),
          ],

          // 2. Quick Actions & Performance Hub (Full Screen Modern UI)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Quick Actions & Hub',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.lightMint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'Live Requests',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.deepEvergreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Highest Priority Hero Card: Pending Customer Orders & Requests
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () {
                setState(() {
                  _currentIndex = 1; // Direct jump to Pending Requests Tab
                });
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFEF3C7), Color(0xFFFFFBEB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _pendingRequests > 0
                        ? const Color(0xFFF59E0B)
                        : Colors.amber.shade200,
                    width: _pendingRequests > 0 ? 1.8 : 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFD97706).withValues(alpha: 0.14),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B)
                                .withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.pending_actions_rounded,
                            color: Color(0xFFB45309),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'PENDING REQUESTS',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (_immediatePendingRequests > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDC2626),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.bolt_rounded,
                                            size: 11,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 2),
                                          Text(
                                            '$_immediatePendingRequests Immediate',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else if (_pendingRequests > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFD97706),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$_pendingRequests New',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _immediatePendingRequests > 0 ? '$_pendingRequests Orders Waiting ($_immediatePendingRequests Immediate)' : '$_pendingRequests Customer Orders Waiting',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkForest,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _pendingRequests > 0
                          ? 'New incoming service orders require your immediate confirmation. Tap here to review, accept or schedule quotes.'
                          : 'No pending requests right now. You are fully up to date and ready for new customer bookings.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.brown.shade800,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _currentIndex =
                                1; // Direct jump to Pending Requests Tab
                          });
                        },
                        icon: const Icon(
                          Icons.assignment_turned_in_outlined,
                          size: 16,
                        ),
                        label: Text(
                          _pendingRequests > 0
                              ? 'Respond to Requests ($_pendingRequests) →'
                              : 'View All Requests →',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Secondary Quick Actions (2x2 modern responsive layout: Today's Jobs, Bookings, Total Completed, My Earnings)
          Row(
            children: [
              // 1. Today's Jobs Card
              Expanded(
                child: _QuickActionCard(
                  title: "Today's Jobs",
                  value: '$_todayJobs',
                  subtitle: _todayJobsSubtitle,
                  icon: Icons.event_available_rounded,
                  iconColor: AppColors.primaryGreen,
                  iconBgColor: AppColors.lightMint,
                  badge: _todayJobs > 0 ? 'Active' : null,
                  badgeColor: const Color(0xFF10B981),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const OrderListDetailPage(
                          viewType: OrderListViewType.todayJobs,
                        ),
                      ),
                    ).then((_) => setState(() {}));
                  },
                ),
              ),
              const SizedBox(width: 12),

              // 2. Bookings Card (Upcoming confirmed appointments)
              Expanded(
                child: _QuickActionCard(
                  title: 'Bookings',
                  value: '$_upcomingBookings',
                  subtitle: 'Upcoming visits',
                  icon: Icons.calendar_month_rounded,
                  iconColor: const Color(0xFF0284C7),
                  iconBgColor: const Color(0xFFE0F2FE),
                  badge: 'Forward',
                  badgeColor: const Color(0xFF0284C7),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const OrderListDetailPage(
                          viewType: OrderListViewType.upcomingBookings,
                        ),
                      ),
                    ).then((_) => setState(() {}));
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // 3. Total Completed Jobs Card
              Expanded(
                child: _QuickActionCard(
                  title: 'Total Completed',
                  value: '$_totalJobs',
                  subtitle: 'Delivered orders',
                  icon: Icons.task_alt_rounded,
                  iconColor: const Color(0xFF16A34A),
                  iconBgColor: const Color(0xFFDCFCE7),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const OrderListDetailPage(
                          viewType: OrderListViewType.completedJobs,
                        ),
                      ),
                    ).then((_) => setState(() {}));
                  },
                ),
              ),
              const SizedBox(width: 12),

              // 4. My Earnings Card
              Expanded(
                child: _QuickActionCard(
                  title: 'My Earnings',
                  value: _earnings,
                  subtitle: 'Payout balance',
                  icon: Icons.account_balance_wallet_rounded,
                  iconColor: AppColors.deepEvergreen,
                  iconBgColor: const Color(0xFFD1FAE5),
                  onTap: () {
                    setState(() {
                      _currentIndex = 3; // Direct jump to Earnings Tab with payout amounts
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 3. Service Requests Section (Today & Immediate Works Only)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    "Service Requests",
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (todayImmediatePending > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$todayImmediatePending New',
                        style: const TextStyle(
                          color: Color(0xFFB45309),
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _currentIndex = 1;
                  });
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryGreen,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View All',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.arrow_forward_ios_rounded, size: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Filter Chips (reflecting Today & Immediate requests)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All', baseOrders.length),
                const SizedBox(width: 8),
                _buildFilterChip('Pending', todayImmediatePending),
                const SizedBox(width: 8),
                _buildFilterChip(
                  'Accepted',
                  baseOrders.where((o) => o.status == OrderStatus.accepted).length,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Orders List
          if (filteredOrders.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 40,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No today or immediate requests found for "$_orderFilter"',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                ],
              ),
            )
          else ...[
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayedOrders.length,
              itemBuilder: (context, index) {
                final order = displayedOrders[index];
                return ServiceRequestCard(
                  key: ValueKey(order.id),
                  order: order,
                  isLatest: index == 0 && order.status == OrderStatus.pending,
                  onViewDetails: () => _showOrderDetails(order),
                  onAccept: order.status == OrderStatus.pending
                      ? () => _acceptOrder(order)
                      : null,
                  onDecline: order.status == OrderStatus.pending
                      ? () => _declineOrder(order)
                      : null,
                );
              },
            ),
            if (filteredOrders.length > displayedOrders.length) ...[
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    side: const BorderSide(
                      color: AppColors.softSage,
                      width: 1.2,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _currentIndex = 1;
                    });
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: Text(
                    'View All ${filteredOrders.length} ${_orderFilter == "All" ? "Service" : _orderFilter} Requests →',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildKycStatusBanner(ThemeData theme) {
    final kyc = KycService();
    final data = kyc.data;
    final status = data.status;

    // Do not show banner once KYC verification is verified/approved
    if (status == KycStatus.approved) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: status == KycStatus.approved
              ? const Color(0xFF10B981)
              : status.color.withValues(alpha: 0.4),
          width: status == KycStatus.approved ? 1.5 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: status.color.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Icon + Status Badge + Status Action
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: status.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(status.icon, color: status.color, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            status == KycStatus.approved
                                ? 'KYC VERIFIED PROVIDER'
                                : status == KycStatus.pendingReview ||
                                      status == KycStatus.underReview
                                ? 'VERIFICATION PENDING'
                                : 'PROVIDER VERIFICATION',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                              color: status.color,
                            ),
                          ),
                          if (status == KycStatus.approved) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified_rounded,
                              size: 14,
                              color: Color(0xFF10B981),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        status == KycStatus.approved
                            ? 'Identity & Trade Credentials Verified'
                            : status == KycStatus.pendingReview
                            ? 'Application Under Compliance Review'
                            : status == KycStatus.actionRequired
                            ? 'Action Required on Uploaded Documents'
                            : 'Identity Verification Required',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkForest,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.kycStatus);
                  },
                  child: const Text(
                    'Status Details',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Middle Description / Saved details preview
            if (status == KycStatus.approved) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.lightMint.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.softSage.withValues(alpha: 0.6),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.badge_outlined,
                          size: 15,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Verified Provider: ${data.personal.fullName}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkForest,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          data.personal.contactNumber,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.email_outlined,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            data.personal.email,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade800,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Address: ${data.address.permanentAddressLine1}${data.address.permanentAddressLine2.isNotEmpty ? ', ${data.address.permanentAddressLine2}' : ''}, ${data.address.city}, ${data.address.district}, ${data.address.province}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Service Areas: ${data.address.coverageAreas.join(", ")}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.handyman_outlined,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Categories: ${data.skills.selectedCategories.join(", ")} (${data.skills.yearsOfExperience})',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (data.skills.specializations.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.stars_outlined,
                            size: 14,
                            color: AppColors.primaryGreen,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Skills: ${data.skills.specializations.join(", ")}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (data.skills.bio.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.notes_rounded,
                            size: 14,
                            color: AppColors.primaryGreen,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Bio: ${data.skills.bio}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade800,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 12,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Sensitive credentials (NIC documents and Bank accounts) are encrypted and kept private.',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.kycProfile);
                      },
                      icon: const Icon(Icons.verified_user_rounded, size: 16),
                      label: const Text(
                        'View Verified Details',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (status == KycStatus.pendingReview ||
                status == KycStatus.underReview) ...[
              Text(
                'Your KYC application submitted on ${data.submittedAt != null ? "${data.submittedAt!.year}-${data.submittedAt!.month.toString().padLeft(2, '0')}-${data.submittedAt!.day.toString().padLeft(2, '0')}" : "today"} is currently queued. You can simulate approval below for testing:',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _currentIndex = 4;
                        });
                      },
                      child: const Text(
                        'View Submitted Details',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        kyc.approveDemo();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Simulated KYC Approval activated [Frontend Demo].',
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text(
                        'Approve [Demo]',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (status == KycStatus.actionRequired) ...[
              Text(
                data.actionRequiredReason ??
                    'Please re-upload your NIC documents.',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.red.shade800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.kycDocuments);
                  },
                  icon: const Icon(Icons.upload_file_rounded, size: 16),
                  label: const Text(
                    'Update Documents Now',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
            ] else ...[
              Text(
                'Complete verification to unlock high-value bookings and activate your direct bank payouts.',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.kycIntro);
                  },
                  icon: const Icon(Icons.verified_user_outlined, size: 16),
                  label: Text(
                    status == KycStatus.draft
                        ? 'Resume KYC Verification'
                        : 'Start KYC Verification',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, int count) {
    final isSelected = _orderFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _orderFilter = label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.lightMint : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryGreen
                : const Color(0xFFD1D5DB),
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              const Icon(Icons.check, size: 14, color: AppColors.primaryGreen),
              const SizedBox(width: 4),
            ],
            Text(
              '$label ($count)',
              style: TextStyle(
                color: isSelected
                    ? AppColors.darkForest
                    : const Color(0xFF4B5563),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tab 3: Earnings & Provider Wallet Tab
  Widget _buildEarningsTab(ThemeData theme) {
    final wallet = _walletService;
    final completedOrders =
        _orders.where((o) => o.status == OrderStatus.completed).toList();
    final pendingPayout = completedOrders.fold(
      0.0,
      (sum, o) => sum + (o.numericAmount * 0.9),
    );
    final totalRevenue = completedOrders.fold(
      0.0,
      (sum, o) => sum + o.numericAmount,
    );

    final walletTxns = wallet.transactions;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Provider Money Wallet Card (Deposit & Platform Fees) ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0B2B26), Color(0xFF163832)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.softSage.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.darkForest.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.lightMint.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: AppColors.lightMint,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          LanguageService.tr('provider_wallet'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF34D399), size: 12),
                          const SizedBox(width: 4),
                          Text(
                            LanguageService.tr('active_deposit'),
                            style: const TextStyle(color: Color(0xFF34D399), fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    const Text(
                      'LKR ',
                      style: TextStyle(
                        color: AppColors.lightMint,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      wallet.formattedWalletBalance,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  LanguageService.tr('wallet_desc'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () => TopUpWalletModal.show(context),
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                    label: Text(
                      LanguageService.tr('top_up_wallet'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.lightMint,
                      foregroundColor: AppColors.deepEvergreen,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Quick Deposit Channels (eZ Cash, Reload, Bank Card, Slip) ──
          Row(
            children: [
              Expanded(
                child: _buildQuickTopUpChannel(
                  title: 'eZ Cash',
                  subtitle: 'Instant Dialog',
                  icon: Icons.flash_on_rounded,
                  color: const Color(0xFFF59E0B),
                  onTap: () => TopUpWalletModal.show(context, initialMethod: 'ezCash'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQuickTopUpChannel(
                  title: 'Reload',
                  subtitle: 'Carrier SIM',
                  icon: Icons.phone_android_rounded,
                  color: const Color(0xFF0284C7),
                  onTap: () => TopUpWalletModal.show(context, initialMethod: 'reload'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQuickTopUpChannel(
                  title: 'Bank Card',
                  subtitle: 'Visa / MC',
                  icon: Icons.credit_card_rounded,
                  color: const Color(0xFF10B981),
                  onTap: () => TopUpWalletModal.show(context, initialMethod: 'card'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQuickTopUpChannel(
                  title: 'Bank Slip',
                  subtitle: 'CEFT / Slip',
                  icon: Icons.account_balance_rounded,
                  color: const Color(0xFF6366F1),
                  onTap: () => TopUpWalletModal.show(context, initialMethod: 'bank'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // ── 2. Available for Payout (Job Earnings Section) ──────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: AppColors.welcomeGradient,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.deepEvergreen.withValues(alpha: 0.32),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Available for Payout',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_clock_rounded, size: 12, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'Weekly Auto-Payout',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'LKR ${(pendingPayout > 0 ? pendingPayout : 1278.0).toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                const Divider(color: Colors.white24, height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gross Lifetime Earned',
                          style: TextStyle(
                            color: AppColors.lightMint.withValues(alpha: 0.85),
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'LKR ${(totalRevenue > 0 ? totalRevenue : 1420.0).toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.lightMint,
                        foregroundColor: AppColors.deepEvergreen,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.account_balance_rounded, size: 16),
                      label: const Text(
                        'Request Payout',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      onPressed: () => _showRequestPayoutModal(context, pendingPayout > 0 ? pendingPayout : 1278.0),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Payout Breakdown Metrics
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 16),
                          SizedBox(width: 6),
                          Text('Completed', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${completedOrders.length} Orders',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.percent_rounded, color: Color(0xFF3B82F6), size: 16),
                          SizedBox(width: 6),
                          Text('Platform Fee', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '10% per job',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF3B82F6)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── 3. Combined Activity & Payout History ────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Wallet & Payment History',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              Text(
                '${walletTxns.length + completedOrders.length} records',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // History Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildHistoryFilterChip('All Records', 'All'),
                const SizedBox(width: 8),
                _buildHistoryFilterChip('Wallet Top-Ups', 'Wallet'),
                const SizedBox(width: 8),
                _buildHistoryFilterChip('Job Earnings', 'Orders'),
                const SizedBox(width: 8),
                _buildHistoryFilterChip('Payouts', 'Payouts'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // History Items
          if (_earningsHistoryFilter == 'Orders') ...[
            _buildOrdersHistoryList(completedOrders),
          ] else if (_earningsHistoryFilter == 'Wallet') ...[
            _buildWalletTxnsList(walletTxns.where((t) => t.type == WalletTxnType.topUp).toList()),
          ] else if (_earningsHistoryFilter == 'Payouts') ...[
            _buildWalletTxnsList(walletTxns.where((t) => t.type == WalletTxnType.payout).toList()),
          ] else ...[
            // All Activity: Combined List
            _buildCombinedHistoryList(walletTxns, completedOrders),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildQuickTopUpChannel({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.darkForest,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryFilterChip(String label, String value) {
    final isSelected = _earningsHistoryFilter == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? Colors.white : AppColors.darkForest,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.primaryGreen,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: isSelected ? AppColors.primaryGreen : Colors.grey.shade300,
      ),
      onSelected: (_) => setState(() => _earningsHistoryFilter = value),
    );
  }

  Widget _buildWalletTxnsList(List<WalletTransaction> txns) {
    if (txns.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Column(
          children: [
            Icon(Icons.account_balance_wallet_outlined, size: 36, color: Colors.grey),
            SizedBox(height: 8),
            Text('No transactions found in this category.', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: txns.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final txn = txns[index];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: txn.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(txn.icon, color: txn.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      txn.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.darkForest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${txn.method} • ${txn.dateTime}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 11,
                      ),
                    ),
                    if (txn.referenceNumber != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Ref: ${txn.referenceNumber}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontFamily: 'monospace',
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${txn.isCredit ? '+' : '-'} LKR ${txn.amount.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: txn.isCredit ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: txn.status == 'Completed'
                          ? const Color(0xFFD1FAE5)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      txn.status,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: txn.status == 'Completed'
                            ? const Color(0xFF065F46)
                            : const Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOrdersHistoryList(List<CustomerOrder> orders) {
    if (orders.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Column(
          children: [
            Icon(Icons.receipt_long_outlined, size: 36, color: Colors.grey),
            SizedBox(height: 8),
            Text('No completed order payouts yet.', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final order = orders[index];
        return InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => JobDetailsPage(order: order),
              ),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppColors.lightMint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primaryGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.serviceType,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.darkForest,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${order.clientName} • ${order.time}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      order.amount,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    const Text(
                      'Paid via Card',
                      style: TextStyle(fontSize: 10, color: Color(0xFF10B981), fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCombinedHistoryList(
    List<WalletTransaction> walletTxns,
    List<CustomerOrder> completedOrders,
  ) {
    return Column(
      children: [
        _buildWalletTxnsList(walletTxns),
        if (completedOrders.isNotEmpty) ...[
          const SizedBox(height: 10),
          _buildOrdersHistoryList(completedOrders),
        ],
      ],
    );
  }

  void _showRequestPayoutModal(BuildContext context, double maxAmount) {
    final payoutCtrl = TextEditingController(text: maxAmount.toStringAsFixed(0));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Request Payout to Bank',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Available earnings: LKR ${maxAmount.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.lightMint.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.softSage.withValues(alpha: 0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.account_balance_rounded, color: AppColors.deepEvergreen, size: 24),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Commercial Bank of Ceylon',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.deepEvergreen),
                          ),
                          Text(
                            'A/C: •••• 9102 • Kasun Bandara',
                            style: TextStyle(fontSize: 11, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.verified_rounded, color: Color(0xFF10B981), size: 18),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Payout Amount (LKR)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkForest),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: payoutCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  prefixText: 'LKR  ',
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    final amt = double.tryParse(payoutCtrl.text.trim()) ?? 0;
                    if (amt <= 0) return;
                    _walletService.requestPayout(
                      amount: amt,
                      bankName: 'Commercial Bank of Ceylon',
                      accountNumber: '•••• 9102',
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Payout request of LKR ${amt.toStringAsFixed(2)} submitted! Funds will transfer within 24 hours.',
                        ),
                        backgroundColor: AppColors.primaryGreen,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Confirm & Transfer Funds', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Tab 4: Profile Tab (Delegated to VerifiedProfilePage with live KYC details)
  Widget _buildProfileTab(ThemeData theme) {
    return const VerifiedProfilePage(showAppBar: false);
  }
}

class _QuickActionCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String? badge;
  final Color? badgeColor;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    this.badge,
    this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 18),
                  ),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: (badgeColor ?? iconColor).withValues(
                          alpha: 0.15,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badge!,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: badgeColor ?? iconColor,
                        ),
                      ),
                    )
                  else
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.grey.shade400,
                      size: 18,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
