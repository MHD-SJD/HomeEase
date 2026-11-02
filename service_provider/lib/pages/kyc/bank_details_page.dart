import 'package:flutter/material.dart';
import '../../models/kyc_model.dart';
import '../../services/kyc_service.dart';
import '../../theme/app_colors.dart';
import '../../routers/app_routes.dart';
import 'widgets/kyc_step_indicator.dart';
import 'widgets/kyc_dev_status_sheet.dart';

class BankDetailsPage extends StatefulWidget {
  const BankDetailsPage({super.key});

  @override
  State<BankDetailsPage> createState() => _BankDetailsPageState();
}

class _BankDetailsPageState extends State<BankDetailsPage> {
  final _formKey = GlobalKey<FormState>();
  final _kycService = KycService();

  late TextEditingController _holderNameController;
  late TextEditingController _branchController;
  late TextEditingController _accountNumberController;
  late TextEditingController _confirmAccountController;

  String _selectedBank = 'Commercial Bank of Ceylon';
  bool _isSkipped = false;
  bool _obscureAccount = true;

  static const List<String> _sriLankanBanks = [
    'Commercial Bank of Ceylon',
    'Bank of Ceylon (BOC)',
    'People\'s Bank',
    'Sampath Bank',
    'Hatton National Bank (HNB)',
    'Nations Trust Bank (NTB)',
    'Seylan Bank',
    'DFCC Bank',
    'National Development Bank (NDB)',
    'Union Bank of Colombo',
    'Pan Asia Banking Corporation',
    'Amana Bank',
    'Cargills Bank',
  ];

  @override
  void initState() {
    super.initState();
    final bank = _kycService.data.bank;
    _holderNameController = TextEditingController(text: bank.accountHolderName);
    _branchController = TextEditingController(text: bank.branchName);
    _accountNumberController = TextEditingController(text: bank.accountNumber);
    _confirmAccountController = TextEditingController(text: bank.confirmAccountNumber);
    _selectedBank = bank.bankName.isNotEmpty ? bank.bankName : 'Commercial Bank of Ceylon';
    _isSkipped = bank.isSkipped;
  }

  @override
  void dispose() {
    _holderNameController.dispose();
    _branchController.dispose();
    _accountNumberController.dispose();
    _confirmAccountController.dispose();
    super.dispose();
  }

  void _saveCurrentState() {
    _kycService.updateBank(
      BankDetails(
        accountHolderName: _holderNameController.text.trim(),
        bankName: _selectedBank,
        branchName: _branchController.text.trim(),
        accountNumber: _accountNumberController.text.trim(),
        confirmAccountNumber: _confirmAccountController.text.trim(),
        isSkipped: _isSkipped,
      ),
    );
  }

  void _handleContinue() {
    if (!_isSkipped) {
      if (!_formKey.currentState!.validate()) {
        return;
      }
    }

    _saveCurrentState();
    _kycService.setCurrentStep(6);
    Navigator.pushNamed(context, AppRoutes.kycReview);
  }

  void _handleSkip() {
    setState(() {
      _isSkipped = true;
    });
    _saveCurrentState();
    _kycService.setCurrentStep(6);
    Navigator.pushNamed(context, AppRoutes.kycReview);
  }

  void _handleSaveDraft() {
    _saveCurrentState();
    _kycService.saveDraft(5);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bank details draft saved.'),
        backgroundColor: AppColors.primaryGreen,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F7),
      appBar: AppBar(
        title: const Text('KYC Verification', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
                const KycStepIndicator(currentStep: 5),
                const SizedBox(height: 20),

                // Title
                Text(
                  'Bank Payout Details',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Provide your bank account details for direct deposit of your weekly customer service earnings.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                ),
                const SizedBox(height: 16),

                // Purpose explanation banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.lightMint.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.softSage.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.account_balance_rounded, color: AppColors.primaryGreen, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'How Service Payouts Work',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Earnings from completed bookings are paid out every Tuesday via Sri Lankan CEFT or SLIPS local transfer directly to your verified account.',
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade800, height: 1.3),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Skip toggle switch card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.primaryGreen,
                    title: const Text(
                      'Skip bank details for now',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkForest),
                    ),
                    subtitle: const Text(
                      'You can add your bank information later from Settings prior to accepting paid bookings.',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    value: _isSkipped,
                    onChanged: (val) {
                      setState(() {
                        _isSkipped = val;
                      });
                      _saveCurrentState();
                    },
                  ),
                ),
                const SizedBox(height: 20),

                if (!_isSkipped) ...[
                  // Account Holder Name
                  TextFormField(
                    controller: _holderNameController,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _saveCurrentState(),
                    decoration: const InputDecoration(
                      labelText: 'Account Holder Name *',
                      hintText: 'e.g. K D D SANDARUWAN',
                      prefixIcon: Icon(Icons.person_pin_outlined),
                      helperText: 'Must match your legal name or registered business name',
                    ),
                    validator: (v) {
                      if (!_isSkipped && (v == null || v.trim().isEmpty)) {
                        return 'Account holder name is required';
                      }
                      if (!_isSkipped && v!.trim().length < 3) {
                        return 'Please enter a valid holder name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Bank Name Dropdown
                  DropdownButtonFormField<String>(
                    initialValue: _sriLankanBanks.contains(_selectedBank) ? _selectedBank : _sriLankanBanks.first,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select Bank *',
                      prefixIcon: Icon(Icons.account_balance_outlined),
                    ),
                    items: _sriLankanBanks.map((b) {
                      return DropdownMenuItem(value: b, child: Text(b, overflow: TextOverflow.ellipsis));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedBank = val;
                        });
                        _saveCurrentState();
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // Branch Name
                  TextFormField(
                    controller: _branchController,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _saveCurrentState(),
                    decoration: const InputDecoration(
                      labelText: 'Bank Branch *',
                      hintText: 'e.g. Maharagama Branch (084)',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: (v) {
                      if (!_isSkipped && (v == null || v.trim().isEmpty)) {
                        return 'Branch name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Bank Account Number
                  TextFormField(
                    controller: _accountNumberController,
                    keyboardType: TextInputType.number,
                    obscureText: _obscureAccount,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _saveCurrentState(),
                    decoration: InputDecoration(
                      labelText: 'Bank Account Number *',
                      hintText: 'Enter 8 to 14 digit account number',
                      prefixIcon: const Icon(Icons.tag_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(_obscureAccount ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                        onPressed: () {
                          setState(() {
                            _obscureAccount = !_obscureAccount;
                          });
                        },
                      ),
                    ),
                    validator: (v) {
                      if (!_isSkipped && (v == null || v.trim().isEmpty)) {
                        return 'Account number is required';
                      }
                      if (!_isSkipped && v!.trim().length < 8) {
                        return 'Account number must be at least 8 digits';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Confirm Account Number
                  TextFormField(
                    controller: _confirmAccountController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _handleContinue(),
                    onChanged: (_) => _saveCurrentState(),
                    decoration: const InputDecoration(
                      labelText: 'Confirm Bank Account Number *',
                      hintText: 'Re-enter account number to verify',
                      prefixIcon: Icon(Icons.check_circle_outline_rounded),
                    ),
                    validator: (v) {
                      if (!_isSkipped) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Please confirm your account number';
                        }
                        if (v.trim() != _accountNumberController.text.trim()) {
                          return 'Account numbers do not match';
                        }
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // Frontend security mock disclaimer
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lock_rounded, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Frontend demonstration: No banking API or monetary transaction takes place.',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Navigation Buttons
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
                    const SizedBox(width: 8),
                    if (!_isSkipped)
                      Expanded(
                        flex: 1,
                        child: TextButton(
                          onPressed: _handleSkip,
                          child: const Text('Skip for Now', style: TextStyle(color: Colors.grey)),
                        ),
                      ),
                    const SizedBox(width: 8),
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
                            Text('Review & Submit', style: TextStyle(fontWeight: FontWeight.bold)),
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
