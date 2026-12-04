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
  final _extra = TextEditingController(text: '0');
  final _reason = TextEditingController();
  final _notes = TextEditingController();
  final _terms = TextEditingController();
  final List<InvoiceItem> _parts = [];
  int _months = 3;
  bool _busy = false;
  InvoiceModel? get _sent => OrderService().getInvoice(widget.order.id);
  bool get _locked => _sent != null;
  double get _labour => double.tryParse(_extra.text) ?? 0;
  double get _partsTotal => _parts.fold(0, (sum, p) => sum + p.total);
  double get _total =>
      _sent?.grandTotal ?? widget.order.numericAmount + _labour + _partsTotal;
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
    _extra.text = '${sent?.additionalLaborCost ?? draft?['extra'] ?? 0}';
    _reason.text =
        sent?.additionalCostReason ?? draft?['reason']?.toString() ?? '';
    _notes.text =
        sent?.notes ??
        draft?['notes']?.toString() ??
        widget.completionNotes ??
        widget.order.completionNotes ??
        '';
    final warranty =
        widget.warranty ?? OrderService().getWarranty(widget.order.id);
    _terms.text = warranty?.terms ?? draft?['terms']?.toString() ?? 'Covers the completed workmanship and listed replaced parts, subject to the terms agreed with the customer.';
    _months =
        warranty?.warrantyDurationMonths ??
        (draft?['months'] as int?) ??
        _months;
    if (sent != null) {
      _parts.addAll(sent.partsItems);
    } else if (draft?['parts'] is List) {
      _parts.addAll(
        (draft!['parts'] as List).map(
          (p) => InvoiceItem.fromJson(Map<String, dynamic>.from(p as Map)),
        ),
      );
    }
  }

  void _changed() {
    if (_locked) return;
    setState(() {});
    OrderService().saveInvoiceDraft(widget.order.id, {
      'extra': _extra.text,
      'reason': _reason.text,
      'notes': _notes.text,
      'terms': _terms.text,
      'months': _months,
      'parts': _parts.map((p) => p.toJson()).toList(),
    });
  }

  @override
  void dispose() {
    _extra.dispose();
    _reason.dispose();
    _notes.dispose();
    _terms.dispose();
    super.dispose();
  }

  Future<void> _addPart() async {
    final name = TextEditingController();
    final price = TextEditingController();
    final quantity = TextEditingController(text: '1');
    final form = GlobalKey<FormState>();
    final result = await showDialog<InvoiceItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add materials / spare part'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Part / material name',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter a name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Unit price (LKR)',
                  ),
                  validator: (v) {
                    final p = double.tryParse(v ?? '');
                    return p == null || !p.isFinite || p <= 0
                        ? 'Enter a price greater than zero'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: quantity,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                  validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                      ? 'Enter a whole quantity greater than zero'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(
                  ctx,
                  InvoiceItem(
                    name: name.text.trim(),
                    price: double.parse(price.text),
                    quantity: int.parse(quantity.text),
                  ),
                );
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (result != null && mounted) {
      _parts.add(result);
      _changed();
    }
    // The route transition may still be reading its controllers this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      name.dispose();
      price.dispose();
      quantity.dispose();
    });
  }

  Future<void> _send() async {
    if (_busy || _locked || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final now = DateTime.now();
    final warranty = WarrantyModel.create(
      orderId: widget.order.id,
      clientName: widget.order.clientName,
      serviceType: widget.order.serviceType,
      warrantyDurationMonths: _months,
      partsReplaced: {
        ...widget.partsList,
        ..._parts.map((p) => p.name),
      }.toList(),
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
      additionalLaborCost: _labour,
      additionalCostReason: _reason.text.trim(),
      partsItems: List.of(_parts),
      warrantyId: warranty.id,
      warrantyDuration: warranty.durationLabel,
      notes: _notes.text.trim(),
      paymentMethod: 'Customer chooses',
      isPaid: false,
    );
    final saved = await OrderService().saveInvoice(invoice);
    if (saved) await OrderService().saveWarranty(warranty);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!saved) {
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
                      _summaryRow(
                        'Additional labour',
                        money(sent?.additionalLaborCost ?? _labour),
                      ),
                      _summaryRow(
                        'Materials / spare parts',
                        money(sent?.partsTotal ?? _partsTotal),
                      ),
                      const Divider(),
                      _summaryRow('Total', money(_total), bold: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (!_locked) ...[
                const Text(
                  'Additional labour',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const ValueKey('invoice-extra'),
                  controller: _extra,
                  onChanged: (_) => _changed(),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Extra labour charge (LKR)',
                    helperText: 'Keep 0 when no additional labour is charged.',
                  ),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    return n == null || !n.isFinite || n < 0
                        ? 'Enter zero or a positive amount'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('invoice-extra-reason'),
                  controller: _reason,
                  onChanged: (_) => _changed(),
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Reason for extra labour',
                  ),
                  validator: (v) =>
                      _labour > 0 && (v == null || v.trim().isEmpty)
                      ? 'Explain the additional charge'
                      : null,
                ),
                const SizedBox(height: 18),
              ] else if (sent!.additionalCostReason.isNotEmpty)
                Text('Additional labour: ${sent.additionalCostReason}'),
              const Text(
                'Materials / spare parts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              ..._parts.asMap().entries.map(
                (e) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(e.value.name),
                  subtitle: Text(
                    '${e.value.quantity} × ${money(e.value.price)}',
                  ),
                  trailing: _locked
                      ? Text(money(e.value.total))
                      : IconButton(
                          tooltip: 'Remove material',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            _parts.removeAt(e.key);
                            _changed();
                          },
                        ),
                ),
              ),
              if (_parts.isEmpty) const Text('No additional material charges.'),
              if (!_locked)
                OutlinedButton.icon(
                  onPressed: _addPart,
                  icon: const Icon(Icons.add),
                  label: const Text('Add material / spare part'),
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
                  onPressed:
                      _busy || widget.order.status != OrderStatus.completed
                      ? null
                      : _send,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(
                    _busy
                        ? 'Saving…'
                        : 'Send invoice & warranty${ApiConfig.frontendDemoMode ? ' (test)' : ''}',
                  ),
                ),
              if (widget.order.status != OrderStatus.completed)
                const Text('Complete the work before sending an invoice.'),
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
