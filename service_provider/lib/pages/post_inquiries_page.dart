import 'package:flutter/material.dart';

import '../models/post_inquiry_model.dart';
import '../services/service_post_service.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import 'send_inquiry_quotation_page.dart';
import 'job_details_page.dart';

class PostInquiriesPage extends StatefulWidget {
  final String? filterByPostId;
  final bool showAppBar;
  final ServicePostService? service;
  const PostInquiriesPage({
    super.key,
    this.filterByPostId,
    this.showAppBar = true,
    this.service,
  });
  @override
  State<PostInquiriesPage> createState() => _PostInquiriesPageState();
}

class _PostInquiriesPageState extends State<PostInquiriesPage> {
  late final ServicePostService _service;
  InquiryStatus? _filter;
  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ServicePostService();
    _service.addListener(_changed);
    _service.fetchInquiries();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_changed);
    super.dispose();
  }

  Future<void> _openWork(PostInquiryModel inquiry) async {
    final order = inquiry.status == InquiryStatus.assigned
        ? OrderService().findOrderById(inquiry.id)
        : _service.acceptInquiry(inquiry.id);
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            OrderService().errorMessage ?? 'This job cannot be accepted.',
          ),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => JobDetailsPage(order: order)),
    );
    if (mounted) setState(() {});
  }

  void _details(PostInquiryModel inquiry) {
    final quote = inquiry.quotation;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              inquiry.problemTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text('Service post: ${inquiry.postTitle}'),
            const SizedBox(height: 10),
            Text(inquiry.description),
            const SizedBox(height: 12),
            Text('${inquiry.customerName} • ${inquiry.customerPhone}'),
            Text(inquiry.customerAddress),
            Text('${inquiry.preferredDate} • ${inquiry.preferredTime}'),
            if (inquiry.photos.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Customer problem photos (testing samples)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Wrap(
                spacing: 8,
                children: inquiry.photos
                    .map(
                      (p) => Chip(
                        avatar: const Icon(Icons.photo_outlined, size: 18),
                        label: Text(p),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (quote != null) ...[
              const Divider(height: 28),
              Text(
                'Quotation: LKR ${quote.proposedPrice.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Duration: ${quote.estimatedDuration} • Warranty: ${quote.warrantyMonths} months',
              ),
              Text(
                'Proposed visit: ${quote.proposedDate} • ${quote.proposedTime}',
              ),
              const SizedBox(height: 10),
              Text(quote.message),
              const SizedBox(height: 12),
              Text(
                inquiry.status.label,
                style: const TextStyle(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(PostInquiryModel inquiry) {
    final assigned = inquiry.status == InquiryStatus.assigned
        ? OrderService().findOrderById(inquiry.id)
        : null;
    final pending = inquiry.status == InquiryStatus.pending;
    final quoted = inquiry.status == InquiryStatus.quoted;
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE1EBE5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              assigned?.executionStageLabel ?? inquiry.status.label,
              style: TextStyle(
                color: quoted ? Colors.orange.shade800 : AppColors.primaryGreen,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              inquiry.problemTitle,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            const SizedBox(height: 5),
            Text(
              inquiry.customerName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              'From: ${inquiry.postTitle}',
              style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
            ),
            const SizedBox(height: 12),
            Text(
              inquiry.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Text(
              assigned?.time ??
                  '${inquiry.preferredDate} • ${inquiry.preferredTime}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(inquiry.customerAddress, style: const TextStyle(fontSize: 12)),
            if (inquiry.quotedAmount != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Your quotation: LKR ${inquiry.quotedAmount!.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            TextButton(
              onPressed: () => _details(inquiry),
              child: Text(
                pending
                    ? 'View problem details & photos (${inquiry.photos.length})'
                    : 'View quotation & problem details',
              ),
            ),
            if (pending) ...[
              FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SendInquiryQuotationPage(
                      inquiry: inquiry,
                      service: _service,
                    ),
                  ),
                ),
                icon: const Icon(Icons.request_quote_outlined),
                label: const Text('Review & Send Quote'),
              ),
              TextButton(
                onPressed: () => _service.declineInquiry(inquiry.id),
                child: const Text('Decline inquiry'),
              ),
            ],
            if (quoted && _service.isDemo) ...[
              const Text(
                'Testing only: simulate the customer decision',
                style: TextStyle(fontSize: 11, color: AppColors.mutedText),
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => _service.simulateCustomerDecision(
                      inquiry.id,
                      approved: true,
                    ),
                    icon: const Icon(Icons.science_outlined, size: 16),
                    label: const Text('Test: customer approves'),
                  ),
                  TextButton(
                    onPressed: () => _service.simulateCustomerDecision(
                      inquiry.id,
                      approved: false,
                    ),
                    child: const Text('Test: customer declines'),
                  ),
                ],
              ),
            ],
            if (inquiry.status == InquiryStatus.accepted) ...[
              const Text(
                'The customer approved your quote. Accept this job to add it to Jobs → Approved.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => _openWork(inquiry),
                child: const Text('Accept job & open work'),
              ),
              TextButton(
                onPressed: () => _service.declineInquiry(inquiry.id),
                child: const Text('Decline job'),
              ),
            ],
            if (inquiry.status == InquiryStatus.assigned)
              OutlinedButton(
                onPressed: () => _openWork(inquiry),
                child: const Text('Continue work • Also in Jobs → Approved'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _service.inquiries
        .where(
          (i) =>
              widget.filterByPostId == null ||
              i.postId == widget.filterByPostId,
        )
        .toList();
    final list = all
        .where((i) => _filter == null || i.status == _filter)
        .toList();
    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Customer inquiries',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _service.isDemo
                    ? 'Testing mode • Inquiries saved on this device'
                    : 'Problems received through your published service posts',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.mutedText,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text('All (${all.length})'),
                      selected: _filter == null,
                      onSelected: (_) => setState(() => _filter = null),
                    ),
                    ...InquiryStatus.values.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: ChoiceChip(
                          label: Text(
                            '${switch (s) {
                              InquiryStatus.pending => 'New',
                              InquiryStatus.quoted => 'Pending approval',
                              InquiryStatus.accepted => 'Needs acceptance',
                              InquiryStatus.assigned => 'Accepted jobs',
                              InquiryStatus.declined => 'Declined',
                            }} (${all.where((i) => i.status == s).length})',
                          ),
                          selected: _filter == s,
                          onSelected: (_) => setState(() => _filter = s),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('No inquiries in this section.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _card(list[i]),
                ),
        ),
      ],
    );
    return widget.showAppBar
        ? Scaffold(
            backgroundColor: const Color(0xFFF2F7F5),
            appBar: AppBar(title: const Text('Customer Inquiries')),
            body: SafeArea(child: content),
          )
        : content;
  }
}
