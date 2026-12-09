import 'package:flutter/material.dart';
import '../services/post_service.dart';
import '../services/theme_service.dart';

const Color _kHeaderGreen = Color(0xFF1C2541);
const Color _kMint = Color(0xFF5BC0DE);
Color get _kCard => ThemeService.instance.card;
Color get _kText => ThemeService.instance.text;
Color get _kSubtext => ThemeService.instance.subtext;
Color get _kBg => ThemeService.instance.bg;
Color get _kBorder => ThemeService.instance.border;

void showQuotationsModal(BuildContext context, CarePost post) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _QuotationsSheet(post: post),
  );
}

class _QuotationsSheet extends StatefulWidget {
  final CarePost post;
  const _QuotationsSheet({required this.post});

  @override
  State<_QuotationsSheet> createState() => _QuotationsSheetState();
}

class _QuotationsSheetState extends State<_QuotationsSheet> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _quotations = [];
  String? _acceptingQuotationId;

  @override
  void initState() {
    super.initState();
    _loadQuotations();
  }

  Future<void> _loadQuotations() async {
    setState(() => _isLoading = true);
    final list = await PostService.instance.fetchQuotations(widget.post.id);
    if (!mounted) return;
    setState(() {
      _quotations = list;
      _isLoading = false;
    });
  }

  Future<void> _handleAccept(Map<String, dynamic> q) async {
    final qId = q['id']?.toString() ?? '';
    final providerName = q['provider_name']?.toString() ?? 'Service Provider';
    final rawPrice = q['price'] ?? 0.0;
    final price = double.tryParse(rawPrice.toString()) ?? 0.0;
    final fee12Pct = (price * 0.12).roundToDouble();

    // Confirmation dialog explaining the 12% platform fee
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        backgroundColor: _kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.handshake_rounded, color: _kHeaderGreen, size: 26),
            const SizedBox(width: 8),
            Text(
              'Accept Quotation',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kText),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Confirm booking with $providerName for this service request?',
              style: TextStyle(fontSize: 14, color: _kText),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _kBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kMint.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Agreed Price:', style: TextStyle(color: _kSubtext, fontSize: 13)),
                      Text(
                        'LKR ${price.toStringAsFixed(2)}',
                        style: TextStyle(fontWeight: FontWeight.bold, color: _kText, fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Platform Fee (12%):', style: TextStyle(color: _kSubtext, fontSize: 12)),
                      Text(
                        'LKR ${fee12Pct.toStringAsFixed(2)} (Deducted from Provider)',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: _kMint, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _kHeaderGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(dlgCtx, true),
            child: const Text('Confirm & Book'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _acceptingQuotationId = qId);

    final res = await PostService.instance.acceptQuotation(
      postId: widget.post.id,
      quotationId: qId,
      providerName: providerName,
      price: price,
      whoNeed: widget.post.whoNeed,
      title: widget.post.title,
      date: widget.post.date,
      time: widget.post.time,
    );

    if (!mounted) return;
    setState(() => _acceptingQuotationId = null);

    // Refresh quotations list
    await _loadQuotations();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Booking Confirmed! Provider Assigned.'),
          backgroundColor: _kHeaderGreen,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: _kBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: widget.post.categoryColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(widget.post.icon, color: widget.post.categoryColor, size: 20),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.post.whoNeed,
                                    style: TextStyle(
                                      color: widget.post.categoryColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    widget.post.title,
                                    style: TextStyle(
                                      color: _kText,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: _kSubtext),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.calendar_today_rounded, size: 13, color: _kSubtext),
                      const SizedBox(width: 4),
                      Text(
                        '${widget.post.formattedDate} • ${widget.post.time}',
                        style: TextStyle(color: _kSubtext, fontSize: 12),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.location_on_outlined, size: 14, color: _kSubtext),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.post.location,
                          style: TextStyle(color: _kSubtext, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: _kBorder),

            // Body
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: _kHeaderGreen),
                    )
                  : _quotations.isEmpty
                      ? _buildEmptyState()
                      : _buildQuotationsList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _kBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.pending_actions_rounded, size: 48, color: _kMint),
            ),
            const SizedBox(height: 16),
            Text(
              'No Quotations Received Yet',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _kText),
            ),
            const SizedBox(height: 8),
            Text(
              "Service providers with '${widget.post.whoNeed}' skills have been notified and will submit quotations shortly.",
              textAlign: TextAlign.center,
              style: TextStyle(color: _kSubtext, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _loadQuotations,
              icon: Icon(Icons.refresh_rounded, size: 16, color: ThemeService.instance.isDarkMode ? _kMint : _kHeaderGreen),
              label: Text('Check for Updates', style: TextStyle(color: ThemeService.instance.isDarkMode ? _kMint : _kHeaderGreen)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _kMint),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuotationsList() {
    return RefreshIndicator(
      onRefresh: _loadQuotations,
      color: _kHeaderGreen,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _quotations.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (ctx, idx) {
          final q = _quotations[idx];
          final qId = q['id']?.toString() ?? '';
          final providerName = q['provider_name']?.toString() ?? 'Verified Provider';
          final providerCategory = q['provider_category']?.toString() ?? widget.post.whoNeed;
          final rawPrice = q['price'] ?? 0.0;
          final price = double.tryParse(rawPrice.toString()) ?? 0.0;
          final note = q['note']?.toString() ?? 'Standard quote for labour and inspection.';
          final status = (q['status']?.toString() ?? 'pending').toLowerCase();
          final isAccepted = status == 'accepted';
          final isProcessing = _acceptingQuotationId == qId;

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isAccepted
                  ? (ThemeService.instance.isDarkMode ? _kHeaderGreen.withValues(alpha: 0.25) : const Color(0xFFEAF4FA))
                  : _kCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isAccepted ? _kMint : _kBorder,
                width: isAccepted ? 1.8 : 1.0,
              ),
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
                // Provider Info Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: _kMint.withValues(alpha: 0.2),
                          child: Text(
                            providerName.isNotEmpty ? providerName[0].toUpperCase() : 'P',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: _kHeaderGreen),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              providerName,
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _kText),
                            ),
                            Text(
                              providerCategory,
                              style: TextStyle(color: _kSubtext, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                    // Rating Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.star_rounded, size: 14, color: Color(0xFFFFA000)),
                          SizedBox(width: 4),
                          Text(
                            '4.9',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFFC67C00)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Note / Description
                Text(
                  note,
                  style: TextStyle(color: _kSubtext, fontSize: 13, height: 1.3),
                ),
                const SizedBox(height: 12),

                // Price & Action Row
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Quoted Amount', style: TextStyle(color: _kSubtext, fontSize: 11)),
                          Text(
                            'LKR ${price.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: ThemeService.instance.isDarkMode ? _kMint : _kHeaderGreen,
                            ),
                          ),
                        ],
                      ),
                      if (isAccepted)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: _kHeaderGreen,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: const [
                              Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'Accepted & Booked',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ],
                          ),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: isProcessing ? null : () => _handleAccept(q),
                          icon: isProcessing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.check_rounded, size: 16),
                          label: Text(isProcessing ? 'Confirming...' : 'Select Provider'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kHeaderGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
