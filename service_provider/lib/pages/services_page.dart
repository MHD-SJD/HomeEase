import 'package:flutter/material.dart';

import '../models/customer_order.dart';
import '../services/service_post_service.dart';
import '../theme/app_colors.dart';
import 'my_jobs.dart';
import 'profile/my_services_page.dart';
import 'post_inquiries_page.dart';

class ServicesPage extends StatefulWidget {
  final List<CustomerOrder>? orders;
  final bool showAppBar;
  final ValueChanged<CustomerOrder>? onOrderUpdated;
  final int initialSegment;

  const ServicesPage({
    super.key,
    this.orders,
    this.showAppBar = false,
    this.onOrderUpdated,
    this.initialSegment = 0,
  });

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  late int _selectedSegment;
  final _servicePostService = ServicePostService();

  @override
  void initState() {
    super.initState();
    _selectedSegment = widget.initialSegment;
    _servicePostService.addListener(_onServiceChange);
  }

  @override
  void didUpdateWidget(ServicesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSegment != oldWidget.initialSegment) {
      _selectedSegment = widget.initialSegment;
    }
  }

  @override
  void dispose() {
    _servicePostService.removeListener(_onServiceChange);
    super.dispose();
  }

  void _onServiceChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final activePostCount = _servicePostService.activeServicesCount;
    final pendingInquiriesCount = _servicePostService.pendingInquiriesCount;

    final completedJobsCount =
        (widget.orders ?? CustomerOrder.getInitialOrders())
            .where((o) => o.status == OrderStatus.completed)
            .length;

    final content = Column(
      children: [
        // Top Modern Segment Switcher (3 Tabs)
        Container(
          width: double.infinity,
          color: const Color(0xFFF2F7F5),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFE5EDE8),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildSegmentButton(
                    index: 0,
                    icon: Icons.storefront_rounded,
                    title: 'My Posts',
                    badge: '$activePostCount',
                    isSelected: _selectedSegment == 0,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _buildSegmentButton(
                    index: 1,
                    icon: Icons.mark_email_unread_rounded,
                    title: 'Inquiries',
                    badge: '$pendingInquiriesCount New',
                    isAlert: pendingInquiriesCount > 0,
                    isSelected: _selectedSegment == 1,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _buildSegmentButton(
                    index: 2,
                    icon: Icons.assignment_turned_in_rounded,
                    title: 'Delivered',
                    badge: '$completedJobsCount',
                    isSelected: _selectedSegment == 2,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Body: Content of the active segment
        Expanded(
          child: IndexedStack(
            index: _selectedSegment,
            children: [
              MyServicesPage(
                showAppBar: false,
                onNavigateToInquiries: () {
                  setState(() => _selectedSegment = 1);
                },
              ),
              const PostInquiriesPage(showAppBar: false),
              MyJobsPage(
                orders: widget.orders,
                showAppBar: false,
                onOrderUpdated: widget.onOrderUpdated,
              ),
            ],
          ),
        ),
      ],
    );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAF8),
      appBar: AppBar(
        title: const Text('Services & Marketplace'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: content,
    );
  }

  Widget _buildSegmentButton({
    required int index,
    required IconData icon,
    required String title,
    required String badge,
    bool isAlert = false,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        if (_selectedSegment != index) {
          setState(() => _selectedSegment = index);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? Colors.white : Colors.grey.shade600,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : Colors.grey.shade700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 4.5,
                vertical: 1.5,
              ),
              decoration: BoxDecoration(
                color: isAlert
                    ? const Color(0xFFF59E0B)
                    : (isSelected ? AppColors.lightMint : Colors.grey.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: isAlert
                      ? Colors.white
                      : (isSelected
                            ? AppColors.deepEvergreen
                            : Colors.grey.shade700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
