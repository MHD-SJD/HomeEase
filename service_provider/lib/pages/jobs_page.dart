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

  const JobsPage({
    super.key,
    this.orders,
    this.onOrderAccepted,
    this.onOrderDeclined,
    this.showAppBar = false,
    this.postService,
  });

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> with WidgetsBindingObserver {
  late final CustomerJobPostService _postService;
  String _selectedCategory = 'All';
  String _searchQuery = '';
  String _selectedSection = 'Available';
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
    WidgetsBinding.instance.addObserver(this);
    unawaited(_postService.refresh());
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        unawaited(_postService.refresh());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_postService.refresh());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _postService.removeListener(_onServiceChange);
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _onServiceChange() {
    if (mounted) setState(() {});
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
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF86EFAC)),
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
                        color: Color(0xFF15803D),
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
                  border: Border.all(color: const Color(0xFFBBF7D0)),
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
                            color: Color(0xFF166534),
                          ),
                        ),
                        Text(
                          'Rs. ${q.proposedPrice.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF14532D),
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
                            color: Color(0xFF166534),
                          ),
                        ),
                        Text(
                          'Warranty: ${q.warrantyMonths} Months',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF166534),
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
        // Search and Filters Bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF008C68), AppColors.deepEvergreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            switch (_selectedSection) {
                              'Approved' => 'Your approved jobs',
                              'Pending' || 'Not selected' => 'Your quotations',
                              _ => 'Job marketplace',
                            },
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            switch (_selectedSection) {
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
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.work_outline_rounded,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _buildSectionTabs(),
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
                    borderSide: const BorderSide(color: Color(0xFFE1EBE5)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE1EBE5)),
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
                              : const Color(0xFFE1EBE5),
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
                  _selectedSection == 'Available'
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
                tooltip: 'Refresh jobs and approvals',
                onPressed: _postService.isLoading ? null : _postService.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        if (_postService.isLoading) const LinearProgressIndicator(minHeight: 2),
        if (_postService.errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Text(
              _postService.errorMessage!,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        if (_selectedSection == 'Approved')
          Expanded(child: _buildApprovedJobs())
        else
          // Posts List
          Expanded(
            child: posts.isEmpty
                ? Center(
                    child: Column(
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
                              : 'Try another filter or refresh Jobs.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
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
      ],
    );
  }

  void _changeSection(String section) {
    setState(() {
      _selectedSection = section;
      _selectedCategory = 'All';
      _searchQuery = '';
      _searchController.clear();
    });
  }

  Widget _buildSectionTabs() {
    final pending = _postService.posts
        .where(
          (p) =>
              p.isQuoteSent &&
              p.quotation?.isApproved != true &&
              p.quotation?.isRejected != true,
        )
        .length;
    final sections = [
      (
        'Available',
        'Marketplace',
        Icons.storefront_outlined,
        _postService.availablePostsCount,
      ),
      ('Pending', 'Pending', Icons.hourglass_top_rounded, pending),
      (
        'Approved',
        'Approved',
        Icons.verified_outlined,
        _postService.approvedJobs.length,
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1EBE5)),
      ),
      child: Row(
        children: sections.map((section) {
          final selected =
              _selectedSection == section.$1 ||
              (section.$1 == 'Pending' && _selectedSection == 'Not selected');
          final color = selected ? Colors.white : AppColors.darkForest;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Material(
                color: selected ? AppColors.primaryGreen : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  key: ValueKey('jobs-section-${section.$1}'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _changeSection(section.$1),
                  child: Semantics(
                    selected: selected,
                    button: true,
                    label: '${section.$2}, ${section.$4} jobs',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 2,
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(section.$3, size: 18, color: color),
                              const SizedBox(width: 7),
                              Text(
                                '${section.$4}',
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            section.$2,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              color: color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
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
        side: const BorderSide(color: Color(0xFFE1EBE5)),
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
      onRefresh: _postService.refresh,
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
        border: Border.all(color: const Color(0xFFE5EEE8)),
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
                  backgroundColor: const Color(0xFFE3F3EB),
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
                          color: Color(0xFF7D8E85),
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
                    color: post.isQuoteSent
                        ? const Color(0xFFE0F6EA)
                        : const Color(0xFFFFF3DE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    post.quotation?.isRejected == true
                        ? 'Not selected'
                        : post.isQuoteSent
                        ? 'Pending approval'
                        : 'Open for quotes',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: post.isQuoteSent
                          ? const Color(0xFF138252)
                          : const Color(0xFFAF6B13),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 2. Title & Description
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Text(
              post.description,
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.grey.shade700,
                height: 1.35,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F8F6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _jobInfo(
                    Icons.location_on_outlined,
                    post.address,
                    const Color(0xFF557468),
                  ),
                  const SizedBox(height: 9),
                  _jobInfo(
                    Icons.calendar_today_outlined,
                    '${post.preferredDate} • ${post.preferredTime}',
                    const Color(0xFF557468),
                  ),
                  if (post.budgetEstimate != null) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 9),
                      child: Divider(height: 1, color: Color(0xFFE1EAE5)),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.payments_outlined,
                          size: 18,
                          color: Color(0xFF008D65),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Target budget',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF688176),
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            'Rs. ${post.budgetEstimate!.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF087655),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          // 4. Customer Uploaded Photos Preview
          if (post.images.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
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
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final img = post.images[i];
                        return InkWell(
                          onTap: () =>
                              _openImagePreview(context, img, post.title),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 64,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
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

          const Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: Color(0xFFEDF2EF),
          ),

          // 5. Actions Footer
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
                                ? 'Not selected by customer'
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
