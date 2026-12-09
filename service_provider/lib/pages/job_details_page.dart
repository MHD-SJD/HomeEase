import 'dart:async';
import 'dart:convert';

import 'package:image_picker/image_picker.dart';

import '../services/local_photo_service.dart';
import '../components/job_actions.dart';

import 'package:flutter/material.dart';

import '../models/customer_order.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';
import 'submit_quotation_page.dart';
import 'warranty_generator_page.dart';
import 'final_invoice_page.dart';

class EvidencePhoto {
  final String title;
  final String caption;
  final String category; // 'Before Work', 'During Work', 'After Work'
  final String source; // 'Camera', 'Gallery'
  final DateTime takenAt;
  final String? imageData;

  EvidencePhoto({
    required this.title,
    this.caption = '',
    required this.category,
    this.source = 'Camera',
    required this.takenAt,
    this.imageData,
  });

  Map<String, dynamic> toMap() => {
    'title': title,
    'caption': caption,
    'category': category,
    'source': source,
    'takenAt': takenAt.toIso8601String(),
    'imageData': imageData,
  };

  factory EvidencePhoto.fromMap(Map<String, dynamic> map) => EvidencePhoto(
    title: (map['title'] ?? 'IMG.jpg').toString(),
    caption: (map['caption'] ?? '').toString(),
    category: (map['category'] ?? 'Before Work').toString(),
    source: (map['source'] ?? 'Camera').toString(),
    imageData: map['imageData']?.toString(),
    takenAt:
        DateTime.tryParse((map['takenAt'] ?? '').toString()) ?? DateTime.now(),
  );
}

class JobDetailsPage extends StatefulWidget {
  final CustomerOrder order;

  const JobDetailsPage({super.key, required this.order});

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
  bool _showClientInfo = false;
  bool _showServiceDetails = false;
  bool _showWorkChecklist = false;
  bool _showCompletionNotes = false;

  int get _beforePhotosCount => _evidencePhotos
      .where((p) => p.category == 'Before Work' && p.imageData != null)
      .length;
  int get _duringPhotosCount =>
      _evidencePhotos.where((p) => p.category == 'During Work').length;
  int get _afterPhotosCount =>
      _evidencePhotos.where((p) => p.category == 'After Work').length;

  @override
  void initState() {
    super.initState();
    _currentOrder = widget.order;
    _elapsedSeconds = OrderService().elapsedWorkSeconds(_currentOrder);

    _notesController.text = _currentOrder.completionNotes ?? '';
    _notesController.addListener(
      () => OrderService().saveWorkNotes(_currentOrder, _notesController.text),
    );
    unawaited(_recoverPhoto());

    // Restore persisted photos for this order if any
    final savedPhotos = OrderService().getOrderEvidencePhotos(_currentOrder.id);
    if (savedPhotos.isNotEmpty) {
      _evidencePhotos.addAll(savedPhotos.map(EvidencePhoto.fromMap));
    }

    // Restore persisted tasks for this order if any
    final savedTasks = OrderService().getOrderTaskLogs(_currentOrder.id);
    if (savedTasks != null && savedTasks.isNotEmpty) {
      _completedWorkItems.addAll(
        savedTasks
            .map((e) => (e['task'] ?? '').toString())
            .where((s) => s.isNotEmpty),
      );
    }

    // If order is already in progress, start the timer
    if (_currentOrder.status == OrderStatus.inProgress) {
      final initialSecs = _currentOrder.workDurationSeconds > 0
          ? _currentOrder.workDurationSeconds
          : 0;
      _startTimer(initialSeconds: initialSecs);
    }
  }

  @override
  void dispose() {
    _workTimer?.cancel();
    _notesController.dispose();
    _newWorkItemController.dispose();
    super.dispose();
  }

  void _syncPhotosToService() {
    OrderService().saveOrderEvidencePhotos(
      _currentOrder.id,
      _evidencePhotos.map((p) => p.toMap()).toList(),
    );
  }

  void _syncTasksToService() {
    OrderService().saveOrderTaskLogs(
      _currentOrder.id,
      _completedWorkItems.map((t) => {'task': t}).toList(),
    );
  }

  void _startTimer({int initialSeconds = 0}) {
    _workTimer?.cancel();
    _currentOrder.workStartedAt ??= DateTime.now().subtract(
      Duration(seconds: initialSeconds),
    );
    _workStartTime = _currentOrder.workStartedAt;
    _elapsedSeconds = OrderService().elapsedWorkSeconds(_currentOrder);
    _workTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(
          () => _elapsedSeconds = OrderService().elapsedWorkSeconds(
            _currentOrder,
          ),
        );
      }
    });
  }

  String _formatElapsedTime(int totalSeconds) {
    final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  bool _isPickingPhoto = false;
  Future<void> _openPhotoCaptureDialog(
    String category, {
    bool isMandatoryForStart = false,
  }) async {
    if (_isPickingPhoto || _currentOrder.cancellationReason != null) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    setState(() => _isPickingPhoto = true);
    try {
      final data = await LocalPhotoService.pick(
        source: source,
        owner: _currentOrder.id,
        category: category,
      );
      if (!mounted || data == null) return;
      setState(
        () => _evidencePhotos.add(
          EvidencePhoto(
            title: 'Photo ${_evidencePhotos.length + 1}',
            category: category,
            source: source == ImageSource.camera ? 'Camera' : 'Gallery',
            takenAt: DateTime.now(),
            imageData: data,
          ),
        ),
      );
      _syncPhotosToService();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is FormatException ? error.message : 'Could not open the camera or photo. Check permissions, or choose from gallery.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  Future<void> _recoverPhoto() async {
    try {
      final recovered = await LocalPhotoService.recover(_currentOrder.id);
      if (!mounted || recovered == null) return;
      setState(
        () => _evidencePhotos.add(
          EvidencePhoto(
            title: 'Recovered photo',
            category: recovered['category'] as String,
            takenAt: DateTime.now(),
            imageData: recovered['imageData'] as String,
          ),
        ),
      );
      _syncPhotosToService();
    } catch (_) {
      /* The original selection can be retried without changing work state. */
    }
  }

  void _previewPhoto(EvidencePhoto photo) {
    if (photo.imageData == null) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InteractiveViewer(
                child: Image.memory(
                  base64Decode(photo.imageData!),
                  fit: BoxFit.contain,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  void _removeEvidencePhoto(int index) {
    if ((_evidencePhotos[index].category == 'Before Work' &&
            _currentOrder.status != OrderStatus.accepted) ||
        _currentOrder.paymentStatus == 'Invoice Sent' ||
        _currentOrder.paymentStatus == 'Paid') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This evidence is part of the work record and cannot be removed.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _evidencePhotos.removeAt(index);
    });
    _syncPhotosToService();
  }

  void _addWorkItem(String task) {
    final trimmed = task.trim();
    if (trimmed.isEmpty) return;

    setState(() {
      if (!_completedWorkItems.contains(trimmed)) {
        _completedWorkItems.add(trimmed);
      }
      _newWorkItemController.clear();
    });
    _syncTasksToService();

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
    _syncTasksToService();
  }

  List<String> _getSuggestedTasks() {
    final type = _currentOrder.serviceType.toLowerCase();
    if (type.contains('ac') || type.contains('air')) {
      return [
        'Cleaned indoor filter & cooling coils',
        'Flushed condenser drainage pipe',
        'Refilled refrigerant gas & pressure checked',
        'Tested motor capacitor & fan speed',
        'Calibrated remote & thermostat sensor',
      ];
    } else if (type.contains('heater') ||
        type.contains('water') ||
        type.contains('pipe') ||
        type.contains('leak') ||
        type.contains('plumb')) {
      return [
        'Isolated main water supply & inspected leak source',
        'Replaced damaged pipe fitting & PTFE pressure seals',
        'Installed new angle valve / flexible braided connector',
        'Performed 15-minute high-pressure leak test (Passed)',
      ];
    } else if (type.contains('fan') ||
        type.contains('light') ||
        type.contains('electric')) {
      return [
        'Main distribution board isolation & voltage test',
        'Replaced faulty circuit breaker / terminal wiring',
        'Secured mounting bracket & earth continuity check',
        'Load test completed under full appliance operation',
      ];
    } else {
      return [
        'Initial site inspection & safety assessment',
        'Repaired & serviced core components as requested',
        'Replaced worn-out hardware & fittings',
        'Final system test & customer verification',
      ];
    }
  }

  /// Step 0 -> 1: Accept Pending Job
  Future<void> _handleAccept() async {
    setState(() => _isActionLoading = true);
    final accepted = await OrderService().acceptOrder(_currentOrder);
    if (!mounted) return;
    if (!accepted) {
      setState(() => _isActionLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            OrderService().errorMessage ?? 'Could not accept the job.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _isActionLoading = false;
      _currentOrder.status = OrderStatus.accepted;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Job accepted! Click "I\'m On My Way Now (දැන් එනවා)" when heading to the workplace.',
        ),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  /// Step 1 -> 2: Click "On My Way Now (දැන් වැඩබිමට එනවා)" -> Customer sees provider is on the way
  Future<void> _handleMarkEnRoute() async {
    if (_isActionLoading) return;
    setState(() => _isActionLoading = true);
    final saved = await OrderService().markEnRoute(_currentOrder);
    if (!mounted) return;
    setState(() => _isActionLoading = false);
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            OrderService().errorMessage ??
                'Could not save status. Please retry.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _currentOrder.isEnRoute = true;
      _currentOrder.enRouteAt ??= DateTime.now();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.directions_car_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'On the way status saved for ${_currentOrder.clientName}.',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1D4ED8),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Step 2 -> 3: Click "I Have Arrived at Workplace" -> Shows work details & requires Before Work photos
  Future<void> _handleMarkArrived() async {
    if (_isActionLoading) return;
    setState(() => _isActionLoading = true);
    final saved = await OrderService().markArrivedAtWorkplace(_currentOrder);
    if (!mounted) return;
    setState(() => _isActionLoading = false);
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            OrderService().errorMessage ??
                'Could not save status. Please retry.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _currentOrder.isEnRoute = true;
      _currentOrder.hasArrived = true;
      _currentOrder.arrivedAt ??= DateTime.now();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '📍 Arrived at Workplace! Review the job details and upload at least 1 "Before Work" photo to start work.',
        ),
        backgroundColor: AppColors.primaryGreen,
        duration: Duration(seconds: 3),
      ),
    );
  }

  /// Step 3 -> 4: Click "Start Job / Work" (Requires at least 1 'Before Work' photo!)
  Future<void> _handleStartWork() async {
    if (_beforePhotosCount == 0) {
      await _openPhotoCaptureDialog('Before Work', isMandatoryForStart: true);
      if (_beforePhotosCount == 0 || !mounted) {
        return;
      }
    }

    setState(() => _isActionLoading = true);
    final started = await OrderService().startJobWork(_currentOrder);
    if (!mounted) return;
    if (!started) {
      setState(() => _isActionLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(OrderService().errorMessage ?? 'Could not start work.'),
        ),
      );
      return;
    }
    setState(() {
      _isActionLoading = false;
      _currentOrder.status = OrderStatus.inProgress;
      _workStartTime = DateTime.now();
      _startTimer(initialSeconds: 0);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '▶️ Job / Work Started! Live work timer is now running. You can upload During & After photos anytime.',
        ),
        backgroundColor: AppColors.primaryGreen,
        duration: Duration(seconds: 3),
      ),
    );
  }

  /// Step 4 -> 5: Click "Complete Work" -> Popup Summary Dialog -> Click "Close" -> Opens Invoice & Warranty Generator Page
  Future<void> _handleCompleteWorkPopup() async {
    _workTimer?.cancel();

    final proceedToInvoice = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 24,
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.task_alt_rounded,
                        color: AppColors.primaryGreen,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Work Completed! (වැඩ අවසන්)',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppColors.darkForest,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Close this summary to generate Final Invoice & E-Warranty',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.mutedText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFF4D6B0)),
                  ),
                  child: Column(
                    children: [
                      _buildSummaryRow(
                        Icons.timer_outlined,
                        'Total Work Time',
                        _formatElapsedTime(_elapsedSeconds),
                      ),
                      const Divider(height: 14),
                      _buildSummaryRow(
                        Icons.photo_camera_back_outlined,
                        'Photos Uploaded',
                        '$_beforePhotosCount Before • $_duringPhotosCount During • $_afterPhotosCount After',
                      ),
                      const Divider(height: 14),
                      _buildSummaryRow(
                        Icons.fact_check_outlined,
                        'Work Tasks Logged',
                        '${_completedWorkItems.length} Tasks Completed',
                      ),
                      const Divider(height: 14),
                      _buildSummaryRow(
                        Icons.payments_outlined,
                        'Promised Amount',
                        _currentOrder.amount,
                        isBoldValue: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: const Text(
                    'Next: Review the agreed amount and issue the Final Invoice & Digital Warranty.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF92400E),
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 3,
                  ),
                  icon: const Icon(Icons.receipt_long_rounded, size: 20),
                  label: const Text(
                    'Close & Open Invoice + Warranty Page',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  onPressed: () => Navigator.pop(dialogCtx, true),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () {
                    // Resume timer if provider wants to keep working
                    _startTimer(initialSeconds: _elapsedSeconds);
                    Navigator.pop(dialogCtx, false);
                  },
                  child: const Text(
                    'Back to Work (Not Finished Yet)',
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (proceedToInvoice != true && mounted) {
      _startTimer(initialSeconds: _elapsedSeconds);
      return;
    }
    if (proceedToInvoice == true && mounted) {
      final completed = await OrderService().completeJob(
        _currentOrder,
        completionNotes: _notesController.text,
      );
      if (!mounted || !completed) {
        if (mounted) _startTimer(initialSeconds: _elapsedSeconds);
        return;
      }
      setState(
        () =>
            _elapsedSeconds = OrderService().elapsedWorkSeconds(_currentOrder),
      );
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FinalInvoicePage(
            order: _currentOrder,
            completedTasks: _completedWorkItems,
            completionNotes: _notesController.text.trim().isNotEmpty
                ? _notesController.text.trim()
                : 'Service completed successfully. All items tested & verified.',
            elapsedWorkSeconds: _elapsedSeconds,
          ),
        ),
      );
      if (mounted) {
        setState(() {});
      }
    }
  }

  Widget _buildSummaryRow(
    IconData icon,
    String label,
    String value, {
    bool isBoldValue = false,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryGreen),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.mutedText,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: isBoldValue ? 14 : 12,
              fontWeight: isBoldValue ? FontWeight.w900 : FontWeight.bold,
              color: isBoldValue
                  ? AppColors.primaryGreen
                  : AppColors.darkForest,
            ),
          ),
        ),
      ],
    );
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
            const Row(
              children: [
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
                    content: Text(
                      'Routing navigation to ${_currentOrder.clientAddress}...',
                    ),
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
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: Text('Job #${_currentOrder.id}'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if ([OrderStatus.accepted, OrderStatus.inProgress].contains(status))
            PopupMenuButton<String>(
              tooltip: 'Manage visit',
              onSelected: (action) async {
                final changed = action == 'cancel'
                    ? await JobActions.cancel(context, _currentOrder)
                    : await JobActions.reschedule(context, _currentOrder);
                if (mounted && changed) {
                  _workTimer?.cancel();
                  setState(() {});
                }
              },
              itemBuilder: (_) => [
                if (status == OrderStatus.accepted && !_currentOrder.isEnRoute)
                  const PopupMenuItem(
                    value: 'reschedule',
                    child: Text('Reschedule visit'),
                  ),
                const PopupMenuItem(value: 'cancel', child: Text('Cancel job')),
              ],
            ),
          if (status == OrderStatus.pending)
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
            tooltip: 'Invoice & Warranty',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FinalInvoicePage(
                    order: _currentOrder,
                    completedTasks: _completedWorkItems,
                    completionNotes: _notesController.text,
                    elapsedWorkSeconds: _elapsedSeconds,
                  ),
                ),
              ).then((_) => setState(() {}));
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Detailed 5-Step Execution Stepper
            _buildLifecycleTracker(),
            const SizedBox(height: 16),

            // Live Stage Banner (On the way / Arrived pre-work inspection / Live Work Timer / Completed)
            if (status == OrderStatus.accepted) ...[
              _buildAcceptedExecutionStageCard(),
              const SizedBox(height: 16),
            ] else if (status == OrderStatus.inProgress) ...[
              _buildLiveTimerCard(),
              const SizedBox(height: 16),
            ] else if (status == OrderStatus.completed) ...[
              _buildCompletedDurationSummaryCard(),
              const SizedBox(height: 16),
            ],

            // Customer Profile & Navigation Card (Collapsible - View More)
            _buildExpandableSection(
              title: 'Customer Details',
              subtitle:
                  '${_currentOrder.clientName} • ${_currentOrder.clientPhone}',
              icon: Icons.person_outline_rounded,
              expanded: _showClientInfo,
              onToggle: () =>
                  setState(() => _showClientInfo = !_showClientInfo),
              child: _buildClientInfoCard(),
            ),
            const SizedBox(height: 12),

            // Service Problem, Promised Amount & Required Work Details (Collapsible - View More)
            _buildExpandableSection(
              title: 'Service Details & Fee',
              subtitle:
                  '${_currentOrder.serviceType}${_currentOrder.amount.trim().isNotEmpty ? ' • ${_currentOrder.amount}' : ''}',
              icon: Icons.assignment_outlined,
              expanded: _showServiceDetails,
              onToggle: () =>
                  setState(() => _showServiceDetails = !_showServiceDetails),
              child: _buildServiceDescriptionCard(),
            ),
            const SizedBox(height: 16),

            // Photo Evidence Picker (Always visible for active workflow)
            _buildPhotoEvidenceSection(),
            const SizedBox(height: 12),

            // Itemized Work List (Collapsible - View More)
            _buildExpandableSection(
              title: 'Work Checklist',
              subtitle: _completedWorkItems.isEmpty
                  ? 'Optional task log'
                  : '${_completedWorkItems.length} item(s) logged',
              icon: Icons.checklist_rounded,
              expanded: _showWorkChecklist,
              onToggle: () =>
                  setState(() => _showWorkChecklist = !_showWorkChecklist),
              child: _buildWorkItemsListCard(
                status == OrderStatus.completed ||
                    status == OrderStatus.declined,
              ),
            ),
            const SizedBox(height: 12),

            // Completion Notes Input (Collapsible - View More)
            _buildExpandableSection(
              title: 'Completion Notes',
              subtitle: _notesController.text.trim().isEmpty
                  ? 'Add optional technician notes'
                  : _notesController.text.trim(),
              icon: Icons.notes_rounded,
              expanded: _showCompletionNotes,
              onToggle: () => setState(
                () => _showCompletionNotes = !_showCompletionNotes,
              ),
              child: _buildCompletionNotesCard(
                status == OrderStatus.completed ||
                    status == OrderStatus.declined,
              ),
            ),

            const SizedBox(height: 24),

            // Bottom Action Buttons matching current sub-stage
            _buildStateActionButtons(status),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandableSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool expanded,
    required VoidCallback onToggle,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: expanded
                    ? AppColors.primaryGreen.withValues(alpha: 0.35)
                    : const Color(0xFFE2E8F0),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.lightMint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.primaryGreen),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkForest,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightMint,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        expanded ? 'Show Less' : 'View More',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 15,
                        color: AppColors.primaryGreen,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (expanded) ...[
          const SizedBox(height: 8),
          child,
        ],
      ],
    );
  }

  Widget _buildLifecycleTracker() {
    // 5 clear steps:
    // 0: Accepted
    // 1: On the Way (දැන් එනවා)
    // 2: Arrived & Pre-Work Photos
    // 3: Work In Progress
    // 4: Invoice, Warranty & Paid
    int currentStep = 0;
    if (_currentOrder.status == OrderStatus.accepted) {
      if (_currentOrder.hasArrived) {
        currentStep = 2;
      } else if (_currentOrder.isEnRoute) {
        currentStep = 1;
      } else {
        currentStep = 0;
      }
    } else if (_currentOrder.status == OrderStatus.inProgress) {
      currentStep = 3;
    } else if (_currentOrder.status == OrderStatus.completed) {
      currentStep = 4;
    }

    final steps = [
      'Accepted',
      'On the Way',
      'Arrived & Photos',
      'Working',
      'Completed',
    ];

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
              const Expanded(
                child: Text(
                  'Service Execution Workflow',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
              ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightMint,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _currentOrder.executionStageLabel,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepEvergreen,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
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
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isReached
                                  ? AppColors.primaryGreen
                                  : Colors.grey.shade200,
                              border: isCurrent
                                  ? Border.all(
                                      color: AppColors.lightMint,
                                      width: 2.5,
                                    )
                                  : null,
                            ),
                            child: Center(
                              child: isReached
                                  ? const Icon(
                                      Icons.check,
                                      size: 13,
                                      color: Colors.white,
                                    )
                                  : Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            steps[index],
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: isCurrent
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: isReached
                                  ? AppColors.darkForest
                                  : Colors.grey,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (index < steps.length - 1)
                      Container(
                        height: 2,
                        width: 10,
                        color: index < currentStep
                            ? AppColors.primaryGreen
                            : Colors.grey.shade300,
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

  /// Dynamic Stage Card when status == OrderStatus.accepted:
  /// - Substage A: Not En Route yet -> Prompt to click "I'm On My Way Now (දැන් එනවා)"
  /// - Substage B: En Route (`isEnRoute == true && !hasArrived`) -> Shows Customer Live Status ("Provider is on the way") + "I Have Arrived at Workplace" button
  /// - Substage C: Arrived (`hasArrived == true`) -> Shows Pre-Work Inspection & Mandatory "Before Work" Photo requirement + "Start Job / Work" button
  Widget _buildAcceptedExecutionStageCard() {
    if (!_currentOrder.isEnRoute) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2563EB).withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.directions_car_filled_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'STEP 1: HEAD TO CUSTOMER WORKPLACE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Click below to notify the customer that you are coming now (දැන් එනවා)',
                        style: TextStyle(color: Colors.white70, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1E3A8A),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.directions_car_rounded, size: 20),
                label: const Text(
                  "I'm On My Way Now (දැන් වැඩබිමට එනවා)",
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                ),
                onPressed: _isActionLoading ? null : _handleMarkEnRoute,
              ),
            ),
          ],
        ),
      );
    }

    if (!_currentOrder.hasArrived) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0D9488).withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.radar_rounded,
                    color: Color(0xFF5BC0DE),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CUSTOMER NOTIFIED: YOU ARE ON THE WAY 🚗',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Customer App shows: "Service Provider is on the way to your workplace (දැන් එන ගමන්)"',
                        style: TextStyle(color: Colors.white, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0F766E),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.where_to_vote_rounded, size: 20),
                label: const Text(
                  '📍 I Have Arrived at Workplace (වැඩබිමට පැමිණියා)',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                ),
                onPressed: _isActionLoading ? null : _handleMarkArrived,
              ),
            ),
          ],
        ),
      );
    }

    // Arrived at workplace -> Pre-work inspection & Mandatory Before Work photo gate
    final hasBeforePhoto = _beforePhotosCount > 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasBeforePhoto
              ? AppColors.primaryGreen
              : Colors.orange.shade400,
          width: 1.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasBeforePhoto
                    ? Icons.check_circle_rounded
                    : Icons.camera_enhance_rounded,
                color: hasBeforePhoto
                    ? AppColors.primaryGreen
                    : Colors.orange.shade800,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasBeforePhoto ? 'Ready to Start Job / Work!' : 'Arrived at Workplace • Upload "Before Work" Photo First',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: AppColors.darkForest,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasBeforePhoto
                          ? '$_beforePhotosCount "Before Work" photo(s) uploaded. You can now click "Start Job / Work" below.'
                          : 'Inspect the job details below and capture at least 1 "Before Work" photo to unlock "Start Job / Work".',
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange.shade900,
                    side: BorderSide(color: Colors.orange.shade400, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add_a_photo_rounded, size: 17),
                  label: Text(
                    hasBeforePhoto
                        ? 'Add Another Before Photo ($_beforePhotosCount)'
                        : '1. Upload "Before Work" Photo',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  onPressed: () => _openPhotoCaptureDialog('Before Work'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hasBeforePhoto
                        ? AppColors.primaryGreen
                        : Colors.grey.shade400,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text(
                    '2. Start Job / Work',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                    ),
                  ),
                  onPressed: _isActionLoading ? null : _handleStartWork,
                ),
              ),
            ],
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
          colors: [AppColors.deepEvergreen, AppColors.primaryGreen],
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
                      color: const Color(0xFFFFD35B),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFD35B).withValues(alpha: 0.8),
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
                    const Icon(
                      Icons.access_time_filled,
                      color: Colors.white70,
                      size: 12,
                    ),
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
                const Icon(
                  Icons.timer_outlined,
                  color: Color(0xFFFFD35B),
                  size: 30,
                ),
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
            'Upload "During Work" or "After Work" photos below. Click "Complete Work" when done.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedDurationSummaryCard() {
    final savedInvoice = OrderService().getInvoice(_currentOrder.id);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF4D6B0)),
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
                Text(
                  _currentOrder.paymentStatus == 'Paid'
                      ? 'Job Completed & Paid (${_currentOrder.paymentMethod ?? 'Settled'})'
                      : 'Job Execution Completed',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppColors.deepEvergreen,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Work Duration: ${_formatElapsedTime(_elapsedSeconds > 0 ? _elapsedSeconds : 1420)} • ${_evidencePhotos.length} Photos • ${savedInvoice != null ? 'Final Bill: ${_currentOrder.amount}' : _currentOrder.amount}',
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
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFF4D6B0)),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.phone_rounded,
                    color: AppColors.primaryGreen,
                    size: 20,
                  ),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Calling ${_currentOrder.clientName}...'),
                      ),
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
              const Icon(
                Icons.location_on_rounded,
                color: AppColors.primaryGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _currentOrder.clientAddress,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightMint.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time_filled_rounded,
                            size: 14,
                            color: AppColors.primaryGreen,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Scheduled: ${_currentOrder.time}',
                              style: const TextStyle(
                                fontSize: 11.5,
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.navigation_outlined, size: 18),
              label: const Text('Open Map Navigation to Workplace'),
              onPressed: _launchNavigationStub,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceDescriptionCard() {
    final requiredSteps = _getSuggestedTasks();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              (_currentOrder.hasArrived ||
                  _currentOrder.status == OrderStatus.inProgress)
              ? AppColors.primaryGreen.withValues(alpha: 0.45)
              : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.assignment_turned_in_rounded,
                color: AppColors.primaryGreen,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Work Details & Customer Requirements (වෙන්න ඕනි වැඩ විස්තර)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkForest,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFF4D6B0)),
                ),
                child: Text(
                  _currentOrder.amount,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _currentOrder.serviceType,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.darkForest,
            ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Customer Reported Issue / Instructions:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.mutedText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _currentOrder.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade800,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Expected Scope of Work:',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: AppColors.darkForest,
            ),
          ),
          const SizedBox(height: 6),
          ...requiredSteps.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 14,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      step,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade800,
                      ),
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

  Widget _buildPhotoEvidenceSection() {
    final hasBeforePhoto = _beforePhotosCount > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              !hasBeforePhoto &&
                  _currentOrder.status == OrderStatus.accepted &&
                  _currentOrder.hasArrived
              ? Colors.orange.shade400
              : Colors.grey.shade200,
          width:
              !hasBeforePhoto &&
                  _currentOrder.status == OrderStatus.accepted &&
                  _currentOrder.hasArrived
              ? 1.5
              : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      size: 18,
                      color: AppColors.primaryGreen,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Work Evidence Photos (Before / During / After)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkForest,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.lightMint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_evidencePhotos.length} Uploaded',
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

          // Pre-Work Photo Requirement Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: hasBeforePhoto
                  ? const Color(0xFFF0FDF4)
                  : Colors.orange.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: hasBeforePhoto
                    ? const Color(0xFFF4D6B0)
                    : Colors.orange.shade200,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  hasBeforePhoto
                      ? Icons.verified_rounded
                      : Icons.warning_amber_rounded,
                  size: 16,
                  color: hasBeforePhoto
                      ? AppColors.primaryGreen
                      : Colors.orange.shade800,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasBeforePhoto
                        ? 'Before-Work Photo Uploaded ($_beforePhotosCount) • During ($_duringPhotosCount) • After ($_afterPhotosCount)'
                        : 'Mandatory before starting work: Upload at least 1 "Before Work" photo first.',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: hasBeforePhoto
                          ? AppColors.deepEvergreen
                          : Colors.orange.shade900,
                    ),
                  ),
                ),
              ],
            ),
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
                    width: 148,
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
                            SizedBox(
                              height: 68,
                              width: double.infinity,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: photo.imageData == null
                                    ? const Center(
                                        child: Icon(
                                          Icons.image_not_supported_outlined,
                                        ),
                                      )
                                    : GestureDetector(
                                        onTap: () => _previewPhoto(photo),
                                        child: Image.memory(
                                          base64Decode(photo.imageData!),
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.broken_image_outlined,
                                          ),
                                        ),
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
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tagBg,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${photo.category} (${photo.source})',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: tagColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          photo.caption.isNotEmpty
                              ? photo.caption
                              : photo.title,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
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
              child: const Row(
                children: [
                  Icon(Icons.camera_alt_outlined, color: Colors.grey, size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No photos uploaded yet. Capture a "Before Work" photo before starting, and upload "During Work" or "After Work" photos as you progress.',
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
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.add_a_photo_outlined, size: 14),
                  label: Text(
                    'Before ($_beforePhotosCount)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => _openPhotoCaptureDialog('Before Work'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blue.shade800,
                    side: BorderSide(color: Colors.blue.shade300),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.camera_enhance_outlined, size: 14),
                  label: Text(
                    'During ($_duringPhotosCount)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => _openPhotoCaptureDialog('During Work'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    side: const BorderSide(color: AppColors.primaryGreen),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 14),
                  label: Text(
                    'After ($_afterPhotosCount)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => _openPhotoCaptureDialog('After Work'),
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
              const Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.fact_check_outlined,
                      size: 18,
                      color: AppColors.primaryGreen,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Work Done / Tasks Completed Checklist',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkForest,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.lightMint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_completedWorkItems.length} Logged',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.deepEvergreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Tap tasks below as you complete them or add custom work items:',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),
          if (!isReadOnly) ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newWorkItemController,
                    decoration: InputDecoration(
                      hintText:
                          'e.g., Replaced angle valve, tested pressure...',
                      hintStyle: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                  onPressed: () => _addWorkItem(_newWorkItemController.text),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Required / Suggested Tasks (Tap to mark done):',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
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
                    color: isAdded
                        ? AppColors.primaryGreen
                        : Colors.grey.shade700,
                  ),
                  backgroundColor: isAdded
                      ? AppColors.lightMint
                      : const Color(0xFFF3F4F6),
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
          if (_completedWorkItems.isNotEmpty)
            Column(
              children: List.generate(_completedWorkItems.length, (index) {
                final item = _completedWorkItems[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFF4E0)),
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
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.redAccent,
                            size: 18,
                          ),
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
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.grey, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No tasks logged yet. Tap any suggested task above as you perform the work.',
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
          const Row(
            children: [
              Icon(
                Icons.note_alt_outlined,
                size: 18,
                color: AppColors.primaryGreen,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Service & Technician Notes',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            enabled: !isReadOnly,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Add summary notes, spare part details, or customer observations...',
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
    if (status == OrderStatus.declined) {
      return Text(
        _currentOrder.cancellationReason == null
            ? 'This request was declined.'
            : 'Cancelled: ${_currentOrder.cancellationReason}',
        style: const TextStyle(color: Colors.redAccent),
      );
    }
    if (status == OrderStatus.pending) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isActionLoading ? null : _handleAccept,
              child: const Text('Accept Job Booking'),
            ),
          ),
        ],
      );
    }

    if (status == OrderStatus.accepted) {
      // Substage 1: Not yet marked "On the Way"
      if (!_currentOrder.isEnRoute) {
        return SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.directions_car_rounded),
            label: const Text(
              "🚗 I'm On My Way Now (දැන් වැඩබිමට එනවා)",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            onPressed: _isActionLoading ? null : _handleMarkEnRoute,
          ),
        );
      }

      // Substage 2: En Route -> Waiting to Arrive at Workplace
      if (!_currentOrder.hasArrived) {
        return SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.where_to_vote_rounded),
            label: const Text(
              '📍 I Have Arrived at Workplace (වැඩබිමට පැමිණියා)',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
            onPressed: _isActionLoading ? null : _handleMarkArrived,
          ),
        );
      }

      // Substage 3: Arrived at Workplace -> Must upload Before Photo, then Start Job / Work
      final hasBefore = _beforePhotosCount > 0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasBefore)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.orange.shade900,
                  side: BorderSide(color: Colors.orange.shade400, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_a_photo_rounded),
                label: const Text(
                  '📸 Upload "Before Work" Photo First (Required)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
                onPressed: () => _openPhotoCaptureDialog('Before Work'),
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: hasBefore
                    ? AppColors.primaryGreen
                    : Colors.grey.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.play_circle_fill_rounded, size: 22),
              label: Text(
                hasBefore
                    ? '▶️ Start Job / Work (වැඩ ආරම්භ කරන්න)'
                    : '▶️ Start Job / Work (Upload Before Photo First)',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: _isActionLoading ? null : _handleStartWork,
            ),
          ),
        ],
      );
    }

    if (status == OrderStatus.inProgress) {
      return SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFD97706),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 3,
          ),
          icon: const Icon(Icons.done_all_rounded),
          label: const Text(
            '✅ Complete Work (වැඩ අවසන් කරන්න)',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          onPressed: _isActionLoading ? null : _handleCompleteWorkPopup,
        ),
      );
    }

    // Completed state: Offer Invoice & Warranty view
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.receipt_long_rounded),
            label: Text(
              savedInvoice != null
                  ? 'View Final Invoice & Payment (${_currentOrder.amount})'
                  : 'Open Final Invoice & Warranty Generator',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FinalInvoicePage(
                    order: _currentOrder,
                    warranty: savedWarranty,
                    partsList: savedWarranty?.partsReplaced ?? const [],
                    completedTasks: _completedWorkItems,
                    completionNotes: _notesController.text,
                    elapsedWorkSeconds: _elapsedSeconds,
                  ),
                ),
              ).then((_) => setState(() {}));
            },
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.deepEvergreen,
              side: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.verified_rounded),
            label: const Text(
              'View Digital E-Warranty Certificate',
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
      ],
    );
  }
}
