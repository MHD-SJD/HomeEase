import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/post_service.dart';
import '../validation/validators.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  AddPostPage — Form to create a new care/trade service post
// ─────────────────────────────────────────────────────────────────────────────

const _kBg          = Color(0xFFF4F7FB);
const _kCard        = Colors.white;
const _kThemeGreen  = Color(0xFF1B4D3E);
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kText        = Color(0xFF1A3C5E);
const _kSubtext     = Color(0xFF8FA3B1);
const _kBorder      = Color(0xFFE2E8F0);

class AddPostPage extends StatefulWidget {
  final String? initialCategory;
  final String? initialTitle;

  const AddPostPage({
    super.key,
    this.initialCategory,
    this.initialTitle,
  });

  @override
  State<AddPostPage> createState() => _AddPostPageState();
}

class _AddPostPageState extends State<AddPostPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _otherServiceCtrl = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);

  final List<String> _caregiverOptions = [
    'Plumber',
    'Carpenter',
    'Electrician',
    'Home Nurse',
    'Elderly Care',
    'Baby Care',
    'House Cleaner',
    'Painter',
    'Gardener',
    'General Handyman',
    'Other',
  ];

  late String _selectedWhoNeed;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null && _caregiverOptions.contains(widget.initialCategory)) {
      _selectedWhoNeed = widget.initialCategory!;
    } else {
      _selectedWhoNeed = _caregiverOptions.first;
    }
    if (widget.initialTitle != null) {
      _titleCtrl.text = widget.initialTitle!;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _otherServiceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    HapticFeedback.lightImpact();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _kHeaderGreen,
              onPrimary: Colors.white,
              onSurface: _kText,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    HapticFeedback.lightImpact();
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _kHeaderGreen,
              onPrimary: Colors.white,
              onSurface: _kText,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  void _submitPost() async {
    HapticFeedback.mediumImpact();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final whoNeedFinal = (_selectedWhoNeed == 'Other' && _otherServiceCtrl.text.trim().isNotEmpty)
        ? _otherServiceCtrl.text.trim()
        : _selectedWhoNeed;

    // Save post to PostService singleton and sync with backend
    await PostService.instance.addPost(
      title: _titleCtrl.text.trim(),
      location: _locationCtrl.text.trim(),
      date: _selectedDate,
      time: _formatTime(_selectedTime),
      whoNeed: whoNeedFinal,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.check_circle_rounded, color: Colors.white),
              SizedBox(width: 10),
              Text('Post added successfully!'),
            ],
          ),
          backgroundColor: _kHeaderGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: CustomScrollView(
        slivers: [
          // ── App Header ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 12,
                20,
                24,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_kThemeGreen, _kHeaderGreen],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Add New Post',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Request care & handy services',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Form Content ────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Title (What do you need?)
                    _buildLabel('Title', subtitle: 'What do you need?'),
                    const SizedBox(height: 8),
                    _buildInputField(
                      controller: _titleCtrl,
                      hint: 'e.g. Need urgent pipe repair in the bathroom',
                      icon: Icons.edit_note_rounded,
                      validator: (val) => AppValidators.validateRequired(val, 'what you need', minLength: 3),
                    ),

                    const SizedBox(height: 20),

                    // 2. Who Need (Caregivers / Trades dropdown)
                    _buildLabel('Who Need', subtitle: 'Select caregiver / service professional'),
                    const SizedBox(height: 8),
                    _buildDropdownField(),

                    // If 'Other' is selected, show custom service input above Location
                    if (_selectedWhoNeed == 'Other') ...[
                      const SizedBox(height: 20),
                      _buildLabel('Service Needed', subtitle: 'What service do you need?'),
                      const SizedBox(height: 8),
                      _buildInputField(
                        controller: _otherServiceCtrl,
                        hint: 'e.g. Pest Control, Solar Repair, Appliance Fix...',
                        icon: Icons.miscellaneous_services_rounded,
                        validator: (val) => _selectedWhoNeed == 'Other'
                            ? AppValidators.validateRequired(val, 'required service', minLength: 2)
                            : null,
                      ),
                    ],

                    const SizedBox(height: 20),

                    // 3. Location
                    _buildLabel('Location', subtitle: 'Where is service required?'),
                    const SizedBox(height: 8),
                    _buildInputField(
                      controller: _locationCtrl,
                      hint: 'e.g. Colombo 07, Havelock City',
                      icon: Icons.location_on_outlined,
                      validator: (val) => AppValidators.validateRequired(val, 'service location', minLength: 2),
                    ),

                    const SizedBox(height: 20),

                    // 4. Date & Time Row
                    Row(
                      children: [
                        // Date Picker
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Date'),
                              const SizedBox(height: 8),
                              _buildPickerTile(
                                icon: Icons.calendar_month_rounded,
                                text: _formatDate(_selectedDate),
                                onTap: _pickDate,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Time Picker
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Time'),
                              const SizedBox(height: 8),
                              _buildPickerTile(
                                icon: Icons.access_time_rounded,
                                text: _formatTime(_selectedTime),
                                onTap: _pickTime,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 36),

                    // 5. Add Post Button
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submitPost,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kHeaderGreen,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: _kHeaderGreen.withValues(alpha: 0.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.2,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.add_circle_outline_rounded, size: 22),
                                  SizedBox(width: 8),
                                  Text(
                                    'Add Post',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Helper Widgets ──────────────────────────────────────────

  Widget _buildLabel(String label, {String? subtitle}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _kText,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(width: 6),
          Text(
            '($subtitle)',
            style: const TextStyle(
              color: _kSubtext,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        validator: validator,
        style: const TextStyle(color: _kText, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: _kSubtext, fontSize: 13),
          prefixIcon: Icon(icon, color: _kHeaderGreen, size: 22),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _kBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _kBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _kHeaderGreen, width: 1.8),
          ),
          filled: true,
          fillColor: _kCard,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildDropdownField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedWhoNeed,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _kHeaderGreen),
          items: _caregiverOptions.map((opt) {
            return DropdownMenuItem<String>(
              value: opt,
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _kHeaderGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getCategoryIcon(opt),
                      color: _kHeaderGreen,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    opt,
                    style: const TextStyle(
                      color: _kText,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() => _selectedWhoNeed = val);
            }
          },
        ),
      ),
    );
  }

  Widget _buildPickerTile({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: _kHeaderGreen, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  color: _kText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat.toLowerCase()) {
      case 'plumber':
        return Icons.plumbing_rounded;
      case 'carpenter':
        return Icons.carpenter_rounded;
      case 'electrician':
        return Icons.electrical_services_rounded;
      case 'home nurse':
        return Icons.medical_services_rounded;
      case 'elderly care':
        return Icons.elderly_rounded;
      case 'baby care':
        return Icons.child_care_rounded;
      case 'house cleaner':
        return Icons.cleaning_services_rounded;
      case 'painter':
        return Icons.format_paint_rounded;
      case 'gardener':
        return Icons.yard_rounded;
      case 'other':
        return Icons.category_rounded;
      default:
        return Icons.handyman_rounded;
    }
  }
}
