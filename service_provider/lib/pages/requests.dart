import 'package:flutter/material.dart';
import '../components/service_request_card.dart';
import '../models/customer_order.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import 'job_details_page.dart';
import 'submit_quotation_page.dart';

enum RequestSortOption {
  newest,
  oldest,
  highestPrice,
  lowestPrice,
}

class RequestsPage extends StatefulWidget {
  final List<CustomerOrder>? orders;
  final ValueChanged<CustomerOrder>? onOrderAccepted;
  final ValueChanged<CustomerOrder>? onOrderDeclined;
  final bool showAppBar;

  const RequestsPage({
    super.key,
    this.orders,
    this.onOrderAccepted,
    this.onOrderDeclined,
    this.showAppBar = false,
  });

  @override
  State<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestsPage> {
  late List<CustomerOrder> _ordersList;
  String _selectedFilter = 'All';
  String _searchQuery = '';
  RequestSortOption _sortOption = RequestSortOption.newest;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ordersList = widget.orders != null
        ? List<CustomerOrder>.from(widget.orders!)
        : CustomerOrder.getInitialOrders();
  }

  @override
  void didUpdateWidget(covariant RequestsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.orders != null) {
      _ordersList = List<CustomerOrder>.from(widget.orders!);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _allCount => _ordersList.length;
  int get _pendingCount => _ordersList.where((o) => o.status == OrderStatus.pending).length;
  int get _acceptedCount => _ordersList.where((o) => o.status == OrderStatus.accepted).length;
  int get _completedCount => _ordersList.where((o) => o.status == OrderStatus.completed).length;
  int get _declinedCount => _ordersList.where((o) => o.status == OrderStatus.declined).length;

  int _getStatusPriority(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.accepted:
        return 1;
      case OrderStatus.inProgress:
        return 2;
      case OrderStatus.completed:
        return 3;
      case OrderStatus.declined:
        return 4;
    }
  }

  List<CustomerOrder> _getFilteredAndSortedOrders() {
    final filtered = _ordersList.where((order) {
      // 1. Filter Tab
      final matchesFilter = switch (_selectedFilter) {
        'Pending' => order.status == OrderStatus.pending,
        'Accepted' => order.status == OrderStatus.accepted,
        'Completed' => order.status == OrderStatus.completed,
        'Declined' => order.status == OrderStatus.declined,
        _ => true,
      };

      if (!matchesFilter) return false;

      // 2. Search Query
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.trim().toLowerCase();
      return order.clientName.toLowerCase().contains(q) ||
          order.serviceType.toLowerCase().contains(q) ||
          order.clientAddress.toLowerCase().contains(q) ||
          order.id.toLowerCase().contains(q) ||
          order.description.toLowerCase().contains(q);
    }).toList();

    // 3. Sorting
    filtered.sort((a, b) {
      switch (_sortOption) {
        case RequestSortOption.newest:
          // Keep Pending on top if viewing All, then sort by newest date
          if (_selectedFilter == 'All') {
            final pA = _getStatusPriority(a.status);
            final pB = _getStatusPriority(b.status);
            if (pA != pB) return pA.compareTo(pB);
          }
          return b.createdAt.compareTo(a.createdAt);
        case RequestSortOption.oldest:
          return a.createdAt.compareTo(b.createdAt);
        case RequestSortOption.highestPrice:
          return b.numericAmount.compareTo(a.numericAmount);
        case RequestSortOption.lowestPrice:
          return a.numericAmount.compareTo(b.numericAmount);
      }
    });

    return filtered;
  }

  void _acceptOrder(CustomerOrder order) async {
    await OrderService().acceptOrder(order);
    if (!mounted) return;
    setState(() {});

    if (widget.onOrderAccepted != null) {
      widget.onOrderAccepted!(order);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Request from ${order.clientName} accepted! Moved to Accepted bookings.'),
        backgroundColor: AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: AppColors.lightMint,
          onPressed: () async {
            await OrderService().updateOrderStatus(order, OrderStatus.pending);
            if (!mounted) return;
            setState(() {});
            if (widget.onOrderAccepted != null) {
              widget.onOrderAccepted!(order);
            }
          },
        ),
      ),
    );
  }

  void _declineOrder(CustomerOrder order) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Decline Service Request?'),
        content: Text('Are you sure you want to decline the request from ${order.clientName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await OrderService().declineOrder(order);
              if (!mounted) return;
              setState(() {});
              if (widget.onOrderDeclined != null) {
                widget.onOrderDeclined!(order);
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Request from ${order.clientName} declined.'),
                  backgroundColor: const Color(0xFFDC2626),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Decline'),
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
                      'Request ID: #${order.id}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    _buildModalStatusBadge(order.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  order.serviceType,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
                const SizedBox(height: 16),

                // Customer Info Card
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
                            backgroundColor: AppColors.lightMint,
                            child: Text(
                              order.clientName.substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.deepEvergreen,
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
                                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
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
                          const Icon(Icons.location_on_outlined, size: 18, color: AppColors.primaryGreen),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              order.clientAddress,
                              style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.access_time_rounded, size: 18, color: AppColors.primaryGreen),
                          const SizedBox(width: 8),
                          Text(
                            order.time,
                            style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Problem Description
                const Text(
                  'Service Description & Notes',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.darkForest,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.lightMint.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.softSage.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    order.description,
                    style: TextStyle(color: Colors.grey.shade800, fontSize: 13, height: 1.4),
                  ),
                ),

                if (order.status == OrderStatus.completed && order.review != null) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Client Review & Rating',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.darkForest,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF9C3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFDE047)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, size: 18, color: Color(0xFFF59E0B)),
                            const SizedBox(width: 4),
                            Text(
                              '${order.rating ?? 5.0} / 5.0 Rating',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '"${order.review}"',
                          style: TextStyle(color: Colors.brown.shade800, fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                ],

                if (order.status == OrderStatus.declined && order.rejectionReason != null) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Decline Reason',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      order.rejectionReason!,
                      style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Estimated Fee
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Estimated Service Fee',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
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
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFDC2626)),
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
                            ).then((_) {
                              setState(() {
                                _ordersList = List<CustomerOrder>.from(OrderService().orders);
                              });
                            });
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
                            ).then((_) {
                              setState(() {
                                _ordersList = List<CustomerOrder>.from(OrderService().orders);
                              });
                            });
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

  Widget _buildModalStatusBadge(OrderStatus status) {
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
        bg = const Color(0xFFFEE2E2);
        text = const Color(0xFFB91C1C);
        label = 'Declined';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: text,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // 1. Clean Header
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'All Requests',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkForest,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.lightMint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$_allCount Total',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.deepEvergreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Text(
                'Manage your service bookings and incoming quotes',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          ),
          if (widget.showAppBar)
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: AppColors.darkForest),
              onPressed: () => Navigator.maybePop(context),
            ),
        ],
      ),
    );
  }

  // 2. Request Summary Metric Cards (All, Pending, Accepted, Completed)
  Widget _buildSummaryCounters() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: _buildMetricTile(
              label: 'All',
              count: _allCount,
              icon: Icons.list_alt_rounded,
              color: AppColors.darkForest,
              bgColor: const Color(0xFFF3F4F6),
              isSelected: _selectedFilter == 'All',
              onTap: () => setState(() => _selectedFilter = 'All'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildMetricTile(
              label: 'Pending',
              count: _pendingCount,
              icon: Icons.pending_actions_rounded,
              color: const Color(0xFFD97706),
              bgColor: const Color(0xFFFEF3C7),
              isSelected: _selectedFilter == 'Pending',
              onTap: () => setState(() => _selectedFilter = 'Pending'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildMetricTile(
              label: 'Accepted',
              count: _acceptedCount,
              icon: Icons.check_circle_outline_rounded,
              color: AppColors.primaryGreen,
              bgColor: AppColors.lightMint,
              isSelected: _selectedFilter == 'Accepted',
              onTap: () => setState(() => _selectedFilter = 'Accepted'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildMetricTile(
              label: 'Completed',
              count: _completedCount,
              icon: Icons.task_alt_rounded,
              color: const Color(0xFF2563EB),
              bgColor: const Color(0xFFEFF6FF),
              isSelected: _selectedFilter == 'Completed',
              onTap: () => setState(() => _selectedFilter = 'Completed'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required int count,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? bgColor : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFE5E7EB),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? color : const Color(0xFF4B5563),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // 3. Search and Sorting Bar
  Widget _buildSearchAndSortBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search customer name, service...',
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                    prefixIcon: const Icon(Icons.search, color: AppColors.primaryGreen, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF9FAFB),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<RequestSortOption>(
                tooltip: 'Sort Requests',
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                initialValue: _sortOption,
                onSelected: (option) {
                  setState(() {
                    _sortOption = option;
                  });
                },
                icon: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: const Icon(
                    Icons.sort_rounded,
                    color: AppColors.deepEvergreen,
                    size: 20,
                  ),
                ),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: RequestSortOption.newest,
                    child: Text('Newest First'),
                  ),
                  const PopupMenuItem(
                    value: RequestSortOption.oldest,
                    child: Text('Oldest First'),
                  ),
                  const PopupMenuItem(
                    value: RequestSortOption.highestPrice,
                    child: Text('Highest Amount'),
                  ),
                  const PopupMenuItem(
                    value: RequestSortOption.lowestPrice,
                    child: Text('Lowest Amount'),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Horizontal Filter Chips with Checkmark on Active Tab
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All', _allCount),
                const SizedBox(width: 8),
                _buildFilterChip('Pending', _pendingCount),
                const SizedBox(width: 8),
                _buildFilterChip('Accepted', _acceptedCount),
                const SizedBox(width: 8),
                _buildFilterChip('Completed', _completedCount),
                if (_declinedCount > 0) ...[
                  const SizedBox(width: 8),
                  _buildFilterChip('Declined', _declinedCount),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int count) {
    final isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.lightMint : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryGreen : const Color(0xFFD1D5DB),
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
                color: isSelected ? AppColors.darkForest : const Color(0xFF4B5563),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 4. Empty State
  Widget _buildEmptyState() {
    final isSearching = _searchQuery.isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.lightMint.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSearching ? Icons.search_off_rounded : Icons.inbox_outlined,
                size: 50,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isSearching
                  ? 'No matching requests found'
                  : 'No $_selectedFilter requests',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.darkForest,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isSearching
                  ? 'Try searching with a different customer name, keyword or category.'
                  : 'Requests under this category will show up here automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
            ),
            const SizedBox(height: 16),
            if (isSearching)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                  });
                },
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Clear Search Filter'),
              )
            else if (_selectedFilter != 'All')
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedFilter = 'All';
                  });
                },
                child: const Text('View All Requests'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredOrders = _getFilteredAndSortedOrders();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F7),
      body: Column(
        children: [
          _buildHeader(),
          _buildSummaryCounters(),
          _buildSearchAndSortBar(),
          Expanded(
            child: filteredOrders.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                    itemCount: filteredOrders.length,
                    itemBuilder: (context, index) {
                      final order = filteredOrders[index];
                      final isFirst = index == 0;

                      return ServiceRequestCard(
                        key: ValueKey(order.id),
                        order: order,
                        isLatest: isFirst && order.status == OrderStatus.pending,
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
          ),
        ],
      ),
    );
  }
}
