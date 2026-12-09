import 'package:flutter/material.dart';
import '../components/service_request_card.dart';
import '../models/customer_order.dart';
import '../services/order_service.dart';
import '../services/kyc_service.dart';
import '../theme/app_colors.dart';
import 'job_details_page.dart';
import 'submit_quotation_page.dart';
import 'kyc/service_skills_page.dart';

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

  // Mode: Skill-Matched only vs All Services
  bool _isSkillsMatchedOnly = true;
  String? _selectedSkillFilter;

  List<String> get _providerSkills => KycService().data.skills.selectedCategories;

  String? _getMatchingSkill(CustomerOrder order) {
    final skills = _providerSkills;
    final st = order.serviceType.toLowerCase();
    final desc = order.description.toLowerCase();

    for (final rawSkill in skills) {
      final s = rawSkill.toLowerCase();
      if (s.contains('plumb') &&
          (st.contains('plumb') ||
              st.contains('pipe') ||
              st.contains('leak') ||
              st.contains('tap') ||
              st.contains('water') ||
              st.contains('drain') ||
              st.contains('sink') ||
              desc.contains('pipe') ||
              desc.contains('leak') ||
              desc.contains('plumb') ||
              desc.contains('sump'))) {
        return rawSkill;
      }
      if ((s.contains('electr') || s.contains('wiring')) &&
          (st.contains('electr') ||
              st.contains('breaker') ||
              st.contains('wiring') ||
              st.contains('fan') ||
              st.contains('solar') ||
              st.contains('inverter') ||
              st.contains('light') ||
              st.contains('downlight') ||
              st.contains('fuse') ||
              st.contains('ev charger') ||
              desc.contains('breaker') ||
              desc.contains('electric') ||
              desc.contains('wiring') ||
              desc.contains('voltage') ||
              desc.contains('spotlight') ||
              desc.contains('charger'))) {
        return rawSkill;
      }
      if ((s.contains('ac') || s.contains('hvac') || s.contains('air cond')) &&
          (st.contains('ac') ||
              st.contains('air cond') ||
              st.contains('duct') ||
              desc.contains('ac') ||
              desc.contains('coil') ||
              desc.contains('cooling') ||
              desc.contains('gas refill'))) {
        return rawSkill;
      }
      if (s.contains('clean') &&
          (st.contains('clean') ||
              desc.contains('clean') ||
              desc.contains('sanitiz') ||
              desc.contains('wash'))) {
        return rawSkill;
      }
      if ((s.contains('carpenter') || s.contains('wood')) &&
          (st.contains('carpenter') ||
              st.contains('wood') ||
              st.contains('furniture') ||
              desc.contains('wood') ||
              desc.contains('furniture') ||
              desc.contains('pantry') ||
              desc.contains('cupboard'))) {
        return rawSkill;
      }
      if ((s.contains('nurse') ||
              s.contains('elder') ||
              s.contains('baby') ||
              s.contains('care')) &&
          (st.contains('nurse') ||
              st.contains('elder') ||
              st.contains('baby') ||
              st.contains('care') ||
              desc.contains('nurse') ||
              desc.contains('vitals') ||
              desc.contains('patient'))) {
        return rawSkill;
      }
      if (st.contains(s) || desc.contains(s)) {
        return rawSkill;
      }
    }
    return null;
  }

  bool _orderMatchesSkills(CustomerOrder order) {
    if (_selectedSkillFilter != null) {
      return _getMatchingSkill(order) == _selectedSkillFilter;
    }
    return _getMatchingSkill(order) != null;
  }

  @override
  void initState() {
    super.initState();
    _ordersList = widget.orders != null
        ? List<CustomerOrder>.from(widget.orders!)
        : CustomerOrder.getInitialOrders();
    _loadLiveOrders();
  }

  Future<void> _loadLiveOrders() async {
    try {
      final live = await OrderService().fetchOrders();
      if (live.isNotEmpty && mounted) {
        setState(() {
          _ordersList = List<CustomerOrder>.from(live);
        });
      }
    } catch (_) {}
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
  int get _matchedCount => _ordersList.where((o) => _getMatchingSkill(o) != null).length;

  int get _scopedCount =>
      _ordersList.where((o) => !_isSkillsMatchedOnly || _orderMatchesSkills(o)).length;

  int get _pendingCount => _ordersList
      .where((o) =>
          (!_isSkillsMatchedOnly || _orderMatchesSkills(o)) &&
          o.status == OrderStatus.pending)
      .length;

  int get _acceptedCount => _ordersList
      .where((o) =>
          (!_isSkillsMatchedOnly || _orderMatchesSkills(o)) &&
          o.status == OrderStatus.accepted)
      .length;

  int get _completedCount => _ordersList
      .where((o) =>
          (!_isSkillsMatchedOnly || _orderMatchesSkills(o)) &&
          o.status == OrderStatus.completed)
      .length;

  int get _declinedCount => _ordersList
      .where((o) =>
          (!_isSkillsMatchedOnly || _orderMatchesSkills(o)) &&
          o.status == OrderStatus.declined)
      .length;

  int _getStatusPriority(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.awaitingCustomer:
        return 1;
      case OrderStatus.accepted:
        return 2;
      case OrderStatus.inProgress:
        return 3;
      case OrderStatus.completed:
        return 4;
      case OrderStatus.declined:
        return 5;
    }
  }

  List<CustomerOrder> _getFilteredAndSortedOrders() {
    final filtered = _ordersList.where((order) {
      // 0. Skill-Match Filter
      if (_isSkillsMatchedOnly && !_orderMatchesSkills(order)) {
        return false;
      }

      // 1. Status Filter Tab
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
      case OrderStatus.awaitingCustomer:
        bg = const Color(0xFFEBF3FF);
        text = const Color(0xFF1E56A0);
        label = 'Awaiting Customer';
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
    final title = _isSkillsMatchedOnly ? 'Matched for You' : 'All Customer Services';
    final subtitle = _isSkillsMatchedOnly
        ? 'Showing requests matching: ${_providerSkills.join(", ")}'
        : 'Explore all customer service postings across Sri Lanka';
    final badgeLabel = _isSkillsMatchedOnly
        ? '$_scopedCount Skills Matched'
        : '$_allCount Total Requests';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkForest,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _isSkillsMatchedOnly
                            ? const Color(0xFFFFF4E0)
                            : AppColors.lightMint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _isSkillsMatchedOnly
                              ? const Color(0xFF5BC0DE)
                              : AppColors.softSage,
                        ),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: _isSkillsMatchedOnly
                              ? const Color(0xFF1C2541)
                              : AppColors.deepEvergreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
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

  // 1.5 Mode Switcher: Matched to My Skills vs All Services
  Widget _buildModeSwitcher() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _isSkillsMatchedOnly = true;
                  _selectedSkillFilter = null;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: _isSkillsMatchedOnly
                        ? AppColors.deepEvergreen
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: _isSkillsMatchedOnly
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.stars_rounded,
                        size: 16,
                        color: _isSkillsMatchedOnly
                            ? Colors.white
                            : const Color(0xFF475569),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Matched to My Skills ($_matchedCount)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _isSkillsMatchedOnly
                              ? Colors.white
                              : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _isSkillsMatchedOnly = false;
                  _selectedSkillFilter = null;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: !_isSkillsMatchedOnly
                        ? AppColors.deepEvergreen
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: !_isSkillsMatchedOnly
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.public_rounded,
                        size: 16,
                        color: !_isSkillsMatchedOnly
                            ? Colors.white
                            : const Color(0xFF475569),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'All Services ($_allCount)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: !_isSkillsMatchedOnly
                              ? Colors.white
                              : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 1.8 Skill Filter Chips & Banner (when in Matched mode)
  Widget _buildSkillFilterChips() {
    if (!_isSkillsMatchedOnly) {
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFF64748B)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Viewing all marketplace requests. Posts matching your skills are marked with ­ƒÄ».',
                  style: TextStyle(fontSize: 11, color: Color(0xFF475569)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_rounded, size: 14, color: Color(0xFFD97706)),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Filter by your registered skills:',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1C2541),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ServiceSkillsPage()),
                  ).then((_) => setState(() {}));
                },
                child: const Text(
                  '+ Manage Skills',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1C2541),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _selectedSkillFilter = null),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _selectedSkillFilter == null
                          ? const Color(0xFF1C2541)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _selectedSkillFilter == null
                            ? const Color(0xFF1C2541)
                            : const Color(0xFFCBD5E1),
                      ),
                    ),
                    child: Text(
                      'All My Skills (${_providerSkills.length})',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _selectedSkillFilter == null
                            ? Colors.white
                            : const Color(0xFF334155),
                      ),
                    ),
                  ),
                ),
                ..._providerSkills.map((skill) {
                  final isSel = _selectedSkillFilter == skill;
                  final count = _ordersList.where((o) => _getMatchingSkill(o) == skill).length;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedSkillFilter = isSel ? null : skill),
                    child: Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isSel ? const Color(0xFF1C2541) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSel
                              ? const Color(0xFF1C2541)
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            skill.toLowerCase().contains('plumb')
                                ? Icons.plumbing_rounded
                                : skill.toLowerCase().contains('electr')
                                    ? Icons.electrical_services_rounded
                                    : Icons.handyman_rounded,
                            size: 13,
                            color: isSel ? Colors.white : const Color(0xFF1C2541),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$skill ($count)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isSel ? Colors.white : const Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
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
              count: _scopedCount,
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
      backgroundColor: const Color(0xFFF4F7FB),
      body: Column(
        children: [
          _buildHeader(),
          _buildModeSwitcher(),
          _buildSkillFilterChips(),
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
                      final matchedSkill = _getMatchingSkill(order);

                      return ServiceRequestCard(
                        key: ValueKey(order.id),
                        order: order,
                        isSkillMatched: matchedSkill != null,
                        matchedSkillLabel: matchedSkill,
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
