import 'package:flutter/material.dart';
import '../../models/kyc_model.dart';
import '../../services/kyc_service.dart';
import '../../theme/app_colors.dart';
import '../../routers/app_routes.dart';
import 'widgets/kyc_step_indicator.dart';
import 'widgets/kyc_dev_status_sheet.dart';

class PersonalDetailsPage extends StatefulWidget {
  const PersonalDetailsPage({super.key});

  @override
  State<PersonalDetailsPage> createState() => _PersonalDetailsPageState();
}

class _PersonalDetailsPageState extends State<PersonalDetailsPage> {
  final _formKey = GlobalKey<FormState>();
  final _kycService = KycService();

  late TextEditingController _fullNameController;
  late TextEditingController _nicController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  DateTime? _selectedDob;

  @override
  void initState() {
    super.initState();
    final personal = _kycService.data.personal;
    _fullNameController = TextEditingController(text: personal.fullName);
    _nicController = TextEditingController(text: personal.nicNumber);
    _phoneController = TextEditingController(text: personal.contactNumber);
    _emailController = TextEditingController(text: personal.email);
    _selectedDob = personal.dateOfBirth;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nicController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _saveCurrentState() {
    _kycService.updatePersonal(
      PersonalDetails(
        fullName: _fullNameController.text.trim(),
        dateOfBirth: _selectedDob,
        nicNumber: _nicController.text.trim().toUpperCase(),
        contactNumber: _phoneController.text.trim(),
        email: _emailController.text.trim(),
      ),
    );
  }

  void _pickDateOfBirth() async {
    final now = DateTime.now();
    // Providers must be at least 18 years old
    final eighteenYearsAgo = DateTime(now.year - 18, now.month, now.day);
    final initialDate = _selectedDob ?? DateTime(1995, 1, 1);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(eighteenYearsAgo) ? eighteenYearsAgo : initialDate,
      firstDate: DateTime(1940, 1, 1),
      lastDate: eighteenYearsAgo,
      helpText: 'SELECT YOUR DATE OF BIRTH',
      errorFormatText: 'Enter valid date',
      errorInvalidText: 'Service providers must be at least 18 years old',
    );

    if (picked != null) {
      setState(() {
        _selectedDob = picked;
      });
      _saveCurrentState();
    }
  }

  void _handleContinue() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select your Date of Birth to proceed.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    _saveCurrentState();
    _kycService.setCurrentStep(2);
    Navigator.pushNamed(context, AppRoutes.kycDocuments);
  }

  void _handleSaveDraft() {
    _saveCurrentState();
    _kycService.saveDraft(1);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Personal details saved as draft.'),
        backgroundColor: AppColors.primaryGreen,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Account Verification', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.darkForest),
          onPressed: () {
            _saveCurrentState();
            Navigator.pop(context);
          },
        ),
        actions: [
          TextButton.icon(
            onPressed: _handleSaveDraft,
            icon: const Icon(Icons.save_outlined, size: 16, color: AppColors.primaryGreen),
            label: const Text('Save Draft', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: const Icon(Icons.tune_rounded, size: 18, color: Colors.grey),
            tooltip: 'Dev Switcher',
            onPressed: () => KycDevStatusSheet.show(context),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Step Indicator
                const KycStepIndicator(currentStep: 1),
                const SizedBox(height: 20),

                // Section Title & Subtitle
                Text(
                  'Personal Information',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Please enter your legal information exactly as it appears on your Sri Lankan National Identity Card (NIC).',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                ),
                const SizedBox(height: 20),

                // Full Legal Name
                TextFormField(
                  controller: _fullNameController,
                  textCapitalization: TextCapitalization.words,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _saveCurrentState(),
                  decoration: const InputDecoration(
                    labelText: 'Full Legal Name *',
                    hintText: 'e.g. Kaluarachchige Dilan Sandaruwan',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Full legal name is required';
                    }
                    if (value.trim().length < 3) {
                      return 'Please enter your full legal name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Date of Birth Field (with date picker)
                InkWell(
                  onTap: _pickDateOfBirth,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Date of Birth (Minimum 18 Years) *',
                      prefixIcon: const Icon(Icons.calendar_month_outlined),
                      suffixIcon: const Icon(Icons.arrow_drop_down),
                      errorText: _selectedDob == null ? null : null,
                    ),
                    child: Text(
                      _selectedDob != null
                          ? '${_selectedDob!.year}-${_selectedDob!.month.toString().padLeft(2, '0')}-${_selectedDob!.day.toString().padLeft(2, '0')}'
                          : 'Select your date of birth',
                      style: TextStyle(
                        fontSize: 15,
                        color: _selectedDob != null ? AppColors.darkForest : Colors.grey.shade600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Sri Lankan NIC Number
                TextFormField(
                  controller: _nicController,
                  textCapitalization: TextCapitalization.characters,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _saveCurrentState(),
                  decoration: const InputDecoration(
                    labelText: 'Sri Lankan NIC Number *',
                    hintText: 'e.g. 951670123V or 199516701234',
                    prefixIcon: Icon(Icons.badge_outlined),
                    helperText: 'Old format (9 digits + V/X) or New format (12 digits)',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'NIC number is required';
                    }
                    if (!PersonalDetails.isNicValid(value)) {
                      return 'Invalid NIC format. Enter 9 digits + V/X or 12 digits';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Contact Phone Number
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _saveCurrentState(),
                  decoration: const InputDecoration(
                    labelText: 'Contact Phone Number *',
                    hintText: '+94 77 123 4567',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Contact number is required';
                    }
                    if (value.trim().length < 9) {
                      return 'Please enter a valid Sri Lankan phone number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Email Address
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _handleContinue(),
                  onChanged: (_) => _saveCurrentState(),
                  decoration: const InputDecoration(
                    labelText: 'Email Address *',
                    hintText: 'provider@example.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email address is required';
                    }
                    if (!value.contains('@') || !value.contains('.')) {
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),

                // Privacy assurance note
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 18, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Your personal details are used solely to confirm your provider identity in accordance with local regulations.',
                          style: TextStyle(fontSize: 11, color: Colors.blue.shade900, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Navigation buttons
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          _saveCurrentState();
                          Navigator.pop(context);
                        },
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _handleContinue,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Continue to Documents', style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
