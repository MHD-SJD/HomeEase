import 'package:flutter/material.dart';

import '../models/customer_order.dart';
import '../models/warranty_and_quotation.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import 'final_invoice_page.dart';

class WarrantyGeneratorPage extends StatefulWidget {
  final CustomerOrder order;
  final List<String>? initialTasks;
  final String? completionNotes;
  final bool isCompletingJob;

  const WarrantyGeneratorPage({
    super.key,
    required this.order,
    this.initialTasks,
    this.completionNotes,
    this.isCompletingJob = false,
  });

  @override
  State<WarrantyGeneratorPage> createState() => _WarrantyGeneratorPageState();
}

class _WarrantyGeneratorPageState extends State<WarrantyGeneratorPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _clientNameController;
  late TextEditingController _serviceTypeController;
  final TextEditingController _partController = TextEditingController();
  final TextEditingController _taskController = TextEditingController();
  late TextEditingController _termsController;

  late DateTime _issuedDate;
  int _warrantyMonths = 6;
  final List<String> _partsList = [];
  final List<String> _coveredTasks = [];
  bool _isSaving = false;
  WarrantyModel? _savedWarranty;

  // Preset Terms & Conditions templates
  static const Map<String, String> _termsPresets = {
    'Standard': 'Covers all service labor and workmanship defects. Excludes accidental physical damage, unauthorized customer tampering, or normal wear and tear.',
    'Comprehensive': 'Comprehensive warranty covering both replaced hardware parts and technician labor. Free follow-up inspection provided if any issue recurs within the validity period.',
    'Leak & Pipe Proof': 'Guarantees all joint seals, pressure valves, and plumbing fittings against leakage under standard domestic operating pressures.',
    'Electrical & Power': 'Covers wiring continuity, circuit breaker performance, and terminal connections against overheating and electrical faults.',
  };

  @override
  void initState() {
    super.initState();
    _warrantyMonths = widget.order.agreedWarrantyMonths ?? _warrantyMonths;
    _clientNameController = TextEditingController(
      text: widget.order.clientName,
    );
    _serviceTypeController = TextEditingController(
      text: widget.order.serviceType,
    );
    _issuedDate = widget.order.completedAt ?? DateTime.now();

    _termsController = TextEditingController(
      text: _termsPresets['Comprehensive'],
    );

    if (widget.initialTasks != null && widget.initialTasks!.isNotEmpty) {
      _coveredTasks.addAll(widget.initialTasks!);
    }

    // Check if warranty already exists in OrderService
    _savedWarranty = OrderService().getWarranty(widget.order.id);
    if (_savedWarranty != null) {
      _warrantyMonths = _savedWarranty!.warrantyDurationMonths;
      _partsList.addAll(_savedWarranty!.partsReplaced);
      _coveredTasks.addAll(_savedWarranty!.coveredTasks);
      _termsController.text = _savedWarranty!.terms;
      _issuedDate = _savedWarranty!.issuedDate;
    } else {
      // Add default recommended parts based on service type if empty
      final type = widget.order.serviceType.toLowerCase();
      if (type.contains('leak') || type.contains('pipe')) {
        _partsList.add('High-pressure PTFE Washer Rings');
        _partsList.add('Brass Mixer Valve Cartridge');
      } else if (type.contains('ac') || type.contains('air')) {
        _partsList.add('45uF Motor Run Capacitor');
        _partsList.add('Refrigerant Flare Nut Seals');
      } else if (type.contains('electric') || type.contains('breaker')) {
        _partsList.add('32A Miniature Circuit Breaker (MCB)');
      }
    }
  }

  @override
  void dispose() {
    _clientNameController.dispose();
    _serviceTypeController.dispose();
    _partController.dispose();
    _taskController.dispose();
    _termsController.dispose();
    super.dispose();
  }

  DateTime _calculateExpiryDate() {
    return DateTime(
      _issuedDate.year,
      _issuedDate.month + _warrantyMonths,
      _issuedDate.day,
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  void _addPart() {
    final text = _partController.text.trim();
    if (text.isNotEmpty) {
      setState(() {
        _partsList.add(text);
        _partController.clear();
      });
    }
  }

  void _removePart(int index) {
    setState(() {
      _partsList.removeAt(index);
    });
  }

  void _addTask() {
    final text = _taskController.text.trim();
    if (text.isNotEmpty) {
      setState(() {
        _coveredTasks.add(text);
        _taskController.clear();
      });
    }
  }

  void _removeTask(int index) {
    setState(() {
      _coveredTasks.removeAt(index);
    });
  }

  Future<void> _handleGenerateWarranty() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final warranty = WarrantyModel.create(
      orderId: widget.order.id,
      clientName: _clientNameController.text.trim(),
      serviceType: _serviceTypeController.text.trim(),
      warrantyDurationMonths: _warrantyMonths,
      partsReplaced: List.from(_partsList),
      coveredTasks: List.from(_coveredTasks),
      terms: _termsController.text.trim(),
      issuedDate: _issuedDate,
    );

    // Save warranty
    await OrderService().saveWarranty(warranty);

    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _savedWarranty = warranty;
    });

    // If completing job from execution flow, proceed directly to Invoice & Pricing page
    if (widget.isCompletingJob) {
      final finished = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => FinalInvoicePage(
            order: widget.order,
            warranty: warranty,
            partsList: List.from(_partsList),
            completedTasks: List.from(_coveredTasks),
            completionNotes: widget.completionNotes,
          ),
        ),
      );

      if (finished == true && mounted) {
        Navigator.pop(context, true); // Pop back to JobDetailsPage
      }
      return;
    }

    // Show Completion Celebration Dialog with Certificate and Invoice options
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: const [
            Icon(
              Icons.verified_rounded,
              color: AppColors.primaryGreen,
              size: 28,
            ),
            SizedBox(width: 8),
            Text('E-Warranty Issued!'),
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
                  Text(
                    'Certificate: ${warranty.id}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepEvergreen,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Client: ${warranty.clientName}'),
                  Text('Valid Duration: ${warranty.durationLabel}'),
                  Text('Valid Until: ${_formatDate(warranty.expiryDate)}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Digital certificate has been signed and delivered to the client app.',
              style: TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FinalInvoicePage(
                    order: widget.order,
                    warranty: warranty,
                    partsList: List.from(_partsList),
                    completedTasks: List.from(_coveredTasks),
                    completionNotes: widget.completionNotes,
                  ),
                ),
              );
            },
            child: const Text('Create / View Invoice'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context, true); // Pop back to JobDetailsPage
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final expiryDate = _calculateExpiryDate();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: Text(
          widget.isCompletingJob
              ? 'Complete Job & Issue E-Warranty'
              : 'Digital E-Warranty Certificate',
        ),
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
              // Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.lightMint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      color: AppColors.deepEvergreen,
                      size: 26,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Official Digital E-Warranty Certificate',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.deepEvergreen,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.isCompletingJob
                                ? 'Review dates, validity duration & terms to finalize this job.'
                                : 'Manage and verify digital warranty parameters for customer assurance.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Live Certificate Preview Card
              _buildOfficialCertificateCard(expiryDate),
              const SizedBox(height: 20),

              // Certificate Parameters Form
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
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
                    Row(
                      children: const [
                        Icon(
                          Icons.edit_note_rounded,
                          color: AppColors.primaryGreen,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Certificate Details & Terms',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkForest,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),

                    // Client Name
                    const Text(
                      'Client Full Name',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkForest,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _clientNameController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: AppColors.primaryGreen,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty
                          ? 'Client name required'
                          : null,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),

                    // Dates Grid: Issued On Date & Valid Until Date
                    Row(
                      children: [
                        // Issued On Date
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Issued On Date',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkForest,
                                ),
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: _issuedDate,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2035),
                                  );
                                  if (picked != null) {
                                    setState(() => _issuedDate = picked);
                                  }
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9FAFB),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_rounded,
                                        size: 16,
                                        color: AppColors.primaryGreen,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _formatDate(_issuedDate),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Valid Until Date (Computed)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Valid Until Date',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkForest,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFBBF7D0),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.event_available_rounded,
                                      size: 16,
                                      color: AppColors.primaryGreen,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _formatDate(expiryDate),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: AppColors.deepEvergreen,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Validity Period Duration (Choice Chips)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Valid Time Period Duration',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkForest,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.lightMint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$_warrantyMonths Months Coverage',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.deepEvergreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          [
                            {'months': 1, 'label': '1 Month'},
                            {'months': 3, 'label': '3 Months'},
                            {'months': 6, 'label': '6 Months (Std)'},
                            {'months': 12, 'label': '1 Year'},
                            {'months': 24, 'label': '2 Years'},
                          ].map((item) {
                            final m = item['months'] as int;
                            final label = item['label'] as String;
                            final isSelected = _warrantyMonths == m;

                            return ChoiceChip(
                              label: Text(label),
                              selected: isSelected,
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() => _warrantyMonths = m);
                                }
                              },
                              selectedColor: AppColors.lightMint,
                              backgroundColor: const Color(0xFFF9FAFB),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? AppColors.deepEvergreen
                                    : Colors.grey.shade800,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                fontSize: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.primaryGreen
                                      : Colors.grey.shade300,
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // Terms and Conditions Input (Fully Editable)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text(
                          'Terms and Conditions (T&C)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkForest,
                          ),
                        ),
                        Text(
                          'Editable',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Choose a template or write custom warranty terms below:',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Preset Template Chips
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _termsPresets.keys.map((presetKey) {
                        return ActionChip(
                          avatar: const Icon(
                            Icons.paste_rounded,
                            size: 14,
                            color: AppColors.primaryGreen,
                          ),
                          backgroundColor: const Color(0xFFF3F4F6),
                          label: Text(
                            presetKey,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              _termsController.text = _termsPresets[presetKey]!;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _termsController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Enter warranty terms, exclusions, and labor coverage details...',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty
                          ? 'Terms and conditions required'
                          : null,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 18),

                    // Covered Work & Repaired Tasks List
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Covered Tasks & Work Done',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkForest,
                          ),
                        ),
                        Text(
                          '${_coveredTasks.length} items',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _taskController,
                            decoration: InputDecoration(
                              hintText: 'Add task covered under warranty...',
                              hintStyle: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 12,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                            ),
                            onSubmitted: (_) => _addTask(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(
                            Icons.add_circle,
                            color: AppColors.primaryGreen,
                          ),
                          onPressed: _addTask,
                        ),
                      ],
                    ),
                    if (_coveredTasks.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: List.generate(_coveredTasks.length, (index) {
                          return Chip(
                            backgroundColor: const Color(0xFFF0FDF4),
                            label: Text(
                              _coveredTasks[index],
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.deepEvergreen,
                              ),
                            ),
                            deleteIcon: const Icon(Icons.close, size: 14),
                            onDeleted: () => _removeTask(index),
                          );
                        }),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Replaced Hardware & Parts
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Replaced Components & Hardware',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkForest,
                          ),
                        ),
                        Text(
                          '${_partsList.length} parts',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _partController,
                            decoration: InputDecoration(
                              hintText:
                                  'Add part (e.g. Capacitor, Valve seal)...',
                              hintStyle: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 12,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                            ),
                            onSubmitted: (_) => _addPart(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(
                            Icons.add_circle,
                            color: AppColors.primaryGreen,
                          ),
                          onPressed: _addPart,
                        ),
                      ],
                    ),
                    if (_partsList.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: List.generate(_partsList.length, (index) {
                          return Chip(
                            backgroundColor: AppColors.lightMint,
                            label: Text(
                              _partsList[index],
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.deepEvergreen,
                              ),
                            ),
                            deleteIcon: const Icon(Icons.close, size: 14),
                            onDeleted: () => _removePart(index),
                          );
                        }),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Primary Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.verified_rounded),
                        label: Text(
                          widget.isCompletingJob
                              ? '✓ Issue E-Warranty & Proceed to Invoice →'
                              : (_savedWarranty != null
                                    ? 'Update Certificate'
                                    : 'Generate & Issue E-Warranty'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        onPressed: _isSaving ? null : _handleGenerateWarranty,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOfficialCertificateCard(DateTime expiryDate) {
    final certId =
        _savedWarranty?.id ?? 'WAR-${widget.order.id.replaceAll('#', '')}-CERT';
    final clientName = _clientNameController.text.trim().isNotEmpty
        ? _clientNameController.text.trim()
        : widget.order.clientName;
    final terms = _termsController.text.trim();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF10B981), width: 1.8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Certificate Top Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.deepEvergreen, AppColors.primaryGreen],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(
                      Icons.verified_rounded,
                      color: Color(0xFF4ADE80),
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'DIGITAL E-WARRANTY',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    certId,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Client Name & Service
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CLIENT NAME',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            clientName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkForest,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.order.serviceType,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightMint,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'VALIDITY',
                            style: TextStyle(
                              fontSize: 9,
                              color: AppColors.deepEvergreen,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '$_warrantyMonths Mo',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.deepEvergreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),

                // Issued Date, Valid Until Date & Duration
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildCertField(
                      'ISSUED ON',
                      _formatDate(_issuedDate),
                      Icons.today_rounded,
                    ),
                    _buildCertField(
                      'VALID UNTIL',
                      _formatDate(expiryDate),
                      Icons.event_available_rounded,
                      isHighlight: true,
                    ),
                    _buildCertField(
                      'DURATION',
                      '$_warrantyMonths Months',
                      Icons.timelapse_rounded,
                    ),
                  ],
                ),

                // Covered Tasks / Work Items
                if (_coveredTasks.isNotEmpty) ...[
                  const Divider(height: 20),
                  const Text(
                    'COVERED WORK PERFORMED',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _coveredTasks.take(3).map((task) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2.0),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              size: 12,
                              color: AppColors.primaryGreen,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                task,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkForest,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],

                // Terms and Conditions Section on the Certificate
                const Divider(height: 20),
                const Text(
                  'TERMS & CONDITIONS',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Text(
                    terms.isNotEmpty ? terms : 'Standard manufacturer defects & workmanship warranty applies.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade800,
                      height: 1.35,
                    ),
                  ),
                ),

                // Digital Verified Seal
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 13,
                          color: AppColors.primaryGreen,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Digitally Signed & Blockchain Verified',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.deepEvergreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: const [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 18,
                          color: Colors.black54,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'VERIFIED',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCertField(
    String label,
    String value,
    IconData icon, {
    bool isHighlight = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 11,
              color: isHighlight ? AppColors.primaryGreen : Colors.grey,
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isHighlight ? AppColors.deepEvergreen : AppColors.darkForest,
          ),
        ),
      ],
    );
  }
}
