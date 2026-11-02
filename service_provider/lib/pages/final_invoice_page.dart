import 'package:flutter/material.dart';
import '../models/customer_order.dart';
import '../models/warranty_and_quotation.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import '../routers/app_routes.dart';

class FinalInvoicePage extends StatefulWidget {
  final CustomerOrder order;
  final WarrantyModel warranty;
  final List<String> partsList;
  final List<String>? completedTasks;
  final String? completionNotes;

  const FinalInvoicePage({
    super.key,
    required this.order,
    required this.warranty,
    required this.partsList,
    this.completedTasks,
    this.completionNotes,
  });

  @override
  State<FinalInvoicePage> createState() => _FinalInvoicePageState();
}

class _FinalInvoicePageState extends State<FinalInvoicePage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _basePriceController;
  final TextEditingController _extraCostController = TextEditingController(text: '0');
  final TextEditingController _extraReasonController = TextEditingController();
  final TextEditingController _newPartNameController = TextEditingController();
  final TextEditingController _newPartPriceController = TextEditingController();
  final TextEditingController _invoiceNotesController = TextEditingController();

  bool _hasExtraCost = false;
  String _selectedPaymentMethod = 'In-App Online Payment';
  bool _isFinalizing = false;

  late List<InvoiceItem> _invoiceParts;

  @override
  void initState() {
    super.initState();
    // Base estimated price from customer order
    final base = widget.order.numericAmount > 0
        ? widget.order.numericAmount.toStringAsFixed(2)
        : '95.00';
    _basePriceController = TextEditingController(text: base);

    // Initialize invoice parts from warranty parts list
    _invoiceParts = widget.partsList.map((part) {
      double defaultPrice = 20.0;
      final pLower = part.toLowerCase();
      if (pLower.contains('compressor') || pLower.contains('motor')) {
        defaultPrice = 45.0;
      } else if (pLower.contains('valve') || pLower.contains('breaker') || pLower.contains('cartridge')) {
        defaultPrice = 25.0;
      } else if (pLower.contains('seal') || pLower.contains('washer') || pLower.contains('ring')) {
        defaultPrice = 12.0;
      }
      return InvoiceItem(name: part, price: defaultPrice, quantity: 1);
    }).toList();

    _invoiceNotesController.text =
        'Thank you for trusting our service. All service labor and replaced components are guaranteed under Digital Warranty #${widget.warranty.id} for ${widget.warranty.durationLabel}.';
  }

  @override
  void dispose() {
    _basePriceController.dispose();
    _extraCostController.dispose();
    _extraReasonController.dispose();
    _newPartNameController.dispose();
    _newPartPriceController.dispose();
    _invoiceNotesController.dispose();
    super.dispose();
  }

  double get _baseCost => double.tryParse(_basePriceController.text) ?? 0.0;
  double get _extraCost => _hasExtraCost ? (double.tryParse(_extraCostController.text) ?? 0.0) : 0.0;
  double get _partsTotal => _invoiceParts.fold(0.0, (sum, item) => sum + item.total);
  double get _grandTotal => _baseCost + _extraCost + _partsTotal;

  void _addNewPart() {
    final name = _newPartNameController.text.trim();
    final price = double.tryParse(_newPartPriceController.text.trim()) ?? 0.0;

    if (name.isNotEmpty && price > 0) {
      setState(() {
        _invoiceParts.add(InvoiceItem(name: name, price: price, quantity: 1));
        _newPartNameController.clear();
        _newPartPriceController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added "$name" (\$${price.toStringAsFixed(2)}) to invoice'),
          backgroundColor: AppColors.primaryGreen,
          duration: const Duration(milliseconds: 1200),
        ),
      );
    }
  }

  void _removePart(int index) {
    setState(() {
      _invoiceParts.removeAt(index);
    });
  }

  Future<void> _handleCompleteAndIssueInvoice() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isFinalizing = true);

    final now = DateTime.now();
    final invoiceNumber = 'INV-${widget.order.id.replaceAll('#', '')}-${now.millisecondsSinceEpoch.toString().substring(7)}';

    final invoice = InvoiceModel(
      invoiceNumber: invoiceNumber,
      orderId: widget.order.id,
      clientName: widget.order.clientName,
      serviceType: widget.order.serviceType,
      baseEstimatePrice: _baseCost,
      additionalLaborCost: _extraCost,
      additionalCostReason: _extraReasonController.text.trim(),
      partsItems: List.from(_invoiceParts),
      warrantyId: widget.warranty.id,
      warrantyDuration: widget.warranty.durationLabel,
      paymentMethod: _selectedPaymentMethod,
      notes: _invoiceNotesController.text.trim(),
    );

    // Save invoice & update order amount to grand total
    await OrderService().saveInvoice(invoice);

    // Complete order in OrderService
    await OrderService().completeJob(
      widget.order,
      completionNotes: widget.completionNotes ?? 'Job completed with final invoice $invoiceNumber.',
    );

    if (!mounted) return;
    setState(() => _isFinalizing = false);

    // Show Invoice Receipt Success Dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: const [
            Icon(Icons.receipt_long_rounded, color: AppColors.primaryGreen, size: 28),
            SizedBox(width: 8),
            Text('Invoice Generated!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        invoice.invoiceNumber,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.deepEvergreen),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('ISSUED', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Text('Client: ${invoice.clientName}'),
                  Text('Base Service: \$${_baseCost.toStringAsFixed(2)}'),
                  if (_extraCost > 0)
                    Text('Extra Charges: +\$${_extraCost.toStringAsFixed(2)} (${invoice.additionalCostReason})', style: const TextStyle(color: Colors.orange)),
                  if (_partsTotal > 0)
                    Text('Hardware Parts: +\$${_partsTotal.toStringAsFixed(2)} (${_invoiceParts.length} items)'),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Bill:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        '\$${_grandTotal.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.primaryGreen),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF10B981)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Digital Warranty #${widget.warranty.id} is active (${widget.warranty.durationLabel}).',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.deepEvergreen),
                  ),
                ),
              ],
            ),
          ],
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
              Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (route) => false);
            },
            child: const Text('Finish Order'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: const Text('Final Job Invoice & Billing'),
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
              // Client & Order Header Card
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
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.order.clientName,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                            ),
                            const SizedBox(height: 2),
                            Text(widget.order.serviceType, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.lightMint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Order #${widget.order.id}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.deepEvergreen),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        const Icon(Icons.verified_outlined, size: 16, color: AppColors.primaryGreen),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Linked Warranty: ${widget.warranty.id} • ${widget.warranty.durationLabel}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.deepEvergreen),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 1. Base Estimated Price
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
                      children: const [
                        Text(
                          '1. Base Service / Estimate Price',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                        ),
                        Text('Original Quote', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _basePriceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.attach_money_rounded, color: AppColors.primaryGreen),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      validator: (val) => val == null || double.tryParse(val) == null ? 'Enter valid base amount' : null,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Standard labor and diagnostics as scheduled in initial booking.',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Additional Charges Above Estimate (Wedipura Ganayanna nam)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _hasExtraCost ? Colors.orange.shade300 : Colors.grey.shade200,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.add_shopping_cart_rounded, size: 18, color: Colors.orange),
                            SizedBox(width: 8),
                            Text(
                              '2. Additional Charges (Above Estimate)',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                            ),
                          ],
                        ),
                        Switch(
                          value: _hasExtraCost,
                          activeThumbColor: Colors.orange,
                          onChanged: (val) {
                            setState(() {
                              _hasExtraCost = val;
                              if (val && _extraCostController.text == '0') {
                                _extraCostController.text = '25.00';
                                _extraReasonController.text = 'Unforeseen labor and extra installation time';
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    Text(
                      'Turn on if actual work exceeded original quote due to complications or extra labor.',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                    if (_hasExtraCost) ...[
                      const SizedBox(height: 12),
                      // Quick Chips for Extra Reasons
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          {'label': 'Difficult Access (+ \$20)', 'amount': '20.00', 'reason': 'Difficult physical access & wall clearance'},
                          {'label': 'Emergency / Urgent (+ \$35)', 'amount': '35.00', 'reason': 'Emergency call-out & urgent completion fee'},
                          {'label': 'Extra 1hr Labor (+ \$25)', 'amount': '25.00', 'reason': '1 hour additional troubleshooting & repair work'},
                          {'label': 'Pipe Re-routing (+ \$30)', 'amount': '30.00', 'reason': 'Obstacle clearance and pipe rerouting'},
                        ].map((chip) {
                          return ActionChip(
                            avatar: const Icon(Icons.bolt, size: 14, color: Colors.orange),
                            backgroundColor: Colors.orange.shade50,
                            label: Text(
                              chip['label']!,
                              style: TextStyle(fontSize: 11, color: Colors.orange.shade900, fontWeight: FontWeight.w600),
                            ),
                            onPressed: () {
                              setState(() {
                                _extraCostController.text = chip['amount']!;
                                _extraReasonController.text = chip['reason']!;
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _extraCostController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.attach_money_rounded, color: Colors.orange),
                                labelText: 'Extra Amount (\$)',
                                filled: true,
                                fillColor: const Color(0xFFF9FAFB),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _extraReasonController,
                              decoration: InputDecoration(
                                labelText: 'Reason for Extra Charge',
                                hintText: 'e.g. Extra 1 hr troubleshooting',
                                filled: true,
                                fillColor: const Color(0xFFF9FAFB),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: Colors.grey.shade300),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Replaced Hardware / Materials Parts with individual itemized prices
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
                        Row(
                          children: const [
                            Icon(Icons.precision_manufacturing_rounded, size: 18, color: AppColors.primaryGreen),
                            SizedBox(width: 8),
                            Text(
                              '3. Hardware Parts & Materials Pricing',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.lightMint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Parts Total: \$${_partsTotal.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.deepEvergreen),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter prices for all replaced hardware components and parts installed:',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 12),

                    // List of Parts
                    if (_invoiceParts.isNotEmpty)
                      Column(
                        children: List.generate(_invoiceParts.length, (index) {
                          final item = _invoiceParts[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF9FAFB),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Qty: ${item.quantity} × \$${item.price.toStringAsFixed(2)}',
                                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ),
                                ),
                                // Price Input
                                SizedBox(
                                  width: 80,
                                  height: 38,
                                  child: TextFormField(
                                    initialValue: item.price.toStringAsFixed(2),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                    decoration: InputDecoration(
                                      prefixText: '\$ ',
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide(color: Colors.grey.shade300),
                                      ),
                                    ),
                                    onChanged: (val) {
                                      final newPrice = double.tryParse(val) ?? 0.0;
                                      setState(() {
                                        item.price = newPrice;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Subtotal
                                SizedBox(
                                  width: 60,
                                  child: Text(
                                    '\$${item.total.toStringAsFixed(2)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryGreen, fontSize: 13),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                                  onPressed: () => _removePart(index),
                                ),
                              ],
                            ),
                          );
                        }),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Text(
                          'No hardware parts added. Use the input below to add replaced parts.',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                        ),
                      ),

                    // Add new part row
                    const Divider(height: 16),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _newPartNameController,
                            decoration: InputDecoration(
                              hintText: 'New Part Name (e.g., Capacitor)',
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _newPartPriceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              prefixText: '\$ ',
                              hintText: 'Price',
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                            onSubmitted: (_) => _addNewPart(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: _addNewPart,
                          child: const Text('+ Add', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Grand Total & Cost Breakdown Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.deepEvergreen, AppColors.primaryGreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryGreen.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'FINAL INVOICE SUMMARY',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text('TOTAL PAYABLE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white24, height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Base Service Estimate:', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        Text('\$${_baseCost.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    if (_hasExtraCost && _extraCost > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Extra Work / Charges:', style: TextStyle(color: Colors.orange.shade200, fontSize: 13)),
                          Text('+\$${_extraCost.toStringAsFixed(2)}', style: TextStyle(color: Colors.orange.shade200, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                    if (_partsTotal > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Hardware / Parts (${_invoiceParts.length}):', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          Text('+\$${_partsTotal.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                    const Divider(color: Colors.white38, height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Grand Total Amount:',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          '\$${_grandTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Color(0xFF4ADE80),
                            fontWeight: FontWeight.w900,
                            fontSize: 26,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Payment Method Choice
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
                    const Text(
                      'Payment Method',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        'Cash Payment',
                        'In-App Online Payment',
                        'Bank Transfer',
                      ].map((method) {
                        final isSel = _selectedPaymentMethod == method;
                        return ChoiceChip(
                          label: Text(method),
                          selected: isSel,
                          onSelected: (val) {
                            if (val) setState(() => _selectedPaymentMethod = method);
                          },
                          selectedColor: AppColors.lightMint,
                          backgroundColor: const Color(0xFFF9FAFB),
                          labelStyle: TextStyle(
                            fontSize: 11,
                            fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                            color: isSel ? AppColors.deepEvergreen : Colors.black87,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Action Button to Issue Invoice & Settle
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: _isFinalizing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_rounded),
                  label: Text(
                    '✓ Issue Final Invoice (\$${_grandTotal.toStringAsFixed(2)}) & Finish Job',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  onPressed: _isFinalizing ? null : _handleCompleteAndIssueInvoice,
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

