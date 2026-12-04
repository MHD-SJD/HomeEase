import 'package:flutter/material.dart';
import '../models/customer_order.dart';
import '../models/warranty_and_quotation.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';

class SubmitQuotationPage extends StatefulWidget {
  final CustomerOrder order;

  const SubmitQuotationPage({
    super.key,
    required this.order,
  });

  @override
  State<SubmitQuotationPage> createState() => _SubmitQuotationPageState();
}

class _SubmitQuotationPageState extends State<SubmitQuotationPage> {
  final _formKey = GlobalKey<FormState>();
  final _laborCostController = TextEditingController();
  final _materialsCostController = TextEditingController();
  final _hoursController = TextEditingController(text: '2');
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Default estimate populated from customer order if applicable
    final initial = widget.order.numericAmount > 0
        ? (widget.order.numericAmount * 0.7).toStringAsFixed(0)
        : '60';
    _laborCostController.text = initial.length > 2 ? initial : '2500';
    _materialsCostController.text = '1000';
  }

  @override
  void dispose() {
    _laborCostController.dispose();
    _materialsCostController.dispose();
    _hoursController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double get _laborCost => double.tryParse(_laborCostController.text) ?? 0.0;
  double get _materialsCost => double.tryParse(_materialsCostController.text) ?? 0.0;
  double get _totalEstimate => _laborCost + _materialsCost;

  Future<void> _handleSubmitQuotation() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final quotation = QuotationModel(
      orderId: widget.order.id,
      laborCost: _laborCost,
      materialsCost: _materialsCost,
      estimatedHours: int.tryParse(_hoursController.text) ?? 2,
      notes: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : 'Standard labor and safety hardware included. Warranty applies upon completion.',
    );

    final success = await OrderService().submitQuotation(quotation);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen, size: 28),
              SizedBox(width: 8),
              Text('Quotation Sent!'),
            ],
          ),
          content: Text(
            'Your detailed quotation of LKR ${_totalEstimate.toStringAsFixed(2)} has been sent to ${widget.order.clientName}. The booking is now recorded as Accepted.',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.pop(ctx); // Close dialog
                Navigator.pop(context, true); // Return to caller
              },
              child: const Text('Back to Requests'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(OrderService().errorMessage ?? 'Failed to submit quotation.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: const Text('Submit Quotation'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Client & Service Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Order #${widget.order.id}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.lightMint,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            widget.order.serviceType,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.deepEvergreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.order.clientName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkForest,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.order.clientAddress,
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Text(
                      'Issue: ${widget.order.description}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Quotation Form Fields
              const Text(
                'Quote Breakdown',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _laborCostController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Labor Fee (LKR)',
                        prefixText: 'LKR ',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Enter labor fee';
                        if (double.tryParse(val) == null) return 'Invalid number';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _materialsCostController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Materials (LKR)',
                        prefixText: 'LKR ',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Enter materials fee';
                        if (double.tryParse(val) == null) return 'Invalid number';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _hoursController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Estimated Duration (Hours)',
                  suffixText: 'hrs',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Enter duration';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Quotation Terms & Part Notes',
                  hintText: 'e.g., Replacement brass cartridge included. Valid for 7 days.',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Total Calculation Banner Card with 12% Fee Breakdown
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.lightMint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.softSage.withValues(alpha: 0.6)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Total Proposed Quote',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.deepEvergreen,
                              ),
                            ),
                            Text(
                              'Client quotation amount',
                              style: TextStyle(fontSize: 11, color: AppColors.richForest),
                            ),
                          ],
                        ),
                        Text(
                          'LKR ${_totalEstimate.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Platform Fee (12% Commission):',
                          style: TextStyle(fontSize: 12, color: AppColors.richForest),
                        ),
                        Text(
                          '- LKR ${(_totalEstimate * 0.12).toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.redAccent),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Your Net Earnings (88%):',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.deepEvergreen),
                        ),
                        Text(
                          'LKR ${(_totalEstimate * 0.88).toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.deepEvergreen),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '* 12% platform fee will be deducted from your wallet upon client acceptance.',
                      style: TextStyle(fontSize: 10, color: Colors.black54, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _isSubmitting ? 'Submitting Quotation...' : 'Send Quote to Client',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  onPressed: _isSubmitting ? null : _handleSubmitQuotation,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

