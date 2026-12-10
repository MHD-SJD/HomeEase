import 'dart:async';

import 'package:flutter/material.dart';

import '../models/customer_job_post_model.dart';
import '../models/customer_order.dart';
import '../services/customer_job_post_service.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import 'send_post_quotation_page.dart';
import 'job_details_page.dart';
import 'job_schedule_page.dart';

class JobsPage extends StatefulWidget {
  final List<CustomerOrder>? orders;
  final ValueChanged<CustomerOrder>? onOrderAccepted;
  final ValueChanged<CustomerOrder>? onOrderDeclined;
  final bool showAppBar;
  final CustomerJobPostService? postService;
  final ValueNotifier<String?>? sectionNotifier;

  const JobsPage({
    super.key,
    this.orders,
    this.onOrderAccepted,
    this.onOrderDeclined,
    this.showAppBar = false,
    this.postService,
    this.sectionNotifier,
  });

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> with WidgetsBindingObserver {
  late final CustomerJobPostService _postService;
  final OrderService _orderService = OrderService();
  String _selectedCategory = 'All';
  String _searchQuery = '';
  String _selectedSection = 'Available';
  String _bookingTypeFilter = 'All'; // 'All', 'Quick', 'Personal'
  String _bookingStatusFilter = 'All'; // 'All', 'Pending', 'Active', 'Completed', 'Declined'
  String? _busyBookingId;
  final Set<String> _expandedPostIds = {};
  final Set<String> _expandedBookingIds = {};
  Timer? _refreshTimer;
  final TextEditingController _searchController = TextEditingController();

  final List<String> _categories = [
    'All',
    'Plumbing',
    'Electrical Repairs',
    'Air Conditioning',
    'Roof & Gutter Servicing',
    'Carpentry & Woodwork',
    'House Painting',
  ];

  @override
  void initState() {
    super.initState();
    _postService = widget.postService ?? CustomerJobPostService();
    _postService.addListener(_onServiceChange);
    _orderService.addListener(_onServiceChange);
    widget.sectionNotifier?.addListener(_onExternalSectionChange);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshAll());
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        unawaited(_refreshAll());
      }
    });
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _postService.refresh(),
      _orderService.fetchOrders(),
    ]);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refreshAll());
  }

  void _onExternalSectionChange() {
    final target = widget.sectionNotifier?.value;
    if (target != null && target.isNotEmpty && mounted) {
      _changeSection(target);
      widget.sectionNotifier?.value = null;
    }
  }

  @override
  void dispose() {
    widget.sectionNotifier?.removeListener(_onExternalSectionChange);
    _searchController.dispose();
    _postService.removeListener(_onServiceChange);
    _orderService.removeListener(_onServiceChange);
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _onServiceChange() {
    if (mounted) setState(() {});
  }

  List<CustomerOrder> get _allDirectBookings {
    final source = _orderService.orders.isNotEmpty
        ? _orderService.orders
        : (widget.orders ?? const <CustomerOrder>[]);
    final direct = source.where((o) => o.isDirectBooking).toList();
    int priority(OrderStatus s) => switch (s) {
      OrderStatus.pending => 0,
      OrderStatus.awaitingCustomer => 1,
      OrderStatus.inProgress => 2,
      OrderStatus.accepted => 3,
      OrderStatus.completed => 4,
      OrderStatus.declined => 5,
    };
    direct.sort((a, b) {
      final p = priority(a.status).compareTo(priority(b.status));
      if (p != 0) return p;
      return b.createdAt.compareTo(a.createdAt);
    });
    return direct;
  }

  int get _pendingDirectBookingsCount => _allDirectBookings
      .where((o) => o.status == OrderStatus.pending)
      .length;

  List<CustomerOrder> get _filteredDirectBookings {
    final q = _searchQuery.toLowerCase().trim();
    return _allDirectBookings.where((order) {
      final matchesCategory =
          _selectedCategory == 'All' ||
          order.serviceType.toLowerCase().contains(
            _selectedCategory.toLowerCase(),
          ) ||
          (order.jobTitle ?? '').toLowerCase().contains(
            _selectedCategory.toLowerCase(),
          );
      final matchesSearch =
          q.isEmpty ||
          order.clientName.toLowerCase().contains(q) ||
          order.serviceType.toLowerCase().contains(q) ||
          (order.jobTitle ?? '').toLowerCase().contains(q) ||
          order.description.toLowerCase().contains(q) ||
          order.clientAddress.toLowerCase().contains(q) ||
          (order.orderNumber ?? '').toLowerCase().contains(q);
      final matchesType = switch (_bookingTypeFilter) {
        'Quick' => order.isQuickBooking,
        'Personal' => !order.isQuickBooking,
        _ => true,
      };
      final matchesStatus = switch (_bookingStatusFilter) {
        'Pending' => order.status == OrderStatus.pending,
        'Active' =>
          order.status == OrderStatus.accepted ||
              order.status == OrderStatus.inProgress,
        'Completed' => order.status == OrderStatus.completed,
        'Declined' => order.status == OrderStatus.declined,
        _ => true,
      };
      return matchesCategory && matchesSearch && matchesType && matchesStatus;
    }).toList();
  }

  List<CustomerJobPost> get _filteredPosts {
    return _postService.posts.where((post) {
      final matchesCategory =
          _selectedCategory == 'All' ||
          post.category.toLowerCase().contains(_selectedCategory.toLowerCase());
      final q = _searchQuery.toLowerCase().trim();
      final matchesSearch =
          q.isEmpty ||
          post.title.toLowerCase().contains(q) ||
          post.description.toLowerCase().contains(q) ||
          post.address.toLowerCase().contains(q) ||
          post.customerName.toLowerCase().contains(q);
      final quote = post.quotation;
      final matchesSection = switch (_selectedSection) {
        'Available' => !post.isQuoteSent,
        'Pending' =>
          post.isQuoteSent &&
              quote?.isApproved != true &&
              quote?.isRejected != true,
        'Not selected' => quote?.isRejected == true,
        _ => false,
      };
      return matchesSection && matchesCategory && matchesSearch;
    }).toList();
  }

  void _openImagePreview(BuildContext context, String imageName, String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColors.darkForest,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            Container(
              height: 280,
              color: Colors.grey.shade900,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.broken_image_rounded,
                        size: 48,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      imageName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Customer Defect Photo Preview',
                      style: TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuotationDetailsDialog(BuildContext context, CustomerJobPost post) {
    final q = post.quotation;
    if (q == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(20),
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
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  const Text(
                    'Submitted Quotation',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkForest,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4E0),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF5BC0DE)),
                    ),
                    child: Text(
                      q.isApproved
                          ? 'Approved by customer'
                          : q.isRejected
                          ? 'Not selected'
                          : 'Pending Customer Approval',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1C2541),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF4D6B0)),
                ),
                child: Wrap(
                  spacing: 20,
                  runSpacing: 12,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Proposed Rate',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF1C2541),
                          ),
                        ),
                        Text(
                          'Rs. ${q.proposedPrice.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0B132B),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Duration: ${q.estimatedDuration}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1C2541),
                          ),
                        ),
                        Text(
                          'Warranty: ${q.warrantyMonths} Months',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF1C2541),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (q.proposedDate.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_available_rounded,
                        size: 16,
                        color: Color(0xFF2563EB),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Scheduled Service: ${q.proposedDate} (${q.proposedTime})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Your Message to Customer:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                q.message,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.darkForest,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      size: 16,
                      color: Color(0xFF2563EB),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Attached Credentials: ${q.yearsOfExperience} Experience • ${q.providerRating}★ Rating (${q.reviewCount} Reviews)',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7F5),
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text(
                'Jobs',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              backgroundColor: Colors.white,
              foregroundColor: AppColors.darkForest,
              elevation: 0.5,
            )
          : null,
      body: SafeArea(
        top: widget.showAppBar,
        bottom: widget.showAppBar,
        child: _buildCustomerPostsTab(),
      ),
    );
  }

  Widget _buildCustomerPostsTab() {
    final posts = _filteredPosts;

    return Column(
      children: [
        // Pinned Title Banner ("Job marketplace" / "Direct & quick bookings")
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF3A506B), AppColors.deepEvergreen],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        switch (_selectedSection) {
                          'Direct' => 'Direct & quick bookings',
                          'Approved' => 'Your approved jobs',
                          'Pending' || 'Not selected' => 'Your quotations',
                          _ => 'Job marketplace',
                        },
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        switch (_selectedSection) {
                          'Direct' =>
                            'Personal & instant booking requests sent directly to you',
                          'Approved' =>
                            'Customer-approved work, ready to continue',
                          'Pending' =>
                            'Track quotations awaiting customer approval',
                          'Not selected' => 'Your quotation history',
                          _ =>
                            'Browse customer posts and send your quotation',
                        },
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFCAE8DC),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    _selectedSection == 'Direct'
                        ? Icons.flash_on_rounded
                        : Icons.work_outline_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    // Scrollable Cards, Search and Filters Bar
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTabs(),
              if (_selectedSection != 'Direct') ...[
                const SizedBox(height: 10),
                _buildPostSubTabs(),
              ],
              const SizedBox(height: 10),
              if (_postService.isDemo)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Testing mode • Jobs saved on this device',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
              // Search Bar
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Search jobs, locations, tasks...',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade400,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 18,
                    color: Colors.grey,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            size: 16,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Horizontal Category Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    final isSelected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        showCheckmark: false,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 7,
                        ),
                        label: Text(cat),
                        selected: isSelected,
                        onSelected: (val) {
                          if (val) setState(() => _selectedCategory = cat);
                        },
                        selectedColor: AppColors.primaryGreen,
                        labelStyle: TextStyle(
                          fontSize: 11.5,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? Colors.white
                              : AppColors.darkForest,
                        ),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.primaryGreen
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(18, 5, 18, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _selectedSection == 'Direct'
                      ? 'Direct & quick bookings'
                      : _selectedSection == 'Available'
                      ? 'Available customer posts'
                      : _selectedSection == 'Approved'
                      ? 'Approved & scheduled'
                      : _selectedSection == 'Pending'
                      ? 'Waiting for customer approval'
                      : 'Quotations not selected',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkForest,
                  ),
                ),
              ),
              if (_selectedSection == 'Pending' ||
                  _selectedSection == 'Not selected')
                IconButton(
                  tooltip: _selectedSection == 'Not selected'
                      ? 'Back to pending'
                      : 'View not selected quotations',
                  onPressed: () => _changeSection(
                    _selectedSection == 'Pending' ? 'Not selected' : 'Pending',
                  ),
                  icon: const Icon(Icons.history_rounded),
                ),
              IconButton(
                tooltip: 'Schedule and completed jobs',
                icon: const Icon(Icons.calendar_month_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const JobSchedulePage()),
                ),
              ),
              IconButton(
                tooltip: 'Refresh jobs and bookings',
                onPressed: (_postService.isLoading || _orderService.isLoading)
                    ? null
                    : _refreshAll,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        if (_postService.isLoading || _orderService.isLoading)
          const LinearProgressIndicator(minHeight: 2),
        if (_postService.errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Text(
              _postService.errorMessage!,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
            ],
          ),
        ),
      ],
      body: _selectedSection == 'Direct'
          ? _buildDirectBookings()
          : _selectedSection == 'Approved'
          ? _buildApprovedJobs()
          : RefreshIndicator(
              color: AppColors.primaryGreen,
              onRefresh: _refreshAll,
              child: posts.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 64,
                      ),
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedSection == 'Pending'
                                  ? 'No quotations awaiting approval'
                                  : _selectedSection == 'Not selected'
                                  ? 'No declined quotations'
                                  : 'No customer posts matching criteria',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _selectedSection == 'Pending'
                                  ? 'Sent quotations stay here until the customer decides.'
                                  : 'Pull down to refresh Jobs.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        6,
                        16,
                        24 + MediaQuery.paddingOf(context).bottom,
                      ),
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post = posts[index];
                        return _selectedSection == 'Available'
                            ? _buildCustomerPostCard(post)
                            : _buildQuotationCard(post);
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }

  void _changeSection(String section) {
    setState(() {
      _selectedSection = section;
      _selectedCategory = 'All';
      _bookingTypeFilter = 'All';
      _bookingStatusFilter = 'All';
      _searchQuery = '';
      _searchController.clear();
    });
    if (section == 'Direct') {
      unawaited(_orderService.fetchOrders());
    } else {
      unawaited(_postService.refresh());
    }
  }

  Widget _buildSectionTabs() {
    final isPostSection = _selectedSection != 'Direct';
    final isPersonalSection = _selectedSection == 'Direct';
    final pendingQuotes = _postService.posts
        .where(
          (p) =>
              p.isQuoteSent &&
              p.quotation?.isApproved != true &&
              p.quotation?.isRejected != true,
        )
        .length;
    final totalPostBadge =
        _postService.availablePostsCount +
        pendingQuotes +
        _postService.approvedJobs.length;

    return Row(
      children: [
        Expanded(
          child: _buildTopSectionCard(
            cardKey: const ValueKey('jobs-section-Available'),
            title: 'Post',
            subtitle: 'Customer job posts',
            count: totalPostBadge,
            icon: Icons.storefront_outlined,
            selected: isPostSection,
            hasAlertDot: false,
            onTap: () {
              if (_selectedSection == 'Direct') {
                _changeSection('Available');
              }
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildTopSectionCard(
            cardKey: const ValueKey('jobs-section-Direct'),
            title: 'Personal Booking',
            subtitle: 'Direct & quick requests',
            count: _allDirectBookings.length,
            icon: Icons.flash_on_rounded,
            selected: isPersonalSection,
            hasAlertDot: _pendingDirectBookingsCount > 0,
            onTap: () => _changeSection('Direct'),
          ),
        ),
      ],
    );
  }

  Widget _buildTopSectionCard({
    required Key cardKey,
    required String title,
    required String subtitle,
    required int count,
    required IconData icon,
    required bool selected,
    required bool hasAlertDot,
    required VoidCallback onTap,
  }) {
    final fg = selected ? Colors.white : AppColors.darkForest;
    final subFg = selected
        ? Colors.white.withValues(alpha: 0.85)
        : AppColors.mutedText;
    return Material(
      color: selected ? AppColors.primaryGreen : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: cardKey,
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? AppColors.primaryGreen
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.18)
                              : const Color(0xFFEAF5EF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          icon,
                          size: 18,
                          color: selected ? Colors.white : AppColors.primaryGreen,
                        ),
                      ),
                      if (hasAlertDot && !selected)
                        Positioned(
                          right: -2,
                          top: -2,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFFE07A00),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.2)
                          : const Color(0xFFF2F7F4),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: subFg),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPostSubTabs() {
    final pending = _postService.posts
        .where(
          (p) =>
              p.isQuoteSent &&
              p.quotation?.isApproved != true &&
              p.quotation?.isRejected != true,
        )
        .length;
    final notSelected = _postService.posts
        .where((p) => p.quotation?.isRejected == true)
        .length;
    final items = [
      ('Available', 'Open Posts', _postService.availablePostsCount),
      ('Pending', 'Quotes Sent', pending),
      ('Approved', 'Approved', _postService.approvedJobs.length),
      ('Not selected', 'Declined', notSelected),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((item) {
          final selected = _selectedSection == item.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              key: ValueKey('jobs-sub-${item.$1}'),
              borderRadius: BorderRadius.circular(20),
              onTap: () => _changeSection(item.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: selected ? AppColors.darkForest : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? AppColors.darkForest
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Text(
                  '${item.$2} (${item.$3})',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.darkForest,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQuotationCard(CustomerJobPost post) {
    final rejected = post.quotation?.isRejected == true;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              rejected ? 'Not selected' : 'Awaiting customer approval',
              style: TextStyle(
                fontSize: 11,
                color: rejected ? Colors.grey : Colors.orange.shade800,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              post.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.darkForest,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${post.customerName} • ${post.category}',
              style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
            ),
            const SizedBox(height: 14),
            _jobInfo(
              Icons.calendar_month_outlined,
              '${post.preferredDate} • ${post.preferredTime}',
              AppColors.darkForest,
            ),
            const SizedBox(height: 8),
            _jobInfo(
              Icons.location_on_outlined,
              post.address,
              AppColors.mutedText,
            ),
            const Divider(height: 22),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Your quote: Rs. ${post.quotation?.proposedPrice.toStringAsFixed(0) ?? ''}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryGreen,
                ),
              ),
              subtitle: const Text('View quotation details'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showQuotationDetailsDialog(context, post),
            ),
            if (_postService.isDemo && !rejected)
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.science_outlined, size: 17),
                    label: const Text('Test: customer approves'),
                    onPressed: () {
                      _postService.simulateCustomerDecision(
                        post.id,
                        approved: true,
                      );
                      _changeSection('Approved');
                    },
                  ),
                  TextButton(
                    onPressed: () => _postService.simulateCustomerDecision(
                      post.id,
                      approved: false,
                    ),
                    child: const Text('Test: customer declines'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<double?> _promptBookingAmount(CustomerOrder order) async {
    final controller = TextEditingController();
    String? errorText;
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Enter Service Amount',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.darkForest,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter your fee for ${order.clientName} (${order.time}). Customer will approve or reject this amount.',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.mutedText,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Amount (LKR)',
                  prefixText: 'LKR ',
                  errorText: errorText,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final val = double.tryParse(controller.text.trim());
                if (val == null || val <= 0) {
                  setDialogState(
                    () => errorText = 'Please enter a valid amount > 0',
                  );
                  return;
                }
                Navigator.pop(ctx, val);
              },
              child: const Text('Send & Approve'),
            ),
          ],
        ),
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 400), controller.dispose);
    return result;
  }

  Future<void> _handleAcceptDirectBooking(CustomerOrder order) async {
    if (_busyBookingId != null) return;
    final enteredAmount = await _promptBookingAmount(order);
    if (enteredAmount == null || !mounted) return;
    setState(() => _busyBookingId = order.id);
    final success = await _orderService.acceptOrder(
      order,
      amount: enteredAmount,
    );
    if (!mounted) return;
    setState(() => _busyBookingId = null);
    if (success) {
      widget.onOrderAccepted?.call(order);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sent LKR ${enteredAmount.toStringAsFixed(2)} to ${order.clientName} for approval.',
          ),
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _orderService.errorMessage ?? 'Could not accept booking.',
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmDeclineDirectBooking(CustomerOrder order) async {
    if (_busyBookingId != null) return;
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Decline booking request?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.darkForest,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You are about to decline ${order.clientName}\'s ${order.isQuickBooking ? "Quick" : "Personal"} booking for ${order.jobTitle ?? order.serviceType}.',
              style: const TextStyle(fontSize: 13, color: AppColors.mutedText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Optional reason (e.g. Fully booked on this slot)',
                hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Decline'),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true || !mounted) return;

    setState(() => _busyBookingId = order.id);
    final success = await _orderService.declineOrder(
      order,
      reason: reason.isNotEmpty ? reason : 'Declined by service provider',
    );
    if (!mounted) return;
    setState(() => _busyBookingId = null);
    if (success) {
      widget.onOrderDeclined?.call(order);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking request declined.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _orderService.errorMessage ?? 'Could not decline booking.',
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildDirectBookings() {
    final all = _allDirectBookings;
    final filtered = _filteredDirectBookings;
    final pendingCount = all.where((o) => o.status == OrderStatus.pending).length;
    final quickCount = all.where((o) => o.isQuickBooking).length;
    final personalCount = all.where((o) => !o.isQuickBooking).length;

    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          // Executive summary bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                _buildBookingStatCell(
                  label: 'Pending',
                  count: pendingCount,
                  color: const Color(0xFFC96A00),
                  bg: const Color(0xFFFFF4E5),
                ),
                const SizedBox(width: 8),
                _buildBookingStatCell(
                  label: 'Quick',
                  count: quickCount,
                  color: const Color(0xFFD97706),
                  bg: const Color(0xFFFEF3C7),
                ),
                const SizedBox(width: 8),
                _buildBookingStatCell(
                  label: 'Personal',
                  count: personalCount,
                  color: AppColors.primaryGreen,
                  bg: const Color(0xFFEAF6FA),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Booking Type & Status filter pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...['All', 'Quick', 'Personal'].map((type) {
                  final selected = _bookingTypeFilter == type;
                  final label = switch (type) {
                    'Quick' => '⚡ Quick Booking',
                    'Personal' => 'Personal Booking',
                    _ => 'All Types',
                  };
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      showCheckmark: false,
                      shape: const StadiumBorder(),
                      label: Text(label),
                      selected: selected,
                      onSelected: (v) {
                        if (v) setState(() => _bookingTypeFilter = type);
                      },
                      selectedColor: AppColors.deepEvergreen,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.darkForest,
                      ),
                      side: BorderSide(
                        color: selected
                            ? AppColors.deepEvergreen
                            : const Color(0xFFCBD5E1),
                      ),
                    ),
                  );
                }),
                Container(
                  height: 20,
                  width: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: const Color(0xFFCBD5E1),
                ),
                ...['All', 'Pending', 'Active', 'Completed', 'Declined'].map((
                  st,
                ) {
                  final selected = _bookingStatusFilter == st;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      showCheckmark: false,
                      shape: const StadiumBorder(),
                      label: Text(st == 'All' ? 'Any Status' : st),
                      selected: selected,
                      onSelected: (v) {
                        if (v) setState(() => _bookingStatusFilter = st);
                      },
                      selectedColor: AppColors.primaryGreen,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.darkForest,
                      ),
                      side: BorderSide(
                        color: selected
                            ? AppColors.primaryGreen
                            : const Color(0xFFCBD5E1),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEEF7F2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      size: 32,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    all.isEmpty
                        ? 'No direct or quick bookings yet'
                        : 'No bookings match your filters',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkForest,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    all.isEmpty
                        ? 'When a customer books you directly or through Quick Booking, their request will appear here immediately.'
                        : 'Try clearing your search or switching the booking filter above.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            )
          else
            ...filtered.map(_buildDirectBookingCard),
        ],
      ),
    );
  }

  Widget _buildBookingStatCell({
    required String label,
    required int count,
    required Color color,
    required Color bg,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDirectBookingCard(CustomerOrder order) {
    final isQuick = order.isQuickBooking;
    final isBusy = _busyBookingId == order.id;

    final (Color statusBg, Color statusFg, String statusText) =
        switch (order.status) {
          OrderStatus.pending => (
            const Color(0xFFFFF4E5),
            const Color(0xFFB85D00),
            'Pending Request',
          ),
          OrderStatus.awaitingCustomer => (
            const Color(0xFFEBF3FF),
            const Color(0xFF1E56A0),
            'Awaiting Customer',
          ),
          OrderStatus.accepted => (
            const Color(0xFFE0F6EA),
            const Color(0xFF1C2541),
            'Accepted',
          ),
          OrderStatus.inProgress => (
            const Color(0xFFE3F2FD),
            const Color(0xFF1565C0),
            'In Progress',
          ),
          OrderStatus.completed => (
            const Color(0xFFE6F4F1),
            const Color(0xFF00695C),
            'Completed',
          ),
          OrderStatus.declined => (
            const Color(0xFFFDECEC),
            const Color(0xFFC62828),
            'Declined',
          ),
        };

    final cardBorderColor =
        order.status == OrderStatus.pending && isQuick
            ? const Color(0xFFF3C685)
            : order.status == OrderStatus.accepted ||
                  order.status == OrderStatus.inProgress
            ? const Color(0xFF93C5FD)
            : const Color(0xFFE2E8F0);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cardBorderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepEvergreen.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Booking Type + Order Ref + Status Badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isQuick
                        ? const Color(0xFFFFF3DD)
                        : const Color(0xFFEAF6FA),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isQuick
                            ? Icons.flash_on_rounded
                            : Icons.person_outline_rounded,
                        size: 13,
                        color: isQuick
                            ? const Color(0xFFC66900)
                            : AppColors.primaryGreen,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isQuick ? 'IMMEDIATE' : 'Personal Booking',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: isQuick ? 0.5 : 0,
                          color: isQuick
                              ? const Color(0xFFD14900)
                              : AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isQuick) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F6F4),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Quick Book',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkForest,
                      ),
                    ),
                  ),
                ],
                if (order.orderNumber != null &&
                    order.orderNumber!.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Text(
                    order.orderNumber!,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: statusFg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 2. Customer Avatar, Service Title & Fee
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: isQuick
                      ? const Color(0xFFFFF0D4)
                      : const Color(0xFFEAF6FA),
                  child: Text(
                    order.clientName.isNotEmpty
                        ? order.clientName[0].toUpperCase()
                        : 'C',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: isQuick
                          ? const Color(0xFFB85D00)
                          : AppColors.primaryGreen,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${order.clientName} booked you',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkForest,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        order.serviceType,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (order.amount.trim().isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        order.amount,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.status == OrderStatus.awaitingCustomer
                            ? 'Quoted Fee'
                            : 'Agreed Fee',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            // 3. Compact Date/Time + Expandable Details (View More / Show Less)
            Builder(
              builder: (_) {
                final isExpanded = _expandedBookingIds.contains(order.id);
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7FB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _jobInfo(
                              Icons.calendar_month_outlined,
                              order.time,
                              AppColors.darkForest,
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => setState(() {
                              if (isExpanded) {
                                _expandedBookingIds.remove(order.id);
                              } else {
                                _expandedBookingIds.add(order.id);
                              }
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lightMint,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isExpanded ? 'Show Less' : 'View More',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryGreen,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    isExpanded
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                    size: 14,
                                    color: AppColors.primaryGreen,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (isExpanded) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                        ),
                        _jobInfo(
                          Icons.location_on_outlined,
                          order.clientAddress,
                          AppColors.darkForest,
                        ),
                        const SizedBox(height: 7),
                        _jobInfo(
                          Icons.phone_outlined,
                          order.clientPhone.trim().isNotEmpty
                              ? order.clientPhone.trim()
                              : 'No phone number',
                          AppColors.mutedText,
                        ),
                        const SizedBox(height: 7),
                        _jobInfo(
                          Icons.notes_rounded,
                          order.description.trim().isNotEmpty
                              ? order.description.trim()
                              : 'No customer description provided',
                          order.description.trim().isNotEmpty
                              ? AppColors.darkForest
                              : AppColors.mutedText,
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 14),

            // 4. Contextual Action Buttons
            if (order.status == OrderStatus.pending)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFC62828),
                        side: const BorderSide(color: Color(0xFFF1B8B8)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: isBusy
                          ? null
                          : () => _confirmDeclineDirectBooking(order),
                      icon: const Icon(Icons.close_rounded, size: 17),
                      label: const Text(
                        'Reject',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: isBusy
                          ? null
                          : () => _handleAcceptDirectBooking(order),
                      icon: isBusy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        isBusy ? 'Processing...' : 'Approve',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              )
            else if (order.status == OrderStatus.awaitingCustomer)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEBF3FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFC8DDFB)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.hourglass_top_rounded,
                      size: 17,
                      color: Color(0xFF1E56A0),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Quoted ${order.amount} • Waiting for customer approval',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E56A0),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (order.status == OrderStatus.accepted ||
                order.status == OrderStatus.inProgress)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text(
                    order.status == OrderStatus.inProgress
                        ? 'Continue Active Work'
                        : 'Open Job & Manage Work',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onPressed: () async {
                    final registered = _orderService.registerAssignedOrder(
                      order,
                    );
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JobDetailsPage(order: registered),
                      ),
                    );
                    if (mounted) await _refreshAll();
                  },
                ),
              )
            else if (order.status == OrderStatus.completed)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    side: const BorderSide(color: Color(0xFF93C5FD)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.receipt_long_outlined, size: 17),
                  label: const Text(
                    'View Completed Job Details',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onPressed: () async {
                    final registered = _orderService.registerAssignedOrder(
                      order,
                    );
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JobDetailsPage(order: registered),
                      ),
                    );
                    if (mounted) await _refreshAll();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildApprovedJobs() {
    final query = _searchQuery.toLowerCase().trim();
    final jobs = _postService.approvedJobs.where((job) {
      return (_selectedCategory == 'All' ||
              job.serviceType.toLowerCase().contains(
                _selectedCategory.toLowerCase(),
              )) &&
          (query.isEmpty ||
              '${job.clientName} ${job.serviceType} ${job.description} ${job.clientAddress}'
                  .toLowerCase()
                  .contains(query));
    }).toList();
    return RefreshIndicator(
      onRefresh: _refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          if (jobs.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No approved jobs yet. After a customer accepts your quotation, the scheduled job appears here.',
                textAlign: TextAlign.center,
              ),
            ),
          ...jobs.map(
            (job) => Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD9E9E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: AppColors.primaryGreen,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          job.status == OrderStatus.inProgress
                              ? 'Work in progress'
                              : 'Customer approved',
                          style: const TextStyle(
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    job.jobTitle ?? job.serviceType,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkForest,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(job.clientName),
                  const Divider(height: 24),
                  _jobInfo(
                    Icons.calendar_month_outlined,
                    job.time,
                    AppColors.darkForest,
                  ),
                  const SizedBox(height: 10),
                  _jobInfo(
                    Icons.location_on_outlined,
                    job.clientAddress,
                    AppColors.darkForest,
                  ),
                  const SizedBox(height: 10),
                  _jobInfo(
                    Icons.payments_outlined,
                    'Agreed amount: ${job.amount}',
                    AppColors.primaryGreen,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Open job / Continue work'),
                      onPressed: () async {
                        final order = OrderService().registerAssignedOrder(job);
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => JobDetailsPage(order: order),
                          ),
                        );
                        if (mounted) await _postService.refresh();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _jobInfo(IconData icon, String text, Color color) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 17, color: color),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: TextStyle(fontSize: 11, height: 1.4, color: color),
        ),
      ),
    ],
  );
  Widget _buildCustomerPostCard(CustomerJobPost post) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepEvergreen.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: const Color(0xFFEAF6FA),
                  child: Text(
                    post.customerName.isNotEmpty ? post.customerName[0] : 'C',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkForest,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${post.category} • ${post.timeAgo}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF5C6F84),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: post.isCustomerSelectedProvider
                        ? const Color(0xFFEBF3FF)
                        : post.isQuoteSent
                        ? const Color(0xFFE0F6EA)
                        : const Color(0xFFFFF3DE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    post.quotation?.isApproved == true
                        ? 'You were selected'
                        : post.isCustomerSelectedProvider
                        ? 'Provider Selected'
                        : post.quotation?.isRejected == true
                        ? 'Not selected'
                        : post.isQuoteSent
                        ? 'Pending approval'
                        : 'Open for quotes',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: post.isCustomerSelectedProvider
                          ? const Color(0xFF1E56A0)
                          : post.isQuoteSent
                          ? const Color(0xFF1C2541)
                          : const Color(0xFFAF6B13),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 2. Title + Compact Summary & View More Toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Text(
              post.title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.darkForest,
              ),
            ),
          ),
          Builder(
            builder: (_) {
              final isExpanded = _expandedPostIds.contains(post.id);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isExpanded && post.description.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      child: Text(
                        post.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.grey.shade700,
                          height: 1.35,
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F7FB),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _jobInfo(
                                  Icons.calendar_today_outlined,
                                  '${post.preferredDate} • ${post.preferredTime}',
                                  const Color(0xFF3A506B),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => setState(() {
                                  if (isExpanded) {
                                    _expandedPostIds.remove(post.id);
                                  } else {
                                    _expandedPostIds.add(post.id);
                                  }
                                }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.lightMint,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        isExpanded ? 'Show Less' : 'View More',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryGreen,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(
                                        isExpanded
                                            ? Icons.keyboard_arrow_up_rounded
                                            : Icons.keyboard_arrow_down_rounded,
                                        size: 14,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (post.budgetEstimate != null) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Divider(
                                height: 1,
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(
                                  Icons.payments_outlined,
                                  size: 17,
                                  color: Color(0xFF3A506B),
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Target budget',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF5C6F84),
                                    ),
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    'Rs. ${post.budgetEstimate!.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1C2541),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (isExpanded) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Divider(
                                height: 1,
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            _jobInfo(
                              Icons.location_on_outlined,
                              post.address,
                              const Color(0xFF3A506B),
                            ),
                            if (post.description.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                post.description,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.grey.shade800,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  // 4. Customer Uploaded Photos Preview (shown when expanded)
                  if (isExpanded && post.images.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Customer photos · ${post.images.length}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 64,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: post.images.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, i) {
                                final img = post.images[i];
                                return InkWell(
                                  onTap: () => _openImagePreview(
                                    context,
                                    img,
                                    post.title,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    width: 64,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.image_outlined,
                                          size: 22,
                                          color: AppColors.primaryGreen,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Photo ${i + 1}',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),

          const Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: Color(0xFFEDF2EF),
          ),

          // 5. Actions Footer
          if (post.isCustomerSelectedProvider)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEBF3FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFC8DDFB)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: Color(0xFF1E56A0),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        post.selectedProviderName != null &&
                                post.selectedProviderName!.trim().isNotEmpty
                            ? 'Customer selected ${post.selectedProviderName!.trim()} for this post.'
                            : 'Customer has already selected a service provider.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E56A0),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: post.isQuoteSent
                ? Column(
                    children: [
                      Material(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          leading: const Icon(
                            Icons.receipt_long_rounded,
                            color: AppColors.primaryGreen,
                          ),
                          title: Text(
                            'Rs. ${post.quotation?.proposedPrice.toStringAsFixed(0) ?? ""}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            post.quotation?.isRejected == true
                                ? (post.isCustomerSelectedProvider
                                      ? 'Customer selected another provider'
                                      : 'Not selected by customer')
                                : 'Awaiting customer approval',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              _showQuotationDetailsDialog(context, post),
                        ),
                      ),
                      if (_postService.isDemo &&
                          post.quotation?.status == 'pending')
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton.icon(
                              icon: const Icon(
                                Icons.science_outlined,
                                size: 17,
                              ),
                              label: const Text('Test: customer approves'),
                              onPressed: () {
                                _postService.simulateCustomerDecision(
                                  post.id,
                                  approved: true,
                                );
                                setState(() => _selectedSection = 'Approved');
                              },
                            ),
                            TextButton(
                              onPressed: () =>
                                  _postService.simulateCustomerDecision(
                                    post.id,
                                    approved: false,
                                  ),
                              child: const Text('Test: customer declines'),
                            ),
                          ],
                        ),
                    ],
                  )
                : post.isCustomerSelectedProvider
                ? SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1E56A0),
                        side: const BorderSide(color: Color(0xFFC8DDFB)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: null,
                      icon: const Icon(Icons.lock_outline_rounded, size: 17),
                      label: const Text(
                        'Quotations Closed • Provider Selected',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                : SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.request_quote_rounded, size: 18),
                      label: const Text(
                        'Send Quotation',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: () async {
                        final result = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SendPostQuotationPage(post: post),
                          ),
                        );
                        if (result == true && mounted) {
                          setState(() => _selectedSection = 'Pending');
                          await _postService.refresh();
                        }
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
