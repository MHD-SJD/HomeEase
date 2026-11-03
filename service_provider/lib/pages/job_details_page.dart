import 'dart:async';
import 'package:flutter/material.dart';
import '../models/customer_order.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import 'submit_quotation_page.dart';
import 'warranty_generator_page.dart';
import 'final_invoice_page.dart';

class EvidencePhoto {
  final String title;
  final String category; // 'Before Work', 'During Work', 'After Work'
  final DateTime takenAt;

  EvidencePhoto({
    required this.title,
    required this.category,
    required this.takenAt,
  });
}

class JobDetailsPage extends StatefulWidget {
  final CustomerOrder order;

  const JobDetailsPage({
    super.key,
    required this.order,
  });

  @override
  State<JobDetailsPage> createState() => _JobDetailsPageState();
}

class _JobDetailsPageState extends State<JobDetailsPage> {
  late CustomerOrder _currentOrder;
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _newWorkItemController = TextEditingController();

  final List<EvidencePhoto> _evidencePhotos = [];
  final List<String> _completedWorkItems = [];

  Timer? _workTimer;
  int _elapsedSeconds = 0;
  DateTime? _workStartTime;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    _currentOrder = widget.order;

    // If order is already in progress, start the timer
    if (_currentOrder.status == OrderStatus.inProgress) {
      _startTimer(initialSeconds: 840); // e.g. 14 minutes elapsed
    }
  }

  @override
  void dispose() {
    _workTimer?.cancel();
    _notesController.dispose();
    _newWorkItemController.dispose();
    super.dispose();
  }

  void _startTimer({int initialSeconds = 0}) {
    _workTimer?.cancel();
    _elapsedSeconds = initialSeconds;
    _workStartTime ??= DateTime.now().subtract(Duration(seconds: initialSeconds));
    _workTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _elapsedSeconds++;
        });
      }
    });
  }

  String _formatElapsedTime(int totalSeconds) {
    final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  void _addEvidencePhoto(String category) {
    setState(() {
      final id = DateTime.now().millisecondsSinceEpoch % 10000;
      final prefix = category.contains('Before')
          ? 'BEFORE'
          : category.contains('During')
              ? 'PROGRESS'
              : 'AFTER';
      _evidencePhotos.add(
        EvidencePhoto(
          title: '${prefix}_IMG_$id.jpg',
          category: category,
          takenAt: DateTime.now(),
        ),
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$category photo attached successfully!'),
        backgroundColor: AppColors.primaryGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _removeEvidencePhoto(int index) {
    setState(() {
      _evidencePhotos.removeAt(index);
    });
  }

  void _addWorkItem(String task) {
    final trimmed = task.trim();
    if (trimmed.isEmpty) return;

    setState(() {
      _completedWorkItems.add(trimmed);
      _newWorkItemController.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added work item: "$trimmed"'),
        backgroundColor: AppColors.primaryGreen,
        duration: const Duration(milliseconds: 1200),
      ),
    );
  }

  void _removeWorkItem(int index) {
    setState(() {
      _completedWorkItems.removeAt(index);
    });
  }

  List<String> _getSuggestedTasks() {
    final type = _currentOrder.serviceType.toLowerCase();
    if (type.contains('ac') || type.contains('air')) {
      return [
        'Cleaned indoor filter & cooling coils',
        'Flushed condenser drainage pipe',
        'Refilled R410A refrigerant gas (450g)',
        'Tested motor capacitor & fan speed',
        'Calibrated remote & thermostat sensor',
      ];
    } else if (type.contains('heater') || type.contains('water') || type.contains('pipe') || type.contains('leak')) {
      return [
        'Isolated water supply and inspected leak source',
        'Replaced rubber washers & pressure valve seals',
        'Flushed sediment buildup from heating tank',
        'Performed 15-minute high pressure test (passed)',
      ];
    } else if (type.contains('fan') || type.contains('light') || type.contains('electrical')) {
      return [
        'Main switchboard isolation & safety inspection',
        'Secured ceiling mounting bracket & safety wire',
        'Connected high-load wiring with insulated terminals',
        'Rotational speed & balancing weight calibration',
      ];
    } else {
      return [
        'Initial site inspection & safety assessment',
        'Repaired & serviced core components',
        'Replaced worn-out hardware & fittings',
        'Final system test & client verification',
      ];
    }
  }

  Future<void> _handleAccept() async {
    setState(() => _isActionLoading = true);
    await OrderService().acceptOrder(_currentOrder);
    if (!mounted) return;
    setState(() {
      _isActionLoading = false;
      _currentOrder.status = OrderStatus.accepted;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Job accepted! You can now travel to location and check-in.'),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  Future<void> _handleCheckIn() async {
    setState(() => _isActionLoading = true);
    await Future.delayed(const Duration(milliseconds: 600));
    await OrderService().updateOrderStatus(_currentOrder, OrderStatus.inProgress);
    if (!mounted) return;
    setState(() {
      _isActionLoading = false;
      _currentOrder.status = OrderStatus.inProgress;
      _workStartTime = DateTime.now();
      _startTimer(initialSeconds: 0);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('📍 Location check-in successful! Live work timer has started.'),
        backgroundColor: AppColors.primaryGreen,
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _handleCompleteJob() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WarrantyGeneratorPage(
          order: _currentOrder,
          initialTasks: _completedWorkItems,
          completionNotes: _notesController.text.trim().isNotEmpty
              ? _notesController.text.trim()
              : 'Service completed successfully. All items tested & verified.',
          isCompletingJob: true,
        ),
      ),
    );

    if (result == true && mounted) {
      _workTimer?.cancel();
      setState(() {
        _currentOrder.status = OrderStatus.completed;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🎉 Job marked Complete & Digital E-Warranty Certificate issued!'),
          backgroundColor: AppColors.primaryGreen,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  void _launchNavigationStub() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.navigation_rounded, color: AppColors.primaryGreen),
                SizedBox(width: 8),
                Text(
                  'Launch Turn-by-Turn Navigation',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Destination: ${_currentOrder.clientAddress}',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.map_rounded, color: Colors.blue),
              title: const Text('Open in Google Maps / Navigation'),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Routing navigation to ${_currentOrder.clientAddress}...'),
                    backgroundColor: AppColors.deepEvergreen,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _currentOrder.status;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: Text('Job #${_currentOrder.id}'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Submit Quote',
            icon: const Icon(Icons.request_quote_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SubmitQuotationPage(order: _currentOrder),
                ),
              ).then((_) => setState(() {}));
            },
          ),
          IconButton(
            tooltip: 'Warranty Certificate',
            icon: const Icon(Icons.verified_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WarrantyGeneratorPage(
                    order: _currentOrder,
                    initialTasks: _completedWorkItems,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status and Lifecycle Progression Stepper Bar
            _buildLifecycleTracker(status),
            const SizedBox(height: 16),

            // LIVE WORK TRACKER & TIMER (When in progress or completed)
            if (status == OrderStatus.inProgress) ...[
              _buildLiveTimerCard(),
              const SizedBox(height: 16),
            ] else if (status == OrderStatus.completed) ...[
              _buildCompletedDurationSummaryCard(),
              const SizedBox(height: 16),
            ],

            // Customer Profile & Navigation Card
            _buildClientInfoCard(),
            const SizedBox(height: 16),

            // Service Problem & Requirements
            _buildServiceDescriptionCard(),
            const SizedBox(height: 16),

            // Photo Evidence Picker (Before, During Work & After Photos)
            _buildPhotoEvidenceSection(),
            const SizedBox(height: 16),

            // Itemized Work List (Karapu weda tika list by list)
            _buildWorkItemsListCard(status == OrderStatus.completed),
            const SizedBox(height: 16),

            // Completion Notes Input (Job Completion Note)
            _buildCompletionNotesCard(status == OrderStatus.completed),

            const SizedBox(height: 24),

            // Action Buttons matching current lifecycle state
            _buildStateActionButtons(status),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildLifecycleTracker(OrderStatus status) {
    int currentStep = 0;
    if (status == OrderStatus.accepted) currentStep = 1;
    if (status == OrderStatus.inProgress) currentStep = 2;
    if (status == OrderStatus.completed) currentStep = 3;

    final steps = ['Pending', 'Accepted', 'In-Progress', 'Completed'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
              const Text(
                'Job Execution State',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkForest),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.lightMint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  status.label,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.deepEvergreen),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(steps.length, (index) {
              final isReached = index <= currentStep;
              final isCurrent = index == currentStep;

              return Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isReached ? AppColors.primaryGreen : Colors.grey.shade200,
                              border: isCurrent
                                  ? Border.all(color: AppColors.lightMint, width: 2)
                                  : null,
                            ),
                            child: Center(
                              child: isReached
                                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                                  : Text('${index + 1}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            steps[index],
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                              color: isReached ? AppColors.darkForest : Colors.grey,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (index < steps.length - 1)
                      Container(
                        height: 2,
                        width: 16,
                        color: index < currentStep ? AppColors.primaryGreen : Colors.grey.shade300,
                      ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveTimerCard() {
    final timeStr = _formatElapsedTime(_elapsedSeconds);
    final startTimeStr = _workStartTime != null
        ? '${_workStartTime!.hour.toString().padLeft(2, '0')}:${_workStartTime!.minute.toString().padLeft(2, '0')} ${_workStartTime!.hour >= 12 ? 'PM' : 'AM'}'
        : 'Just now';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.deepEvergreen,
            AppColors.primaryGreen,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGreen.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4ADE80),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4ADE80).withValues(alpha: 0.8),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'LIVE WORK IN PROGRESS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time_filled, color: Colors.white70, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      'Started $startTimeStr',
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Large Digital Timer Display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timer_outlined, color: Color(0xFF4ADE80), size: 30),
                const SizedBox(width: 12),
                Text(
                  timeStr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Work timer is counting. Upload photos & log completed work items below.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedDurationSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.primaryGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Job Execution Completed',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.deepEvergreen,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Total Work Duration: ${_formatElapsedTime(_elapsedSeconds > 0 ? _elapsedSeconds : 1420)} • ${_completedWorkItems.length} Tasks Logged',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClientInfoCard() {
    return Container(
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
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.lightMint,
                child: Text(
                  _currentOrder.clientName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.deepEvergreen,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentOrder.clientName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkForest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _currentOrder.clientPhone,
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: IconButton(
                  icon: const Icon(Icons.phone_rounded, color: AppColors.primaryGreen, size: 20),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Calling ${_currentOrder.clientName}...')),
                    );
                  },
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_rounded, color: AppColors.primaryGreen, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentOrder.clientAddress,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.lightMint.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_filled_rounded, size: 14, color: AppColors.primaryGreen),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Scheduled: ${_currentOrder.time} • ${_currentOrder.timePeriod} Slot (${_currentOrder.timePeriodRange})',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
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
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryGreen,
                side: const BorderSide(color: AppColors.primaryGreen),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.navigation_outlined, size: 18),
              label: const Text('Open Map Navigation'),
              onPressed: _launchNavigationStub,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceDescriptionCard() {
    return Container(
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
                _currentOrder.serviceType,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              Text(
                _currentOrder.amount,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Text(
              _currentOrder.description,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade800, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoEvidenceSection() {
    return Container(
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
                  Icon(Icons.photo_library_outlined, size: 18, color: AppColors.primaryGreen),
                  SizedBox(width: 8),
                  Text(
                    'Service Photo Evidence',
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
                  '${_evidencePhotos.length} Attached',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.deepEvergreen),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_evidencePhotos.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_evidencePhotos.length, (index) {
                  final photo = _evidencePhotos[index];
                  final isBefore = photo.category.contains('Before');
                  final isDuring = photo.category.contains('During');

                  final tagColor = isBefore
                      ? Colors.orange.shade700
                      : isDuring
                          ? Colors.blue.shade700
                          : AppColors.primaryGreen;
                  final tagBg = isBefore
                      ? Colors.orange.shade50
                      : isDuring
                          ? Colors.blue.shade50
                          : AppColors.lightMint;

                  return Container(
                    margin: const EdgeInsets.only(right: 12),
                    width: 130,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            Container(
                              height: 70,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: AppColors.lightMint.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Icon(
                                  isBefore
                                      ? Icons.image_outlined
                                      : isDuring
                                          ? Icons.construction_rounded
                                          : Icons.check_circle_outline,
                                  color: tagColor,
                                  size: 30,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => _removeEvidencePhoto(index),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, color: Colors.white, size: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: tagBg,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            photo.category,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: tagColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          photo.title,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                }),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: const [
                  Icon(Icons.camera_alt_outlined, color: Colors.grey, size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No evidence photos attached yet. You can upload photos before, during, or after work.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          // 3 Photo Upload Options
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange.shade800,
                    side: BorderSide(color: Colors.orange.shade300),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.add_a_photo_outlined, size: 14),
                  label: const Text('Before Work', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  onPressed: () => _addEvidencePhoto('Before Work'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blue.shade800,
                    side: BorderSide(color: Colors.blue.shade300),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.camera_enhance_outlined, size: 14),
                  label: const Text('During Work', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  onPressed: () => _addEvidencePhoto('During Work'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    side: const BorderSide(color: AppColors.primaryGreen),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 14),
                  label: const Text('After Work', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  onPressed: () => _addEvidencePhoto('After Work'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWorkItemsListCard(bool isReadOnly) {
    final suggestions = _getSuggestedTasks();

    return Container(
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
                  Icon(Icons.fact_check_outlined, size: 18, color: AppColors.primaryGreen),
                  SizedBox(width: 8),
                  Text(
                    'Work Done / Tasks Completed',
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
                  '${_completedWorkItems.length} Logged',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.deepEvergreen),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Enter item by item the repairs and tasks completed for this customer:',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),

          // Quick entry textfield
          if (!isReadOnly) ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newWorkItemController,
                    decoration: InputDecoration(
                      hintText: 'e.g., Cleaned filters, Replaced capacitor...',
                      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                    onSubmitted: (val) => _addWorkItem(val),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                  onPressed: () => _addWorkItem(_newWorkItemController.text),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Quick Suggestions Chips
            Text(
              'Quick Suggestions (Tap to add):',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: suggestions.map((sug) {
                final isAdded = _completedWorkItems.contains(sug);
                return ActionChip(
                  avatar: Icon(
                    isAdded ? Icons.check_circle : Icons.add_circle_outline,
                    size: 14,
                    color: isAdded ? AppColors.primaryGreen : Colors.grey.shade700,
                  ),
                  backgroundColor: isAdded ? AppColors.lightMint : const Color(0xFFF3F4F6),
                  label: Text(
                    sug,
                    style: TextStyle(
                      fontSize: 11,
                      color: isAdded ? AppColors.deepEvergreen : Colors.black87,
                      fontWeight: isAdded ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  onPressed: () {
                    if (!isAdded) {
                      _addWorkItem(sug);
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
          ],

          // List of Entered Work Items
          if (_completedWorkItems.isNotEmpty)
            Column(
              children: List.generate(_completedWorkItems.length, (index) {
                final item = _completedWorkItems[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFDCFCE7)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryGreen,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkForest,
                          ),
                        ),
                      ),
                      if (!isReadOnly)
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                          onPressed: () => _removeWorkItem(index),
                        ),
                    ],
                  ),
                );
              }),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline, color: Colors.grey, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No tasks added yet. Enter items completed for the customer to review.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCompletionNotesCard(bool isReadOnly) {
    return Container(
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
            children: const [
              Icon(Icons.note_alt_outlined, size: 18, color: AppColors.primaryGreen),
              SizedBox(width: 8),
              Text(
                'Job Completion Note',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkForest),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            enabled: !isReadOnly,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Add overall summary notes, recommendations, or customer observations...',
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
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
          ),
        ],
      ),
    );
  }

  Widget _buildStateActionButtons(OrderStatus status) {
    if (status == OrderStatus.pending) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                await OrderService().declineOrder(_currentOrder);
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Decline Request'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _isActionLoading ? null : _handleAccept,
              child: const Text('Accept Job Booking'),
            ),
          ),
        ],
      );
    }

    if (status == OrderStatus.accepted) {
      return SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: const Icon(Icons.where_to_vote_rounded),
          label: const Text(
            '📍 I Have Arrived & Check-in at Location',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          onPressed: _isActionLoading ? null : _handleCheckIn,
        ),
      );
    }

    if (status == OrderStatus.inProgress) {
      return SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF16A34A),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: const Icon(Icons.done_all_rounded),
          label: const Text(
            'Mark Job Complete & Finish',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          onPressed: _isActionLoading ? null : _handleCompleteJob,
        ),
      );
    }

    // Completed state: Offer warranty certificate and invoice view
    final savedWarranty = OrderService().getWarranty(_currentOrder.id);
    final savedInvoice = OrderService().getInvoice(_currentOrder.id);

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.verified_rounded),
            label: const Text(
              'View / Issue Digital Warranty Certificate',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WarrantyGeneratorPage(
                    order: _currentOrder,
                    initialTasks: _completedWorkItems,
                  ),
                ),
              ).then((_) => setState(() {}));
            },
          ),
        ),
        if (savedWarranty != null) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.deepEvergreen,
                side: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.receipt_long_rounded),
              label: Text(
                savedInvoice != null
                    ? 'View Final Invoice (\$${savedInvoice.grandTotal.toStringAsFixed(2)})'
                    : 'Issue Final Job Invoice & Pricing',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FinalInvoicePage(
                      order: _currentOrder,
                      warranty: savedWarranty,
                      partsList: savedWarranty.partsReplaced,
                      completedTasks: _completedWorkItems,
                      completionNotes: _notesController.text,
                    ),
                  ),
                ).then((_) => setState(() {}));
              },
            ),
          ),
        ],
      ],
    );
  }
}
