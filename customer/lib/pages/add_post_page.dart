import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/post_service.dart';
import '../services/api_client.dart';
import '../services/theme_service.dart';
import '../services/user_service.dart';
import '../validation/validators.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  AddPostPage — Form to create a new care/trade service post
// ─────────────────────────────────────────────────────────────────────────────

Color get _kBg          => ThemeService.instance.bg;
Color get _kCard        => ThemeService.instance.card;
const _kThemeGreen  = Color(0xFF0B132B);
const _kHeaderGreen = Color(0xFF1C2541);
Color get _kText        => ThemeService.instance.text;
Color get _kSubtext     => ThemeService.instance.subtext;
Color get _kBorder      => ThemeService.instance.border;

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
  final _descriptionCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _additionalContactCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _otherServiceCtrl = TextEditingController();

  bool _showAdditionalContact = false;
  bool _hasRegisteredPhone = false;
  bool _hasRegisteredEmail = false;

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);

  final List<XFile> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();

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
    _prefillRegisteredContactDetails();
    _loadCategories();
  }

  Future<void> _prefillRegisteredContactDetails() async {
    void applyProfile() {
      final profile = UserService.instance.profile;
      final phone = profile.phone.trim();
      final email = profile.email.trim();
      if (!mounted) return;
      setState(() {
        if (phone.isNotEmpty && _contactCtrl.text.trim().isEmpty) {
          _contactCtrl.text = phone;
          _hasRegisteredPhone = true;
        }
        if (email.isNotEmpty && _emailCtrl.text.trim().isEmpty) {
          _emailCtrl.text = email;
          _hasRegisteredEmail = true;
        }
      });
    }

    applyProfile();
    if (!_hasRegisteredPhone || !_hasRegisteredEmail) {
      await UserService.instance.syncProfileFromDb();
      applyProfile();
    }
  }

  void _loadCategories() async {
    try {
      final res = await ApiClient.instance.get('/services/categories', authenticated: false);
      if (res.isSuccess && res.data is List && mounted) {
        final list = res.data as List;
        final fetched = <String>[];
        for (var item in list) {
          if (item is Map && item['name'] != null) {
            final name = item['name'].toString().trim();
            if (name.isNotEmpty && !fetched.contains(name)) {
              fetched.add(name);
            }
          }
        }
        if (fetched.isNotEmpty) {
          setState(() {
            for (var f in fetched) {
              if (!_caregiverOptions.any((e) => e.toLowerCase() == f.toLowerCase())) {
                _caregiverOptions.insert(_caregiverOptions.length - 1, f);
              }
            }
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descriptionCtrl.dispose();
    _contactCtrl.dispose();
    _additionalContactCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _otherServiceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    HapticFeedback.lightImpact();
    if (_selectedImages.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('You can only upload up to 5 images.'),
          backgroundColor: const Color(0xFFE53935),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    try {
      final pickedFiles = await _picker.pickMultiImage(
        imageQuality: 80,
      );
      if (pickedFiles.isNotEmpty) {
        setState(() {
          final remainingSlots = 5 - _selectedImages.length;
          _selectedImages.addAll(pickedFiles.take(remainingSlots));
        });
      }
    } catch (e) {
      debugPrint('[AddPostPage] Error picking images: $e');
    }
  }

  void _removeImage(int index) {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  Future<void> _pickDate() async {
    HapticFeedback.lightImpact();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        final isDark = ThemeService.instance.isDarkMode;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? ColorScheme.dark(
                    primary: _kHeaderGreen,
                    onPrimary: Colors.white,
                    surface: _kCard,
                    onSurface: _kText,
                  )
                : ColorScheme.light(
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
        final isDark = ThemeService.instance.isDarkMode;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? ColorScheme.dark(
                    primary: _kHeaderGreen,
                    onPrimary: Colors.white,
                    surface: _kCard,
                    onSurface: _kText,
                  )
                : ColorScheme.light(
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
      description: _descriptionCtrl.text.trim(),
      contactNumber: _contactCtrl.text.trim(),
      additionalContactNumber: _showAdditionalContact
          ? _additionalContactCtrl.text.trim()
          : null,
      contactEmail: _emailCtrl.text.trim(),
      images: _selectedImages.map((f) => f.path).toList(),
      location: _addressCtrl.text.trim(),
      date: _selectedDate,
      time: _formatTime(_selectedTime),
      whoNeed: whoNeedFinal,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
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
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) => Scaffold(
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
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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

                    // 2. Description (Provide more details about the issue or service)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        _buildLabel('Description', subtitle: 'Provide more details about the issue or service'),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _descriptionCtrl,
                          builder: (context, value, child) {
                            return Text(
                              '${value.text.length} / 500',
                              style: TextStyle(
                                color: _kSubtext,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildDescriptionField(),

                    const SizedBox(height: 20),

                    // 3. Who Need (Service Provider Category — full width)
                    _buildLabel('Who Need', subtitle: 'Select service provider category'),
                    const SizedBox(height: 8),
                    _buildDropdownField(),

                    // If 'Other' is selected, show custom service input right under Who Need
                    if (_selectedWhoNeed == 'Other') ...[
                      const SizedBox(height: 16),
                      _buildLabel('Specify Service Professional Needed', subtitle: 'What professional or trade do you require?'),
                      const SizedBox(height: 8),
                      _buildInputField(
                        controller: _otherServiceCtrl,
                        hint: 'e.g. Roof Repairer, Locksmith, Solar Specialist, Pest Control...',
                        icon: Icons.miscellaneous_services_rounded,
                        validator: (val) => _selectedWhoNeed == 'Other'
                            ? AppValidators.validateRequired(val, 'required service professional', minLength: 2)
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F8F8),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFB2EBF2)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.admin_panel_settings_outlined, size: 16, color: Color(0xFF00838F)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'This custom category will be sent to the Administrator to officially review and add to the platform.',
                                style: TextStyle(
                                  color: Color(0xFF00695C),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // 4. Customer Contact Number (Full width — auto-filled from registered account)
                    _buildLabel('Contact Number', subtitle: 'Registered contact number'),
                    const SizedBox(height: 8),
                    _buildInputField(
                      controller: _contactCtrl,
                      hint: 'e.g. 077 123 4567',
                      icon: Icons.phone_outlined,
                      readOnly: _hasRegisteredPhone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: _hasRegisteredPhone
                          ? null
                          : [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter contact number';
                        }
                        return AppValidators.validatePhone(val);
                      },
                    ),

                    const SizedBox(height: 10),

                    // Optional Additional Contact Number toggle / field
                    if (!_showAdditionalContact)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            setState(() => _showAdditionalContact = true);
                          },
                          icon: const Icon(Icons.add_call, size: 16, color: _kHeaderGreen),
                          label: const Text(
                            'Add another contact number',
                            style: TextStyle(
                              color: _kHeaderGreen,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      )
                    else ...[
                      const SizedBox(height: 4),
                      _buildLabel('Additional Contact Number', subtitle: 'Optional'),
                      const SizedBox(height: 8),
                      _buildInputField(
                        controller: _additionalContactCtrl,
                        hint: 'e.g. 071 234 5678',
                        icon: Icons.phone_forwarded_outlined,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        suffixIcon: IconButton(
                          icon: Icon(Icons.close_rounded, size: 18, color: _kSubtext),
                          tooltip: 'Remove extra number',
                          onPressed: () {
                            setState(() {
                              _additionalContactCtrl.clear();
                              _showAdditionalContact = false;
                            });
                          },
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return null;
                          return AppValidators.validatePhone(val);
                        },
                      ),
                    ],

                    const SizedBox(height: 16),

                    // 5. Email (Auto-filled from registered account)
                    _buildLabel('Email', subtitle: 'Registered email'),
                    const SizedBox(height: 8),
                    _buildInputField(
                      controller: _emailCtrl,
                      hint: 'e.g. name@example.com',
                      icon: Icons.email_outlined,
                      readOnly: _hasRegisteredEmail,
                      keyboardType: TextInputType.emailAddress,
                      validator: (val) => AppValidators.validateEmail(val),
                    ),

                    const SizedBox(height: 20),

                    // 4. Address (Where is service required?)
                    _buildLabel('Address', subtitle: 'Where is service required?'),
                    const SizedBox(height: 8),
                    _buildInputField(
                      controller: _addressCtrl,
                      hint: 'e.g. Colombo 07, Havelock City',
                      icon: Icons.location_on_outlined,
                      validator: (val) => AppValidators.validateRequired(val, 'service address', minLength: 2),
                    ),

                    const SizedBox(height: 20),

                    // 5. Date & Time Row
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

                    const SizedBox(height: 24),

                    // 6. Add Images (Optional)
                    _buildLabel('Add Images', subtitle: 'Optional', icon: Icons.image_outlined),
                    const SizedBox(height: 10),
                    _buildImagesSection(),

                    const SizedBox(height: 36),

                    // 7. Add Post Button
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
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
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
    ),
    );
  }

  // ── Helper Widgets ──────────────────────────────────────────

  Widget _buildLabel(String label, {String? subtitle, IconData? icon}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: _kHeaderGreen),
          const SizedBox(width: 6),
        ],
        Text(
          label,
          style: TextStyle(
            color: _kText,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '($subtitle)',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _kSubtext,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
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
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    bool readOnly = false,
    Widget? suffixIcon,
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
        readOnly: readOnly,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        style: TextStyle(color: readOnly ? _kSubtext : _kText, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: _kSubtext, fontSize: 13),
          prefixIcon: Icon(icon, color: _kHeaderGreen, size: 22),
          suffixIcon: suffixIcon ??
              (readOnly
                  ? Icon(Icons.lock_outline_rounded, size: 17, color: _kSubtext)
                  : null),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _kBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _kBorder),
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

  Widget _buildDescriptionField() {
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
        controller: _descriptionCtrl,
        maxLines: 4,
        maxLength: 500,
        buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
        style: TextStyle(color: _kText, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'e.g. The bathroom pipe is leaking and water is not stopping. Need a plumber to fix it as soon as possible.',
          hintStyle: TextStyle(color: _kSubtext, fontSize: 13),
          prefixIcon: const Padding(
            padding: EdgeInsets.only(bottom: 56),
            child: Icon(Icons.assignment_outlined, color: _kHeaderGreen, size: 22),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _kBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _kBorder),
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
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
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
          dropdownColor: _kCard,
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      opt,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _kText,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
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
                style: TextStyle(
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

  Widget _buildImagesSection() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Dotted / dashed upload box
          GestureDetector(
            onTap: _pickImages,
            child: CustomPaint(
              painter: _DottedBorderPainter(
                color: const Color(0xFF1C2541).withValues(alpha: 0.5),
                strokeWidth: 1.5,
                dashPattern: const [6, 4],
                radius: 16,
              ),
              child: Container(
                width: 220,
                height: 100,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: ThemeService.instance.isDarkMode ? _kCard : const Color(0xFFEAF4FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_upload_outlined, color: _kHeaderGreen, size: 28),
                    const SizedBox(height: 6),
                    Text(
                      'Tap to add images',
                      style: TextStyle(
                        color: _kText,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Add photos of the issue or area\n(Max 5 images, JPG/PNG, up to 5 MB each)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _kSubtext,
                        fontSize: 9.5,
                        height: 1.2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Display selected image previews
          ...List.generate(_selectedImages.length > 2 ? 2 : _selectedImages.length, (index) {
            final file = _selectedImages[index];
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(file.path),
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: () => _removeImage(index),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          // Remaining images counter badge (e.g. +3)
          if (_selectedImages.length > 2)
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4FA),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  '+${_selectedImages.length - 2}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _kHeaderGreen,
                  ),
                ),
              ),
            ),
        ],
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

// ─────────────────────────────────────────────────────────────────────────────
//  DottedBorderPainter for Upload Box
// ─────────────────────────────────────────────────────────────────────────────
class _DottedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final List<double> dashPattern;
  final double radius;

  _DottedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.dashPattern,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    final dashedPath = _createDashedPath(path, dashPattern);
    canvas.drawPath(dashedPath, paint);
  }

  Path _createDashedPath(Path source, List<double> pattern) {
    final dest = Path();
    for (final metric in source.computeMetrics()) {
      double distance = 0.0;
      int patternIndex = 0;
      while (distance < metric.length) {
        final len = pattern[patternIndex % pattern.length];
        final next = distance + len;
        if (patternIndex % 2 == 0) {
          dest.addPath(
            metric.extractPath(distance, next.clamp(0.0, metric.length)),
            Offset.zero,
          );
        }
        distance = next;
        patternIndex++;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant _DottedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}
