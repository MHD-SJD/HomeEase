import 'package:flutter/material.dart';
import '../services/kyc_service.dart';
import '../services/order_service.dart';
import '../theme/app_colors.dart';

class AvailabilitySettingsPage extends StatefulWidget {
  const AvailabilitySettingsPage({super.key});

  @override
  State<AvailabilitySettingsPage> createState() =>
      _AvailabilitySettingsPageState();
}

class _AvailabilitySettingsPageState extends State<AvailabilitySettingsPage> {
  final OrderService _orderService = OrderService();
  final KycService _kycService = KycService();

  late bool _isOnline;
  late bool _isImmediate;
  late List<String> _selectedDays;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  bool _instantBooking = true;
  int _maxDailyJobs = 4;

  final List<String> _allDays = const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _isOnline = _orderService.isOnline;
    _isImmediate = _orderService.isImmediateWorkActive;
    _selectedDays = List<String>.from(
      _kycService.data.skills.availableDays.isNotEmpty
          ? _kycService.data.skills.availableDays
          : ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'],
    );
    _parseWorkingHours(_kycService.data.skills.workingHours);
  }

  void _parseWorkingHours(String rawHours) {
    _startTime = const TimeOfDay(hour: 8, minute: 0);
    _endTime = const TimeOfDay(hour: 18, minute: 0);

    try {
      final parts = rawHours.split('-');
      if (parts.length == 2) {
        _startTime = _parseSingleTime(parts[0].trim());
        _endTime = _parseSingleTime(parts[1].trim());
      }
    } catch (_) {}
  }

  TimeOfDay _parseSingleTime(String t) {
    final clean = t.toUpperCase();
    final isPM = clean.contains('PM');
    final isAM = clean.contains('AM');
    final digits = clean.replaceAll(RegExp(r'[^0-9:]'), '');
    final parts = digits.split(':');
    int hour = int.tryParse(parts[0]) ?? 8;
    int minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;

    if (isPM && hour < 12) hour += 12;
    if (isAM && hour == 12) hour = 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
      builder: (context, child) => _timePickerTheme(child),
    );
    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
      builder: (context, child) => _timePickerTheme(child),
    );
    if (picked != null) {
      setState(() => _endTime = picked);
    }
  }

  Widget _timePickerTheme(Widget? child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.light(
          primary: AppColors.primaryGreen,
          onPrimary: Colors.white,
          onSurface: AppColors.darkForest,
        ),
      ),
      child: child ?? const SizedBox(),
    );
  }

  void _saveSettings() {
    _orderService.toggleOnlineStatus(_isOnline);
    _orderService.toggleImmediateWork(_isImmediate);
    final hoursString = '${_formatTime(_startTime)} - ${_formatTime(_endTime)}';

    final updatedSkills = _kycService.data.skills.copyWith(
      availableDays: _selectedDays,
      workingHours: hoursString,
    );
    _kycService.updateSkills(updatedSkills);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Availability settings saved successfully!'),
        backgroundColor: AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: const Text('Availability & Schedule'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Header Toggle Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: _isOnline
                    ? AppColors.welcomeGradient
                    : const LinearGradient(
                        colors: [Color(0xFF374151), Color(0xFF1F2937)],
                      ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isOnline
                          ? Icons.radar_rounded
                          : Icons.do_not_disturb_on_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isOnline ? 'Online • Taking Bookings' : 'Offline • Paused',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isOnline
                              ? 'Your profile is visible to homeowners nearby'
                              : 'You will not receive new customer calls/orders',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _isOnline,
                    onChanged: (val) {
                      setState(() => _isOnline = val);
                      _orderService.toggleOnlineStatus(val);
                    },
                    activeThumbColor: Colors.white,
                    activeTrackColor: const Color(0xFF4ADE80),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Working Days Card
            _buildSectionCard(
              title: 'Weekly Working Days',
              subtitle: 'Select days when you are open to take home service jobs',
              icon: Icons.calendar_today_rounded,
              child: Column(
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _allDays.map((day) {
                      final isSelected = _selectedDays.contains(day);
                      return FilterChip(
                        label: Text(day),
                        selected: isSelected,
                        onSelected: (bool selected) {
                          setState(() {
                            if (selected) {
                              _selectedDays.add(day);
                            } else {
                              if (_selectedDays.length > 1) {
                                _selectedDays.remove(day);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('At least one working day must be selected'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            }
                          });
                        },
                        selectedColor: AppColors.lightMint,
                        checkmarkColor: AppColors.primaryGreen,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? AppColors.deepEvergreen : Colors.grey.shade700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: isSelected ? AppColors.primaryGreen : Colors.grey.shade300,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.done_all_rounded, size: 16),
                        label: const Text('All 7 Days', style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          setState(() => _selectedDays = List.from(_allDays));
                        },
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.work_outline_rounded, size: 16),
                        label: const Text('Mon - Fri Only', style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          setState(() {
                            _selectedDays = [
                              'Monday',
                              'Tuesday',
                              'Wednesday',
                              'Thursday',
                              'Friday'
                            ];
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Shift Operating Hours Card
            _buildSectionCard(
              title: 'Operating Shift Hours',
              subtitle: 'Specify start and closing hour for customer visits',
              icon: Icons.schedule_rounded,
              child: Row(
                children: [
                  Expanded(
                    child: _buildTimePickerTile(
                      label: 'Shift Starts',
                      time: _formatTime(_startTime),
                      onTap: _pickStartTime,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Icon(Icons.arrow_forward_rounded, color: Colors.grey),
                  ),
                  Expanded(
                    child: _buildTimePickerTile(
                      label: 'Shift Closes',
                      time: _formatTime(_endTime),
                      onTap: _pickEndTime,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Advanced Job Capacity Card
            _buildSectionCard(
              title: 'Booking Rules & Limits',
              subtitle: 'Control incoming demand and dispatch preferences',
              icon: Icons.tune_rounded,
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Instant Job Acceptance',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      'Auto-confirm requests matching your exact skills and location',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _instantBooking,
                    activeTrackColor: AppColors.primaryGreen,
                    onChanged: (val) => setState(() => _instantBooking = val),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Maximum Daily Appointments',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Stop assigning orders after $_maxDailyJobs bookings/day',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            color: _maxDailyJobs > 1 ? AppColors.primaryGreen : Colors.grey,
                            onPressed: _maxDailyJobs > 1
                                ? () => setState(() => _maxDailyJobs--)
                                : null,
                          ),
                          Text(
                            '$_maxDailyJobs',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            color: _maxDailyJobs < 10 ? AppColors.primaryGreen : Colors.grey,
                            onPressed: _maxDailyJobs < 10
                                ? () => setState(() => _maxDailyJobs++)
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Immediate & Emergency Works Section Card
            _buildSectionCard(
              title: '⚡ Immediate & Emergency Works',
              subtitle: 'Accept on-demand urgent breakdown and repair calls',
              icon: Icons.bolt_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Active for Immediate Emergency Works',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      'Appear in urgent breakdown searches for immediate dispatch (burst pipes, lockouts, power failure)',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _isImmediate,
                    activeTrackColor: const Color(0xFFF59E0B),
                    onChanged: (val) {
                      setState(() => _isImmediate = val);
                      _orderService.toggleImmediateWork(val);
                    },
                  ),
                  if (_isImmediate) ...[
                    const Divider(),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFCD34D)),
                      ),
                      child: const Column(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.timer_outlined, size: 16, color: Color(0xFFB45309)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Guaranteed Response Window: 30 - 60 minutes',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(Icons.price_check_rounded, size: 16, color: Color(0xFFB45309)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Emergency Rate: Standard fee + 20% Express Surge',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Save CTA Button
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
                  elevation: 2,
                ),
                icon: const Icon(Icons.save_rounded),
                label: const Text(
                  'Save Availability Settings',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                onPressed: _saveSettings,
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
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
                  color: AppColors.lightMint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.deepEvergreen, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkForest,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildTimePickerTile({
    required String label,
    required String time,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.access_time_rounded, size: 16, color: AppColors.primaryGreen),
                const SizedBox(width: 6),
                Text(
                  time,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
