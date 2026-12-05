import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/user_service.dart';
import '../services/theme_service.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens via ThemeService
// ─────────────────────────────────────────────
Color get _kBg          => ThemeService.instance.bg;
Color get _kCard        => ThemeService.instance.card;
Color get _kText        => ThemeService.instance.text;
Color get _kSubtext     => ThemeService.instance.subtext;
Color get _kBorder      => ThemeService.instance.border;
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kGreenLight  = Color(0xFFE9F5EC);

class PersonalDetailsPage extends StatefulWidget {
  const PersonalDetailsPage({super.key});

  @override
  State<PersonalDetailsPage> createState() => _PersonalDetailsPageState();
}

class _PersonalDetailsPageState extends State<PersonalDetailsPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _streetCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _hometownCtrl;
  late TextEditingController _addressCtrl;

  bool _isSaving = false;
  bool _isEditing = false;
  bool _isUploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    final p = UserService.instance.profile;
    _nameCtrl = TextEditingController(text: p.fullName);
    _phoneCtrl = TextEditingController(text: p.phone);
    _streetCtrl = TextEditingController(text: p.streetNo);
    _cityCtrl = TextEditingController(text: p.city);
    _hometownCtrl = TextEditingController(text: p.hometown);
    _addressCtrl = TextEditingController(text: p.fullAddress);

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0.03, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _streetCtrl.dispose();
    _cityCtrl.dispose();
    _hometownCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickProfilePhoto() async {
    if (_isUploadingAvatar) return;
    HapticFeedback.lightImpact();
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 72,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (picked == null) return;

      setState(() => _isUploadingAvatar = true);
      final bytes = await picked.readAsBytes();
      final lower = picked.name.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';

      final error = await UserService.instance.uploadAvatarBytes(
        bytes,
        mimeType: mime,
      );

      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);

      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile photo saved to database!'),
          backgroundColor: const Color(0xFF2D6A4F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not select photo: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _handleSave() async {
    if (_formKey.currentState?.validate() != true) return;

    HapticFeedback.lightImpact();
    setState(() => _isSaving = true);

    final current = UserService.instance.profile;
    final updated = current.copyWith(
      fullName: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      streetNo: _streetCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      hometown: _hometownCtrl.text.trim(),
      fullAddress: _addressCtrl.text.trim(),
    );

    final success = await UserService.instance.updateProfile(updated);

    if (mounted) {
      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Text(
                success ? 'Personal details updated successfully!' : 'Error saving details',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          backgroundColor: success ? const Color(0xFF2E7D45) : const Color(0xFFE53935),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([UserService.instance, ThemeService.instance]),
      builder: (context, _) {
        final p = UserService.instance.profile;
        final isDark = ThemeService.instance.isDarkMode;

        return Scaffold(
          backgroundColor: _kBg,
          body: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Form(
                key: _formKey,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // ── Header with Avatar & Save Action ──
                    _buildHeader(p, context),

                    // ── Basic Information Card ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        child: _buildCardContainer(
                          title: 'Basic Information',
                          icon: Icons.person_outline_rounded,
                          iconColor: const Color(0xFF2BAAAA),
                          iconBg: const Color(0xFFE8F8F8),
                          children: [
                            _buildInputLabel('Full Name', isRequired: true),
                            _buildInputField(
                              controller: _nameCtrl,
                              hint: 'Enter your full name',
                              icon: Icons.badge_outlined,
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty) ? 'Full Name is required' : null,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── Contact Information Card ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _buildCardContainer(
                          title: 'Contact Information',
                          icon: Icons.contact_phone_outlined,
                          iconColor: const Color(0xFF6C63FF),
                          iconBg: const Color(0xFFEEECFF),
                          children: [
                            _buildInputLabel('Email Address (Account ID)'),
                            _buildReadOnlyField(
                              value: p.email.isNotEmpty ? p.email : 'customer@homeease.lk',
                              icon: Icons.email_outlined,
                              isVerified: true,
                            ),
                            const SizedBox(height: 14),
                            _buildInputLabel('Phone Number', isRequired: true),
                            _buildInputField(
                              controller: _phoneCtrl,
                              hint: 'e.g. +94 77 123 4567',
                              icon: Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                              validator: (val) =>
                                  (val == null || val.trim().isEmpty) ? 'Phone number is required' : null,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── Address Information Card ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: _buildCardContainer(
                          title: 'Address Details',
                          icon: Icons.location_on_outlined,
                          iconColor: const Color(0xFFE09000),
                          iconBg: const Color(0xFFFFF4E4),
                          children: [
                            _buildInputLabel('Hometown'),
                            _buildInputField(
                              controller: _hometownCtrl,
                              hint: 'e.g. Kandy',
                              icon: Icons.map_outlined,
                            ),
                            const SizedBox(height: 14),
                            _buildInputLabel('Full Address'),
                            _buildInputField(
                              controller: _addressCtrl,
                              hint: 'Enter your complete address',
                              icon: Icons.pin_drop_outlined,
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── Primary Update Button ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                        child: SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _handleSave,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _kHeaderGreen,
                              elevation: 2,
                              shadowColor: _kHeaderGreen.withValues(alpha: 0.35),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.save_rounded, color: Colors.white, size: 20),
                                      SizedBox(width: 8),
                                      Text(
                                        'Update Personal Details',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),

                    // ── Verification badge chip ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _kHeaderGreen.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _kHeaderGreen.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _kGreenLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.verified_user_rounded, color: _kHeaderGreen, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'HomeEase Verified Member',
                                      style: TextStyle(color: isDark ? const Color(0xFF52B788) : _kHeaderGreen, fontSize: 13, fontWeight: FontWeight.w800),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Your details are securely encrypted and synced with the backend.',
                                      style: TextStyle(color: _kSubtext, fontSize: 11, height: 1.3),
                                    ),
                                  ],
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
            ),
          ),
        );
      },
    );
  }

  // ── Top Header ──
  SliverToBoxAdapter _buildHeader(UserProfile p, BuildContext context) {
    final avatarUrl = UserService.instance.resolveAvatarUrl(p.avatarPath);

    return SliverToBoxAdapter(
      child: Container(
        decoration: const BoxDecoration(
          color: _kHeaderGreen,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(32),
            bottomRight: Radius.circular(32),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              children: [
                // Top Nav Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                    const Text(
                      'Personal Details',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    // Action buttons (Edit toggle & Save)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Edit Toggle Button
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() => _isEditing = !_isEditing);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: _isEditing
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _isEditing ? Icons.close_rounded : Icons.edit_rounded,
                                  color: _isEditing ? _kHeaderGreen : Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _isEditing ? 'Cancel' : 'Edit',
                                  style: TextStyle(
                                    color: _isEditing ? _kHeaderGreen : Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_isEditing) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _isSaving ? null : _handleSave,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  if (_isSaving)
                                    const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(_kHeaderGreen),
                                      ),
                                    )
                                  else
                                    const Icon(Icons.check_rounded, color: _kHeaderGreen, size: 16),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'Save',
                                    style: TextStyle(color: _kHeaderGreen, fontSize: 13, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Avatar with Camera Tap Badge
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3ECFCF), Color(0xFF6C63FF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: ClipOval(
                        child: _isUploadingAvatar
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : avatarUrl.isNotEmpty
                            ? Image.network(
                                avatarUrl,
                                width: 86,
                                height: 86,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.person_rounded,
                                  color: Colors.white,
                                  size: 44,
                                ),
                              )
                            : const Icon(
                                Icons.person_rounded,
                                color: Colors.white,
                                size: 44,
                              ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _pickProfilePhoto,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 5,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.camera_alt_rounded, color: _kHeaderGreen, size: 16),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  p.fullName.isNotEmpty ? p.fullName : 'Customer Member',
                  style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  p.email.isNotEmpty ? p.email : 'customer@homeease.lk',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Card Container Helper ──
  Widget _buildCardContainer({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required List<Widget> children,
    VoidCallback? onEditTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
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
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: _kText,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onEditTap ?? () {
                  HapticFeedback.lightImpact();
                  setState(() => _isEditing = !_isEditing);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _isEditing ? _kHeaderGreen : _kBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _isEditing ? _kHeaderGreen : _kBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isEditing ? Icons.check_rounded : Icons.edit_rounded,
                        color: _isEditing ? Colors.white : _kHeaderGreen,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isEditing ? 'Done' : 'Edit',
                        style: TextStyle(
                          color: _isEditing ? Colors.white : _kHeaderGreen,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  // ── Label Helper ──
  Widget _buildInputLabel(String text, {bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              color: _kSubtext,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isRequired)
            const Text(
              ' *',
              style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
            ),
        ],
      ),
    );
  }

  // ── Editable Input Field Helper ──
  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      style: TextStyle(color: _kText, fontSize: 14, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: _kSubtext.withValues(alpha: 0.7), fontSize: 13),
        prefixIcon: Icon(icon, color: _kHeaderGreen, size: 18),
        filled: true,
        fillColor: ThemeService.instance.isDarkMode ? _kBg : const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _kBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _kBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _kHeaderGreen, width: 1.5),
        ),
      ),
    );
  }

  // ── Read Only Field Helper (Email) ──
  Widget _buildReadOnlyField({
    required String value,
    required IconData icon,
    bool isVerified = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ThemeService.instance.isDarkMode ? _kBg : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Icon(icon, color: _kSubtext, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: _kSubtext,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isVerified)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _kGreenLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_rounded, color: _kHeaderGreen, size: 12),
                  SizedBox(width: 4),
                  Text(
                    'Verified',
                    style: TextStyle(
                      color: _kHeaderGreen,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
