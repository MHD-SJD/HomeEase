import 'package:flutter/material.dart';

import '../models/customer_order.dart';
import '../models/warranty_and_quotation.dart';
import '../services/order_service.dart';
import '../services/api_config.dart';
import '../theme/app_colors.dart';

class FinalInvoicePage extends StatefulWidget {
  final CustomerOrder order;
  final WarrantyModel? warranty;
  final List<String> partsList;
  final List<String>? completedTasks;
  final String? completionNotes;
  final int? elapsedWorkSeconds;
  const FinalInvoicePage({
    super.key,
    required this.order,
    this.warranty,
    this.partsList = const [],
    this.completedTasks,
    this.completionNotes,
    this.elapsedWorkSeconds,
  });
  @override
  State<FinalInvoicePage> createState() => _FinalInvoicePageState();
}

class _FinalInvoicePageState extends State<FinalInvoicePage> {
  final _form = GlobalKey<FormState>();
  final _notes = TextEditingController();
  final _terms = TextEditingController();
  int _months = 3;
  bool _busy = false;
  InvoiceModel? get _sent => OrderService().getInvoice(widget.order.id);
  bool get _locked => _sent != null;
  double get _total => _sent?.grandTotal ?? widget.order.numericAmount;
  String money(double n) => 'LKR ${n.toStringAsFixed(2)}';

  @override
  void initState() {
    super.initState();
    final draft = OrderService().invoiceDraft(widget.order.id);
    final sent = _sent;
    _months =
        widget.order.agreedWarrantyMonths ??
        widget.warranty?.warrantyDurationMonths ??
        3;
    _notes.text =
        sent?.notes ??
        draft?['notes']?.toString() ??
        widget.completionNotes ??
        widget.order.completionNotes ??
        '';
    final warranty =
        widget.warranty ?? OrderService().getWarranty(widget.order.id);
    _terms.text = warranty?.terms ?? draft?['terms']?.toString() ?? 'Covers the completed workmanship, subject to the terms agreed with the customer.';
    _months =
        warranty?.warrantyDurationMonths ??
        (draft?['months'] as int?) ??
        _months;
  }

  void _changed() {
    if (_locked) return;
    setState(() {});
    OrderService().saveInvoiceDraft(widget.order.id, {
      'notes': _notes.text,
      'terms': _terms.text,
      'months': _months,
    });
  }

  @override
  void dispose() {
    _notes.dispose();
    _terms.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || _locked || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    if (widget.order.status != OrderStatus.completed) {
      await OrderService().completeJob(
        widget.order,
        completionNotes: _notes.text.trim(),
      );
    }
    final now = DateTime.now();
    final warranty = WarrantyModel.create(
      orderId: widget.order.id,
      clientName: widget.order.clientName,
      serviceType: widget.order.serviceType,
      warrantyDurationMonths: _months,
      partsReplaced: widget.partsList,
      coveredTasks: widget.completedTasks ?? const [],
      terms: _terms.text.trim(),
      issuedDate: now,
    );
    final invoice = InvoiceModel(
      invoiceNumber: 'INV-${now.microsecondsSinceEpoch}',
      orderId: widget.order.id,
      clientName: widget.order.clientName,
      serviceType: widget.order.serviceType,
      baseEstimatePrice: widget.order.numericAmount,
      additionalLaborCost: 0,
      additionalCostReason: '',
      partsItems: const [],
      warrantyId: warranty.id,
      warrantyDuration: warranty.durationLabel,
      notes: _notes.text.trim(),
      paymentMethod: 'Customer chooses',
      isPaid: false,
    );
    final saved = await OrderService().saveInvoice(
      invoice,
      fallbackOrder: widget.order,
    );
    if (saved) await OrderService().saveWarranty(warranty);
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job completed & invoice sent successfully!'),
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            OrderService().errorMessage ?? 'Could not save the invoice.',
          ),
        ),
      );
    }
  }

  Future<void> _testPayment() async {
    final method = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Simulate customer payment',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const Text(
                'Testing only. This records a local payment result; no real payment is processed.',
              ),
              const SizedBox(height: 12),
              ...['Cash', 'Online', 'Card Pay'].map(
                (m) => ListTile(
                  title: Text(m),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(ctx, m),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (method == null || !mounted) return;
    final saved = await OrderService().recordCustomerPayment(
      widget.order,
      paymentMethod: method,
    );
    if (mounted) {
      setState(() {});
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment cannot be recorded for this invoice.'),
          ),
        );
      }
    }
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final sent = _sent;
    final paid = sent?.isPaid == true;
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7F5),
      appBar: AppBar(title: const Text('Invoice & Warranty')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(
                paid
                    ? 'Paid • ${sent!.paymentMethod}'
                    : sent != null
                    ? 'Invoice sent • Awaiting payment'
                    : 'Work completed • Prepare invoice',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.order.clientName} • ${widget.order.jobTitle ?? widget.order.serviceType}',
              ),
              if (sent != null) Text(sent.invoiceNumber),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _summaryRow(
                        'Agreed amount',
                        money(
                          sent?.baseEstimatePrice ?? widget.order.numericAmount,
                        ),
                      ),
                      const Divider(),
                      _summaryRow('Total', money(_total), bold: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Warranty',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (_locked)
                Text(sent!.warrantyDuration)
              else
                DropdownButtonFormField<int>(
                  initialValue: _months,
                  decoration: const InputDecoration(
                    labelText: 'Warranty duration',
                  ),
                  items: ({0, 1, 3, 6, 12, 24, _months}.toList()..sort())
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m == 0 ? 'No warranty' : '$m months'),
                        ),
                      )
                      .toList(),
                  onChanged: (m) {
                    _months = m!;
                    _changed();
                  },
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _terms,
                readOnly: _locked,
                maxLines: 3,
                onChanged: (_) => _changed(),
                decoration: const InputDecoration(
                  labelText: 'Coverage and warranty terms',
                ),
                validator: (v) => _months > 0 && (v == null || v.trim().isEmpty)
                    ? 'Enter warranty terms'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notes,
                readOnly: _locked,
                maxLines: 3,
                onChanged: (_) => _changed(),
                decoration: const InputDecoration(
                  labelText: 'Service / invoice notes',
                ),
              ),
              const SizedBox(height: 24),
              if (!_locked)
                FilledButton.icon(
                  key: const ValueKey('send-invoice'),
                  onPressed: _busy ? null : _send,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(
                    _busy
                        ? 'Completing…'
                        : 'Complete & Send Invoice${ApiConfig.frontendDemoMode ? ' (test)' : ''}',
                  ),
                ),
              if (_locked && !paid && ApiConfig.frontendDemoMode)
                OutlinedButton.icon(
                  onPressed: _testPayment,
                  icon: const Icon(Icons.science_outlined),
                  label: const Text('Test: customer payment'),
                ),
              if (paid)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Payment recorded. This job is complete.',
                    style: TextStyle(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}
