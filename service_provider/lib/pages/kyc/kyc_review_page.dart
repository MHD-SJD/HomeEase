import 'package:flutter/material.dart';
import '../../services/kyc_service.dart';
import '../../theme/app_colors.dart';
import '../../routers/app_routes.dart';
import 'widgets/kyc_step_indicator.dart';
import 'widgets/kyc_dev_status_sheet.dart';

class KycReviewPage extends StatefulWidget {
  const KycReviewPage({super.key});

  @override
  State<KycReviewPage> createState() => _KycReviewPageState();
}

class _KycReviewPageState extends State<KycReviewPage> {
  final _kycService = KycService();
  bool _agreedToDeclaration = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _agreedToDeclaration = _kycService.data.agreedToTerms;
  }

  void _handleSubmit() async {
    if (!_agreedToDeclaration) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the accuracy declaration and privacy terms before submitting.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final data = _kycService.data;
    if (!data.personal.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Personal details are incomplete. Please edit section 1.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (!data.documents.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Identity documents are incomplete. Please upload NIC front, back, and selfie.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    _kycService.setAgreedToTerms(true);
    final submitted = await _kycService.submitApplication();

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    if (!submitted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _kycService.errorMessage ??
                'Failed to submit verification details. Please retry.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Verification details submitted and saved for review!'),
        backgroundColor: Color(0xFF1C2541),
        duration: Duration(seconds: 2),
      ),
    );

    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.kycStatus,
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = _kycService.data;
    final personal = data.personal;
    final docs = data.documents;
    final address = data.address;
    final skills = data.skills;
    final bank = data.bank;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Review Application', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.darkForest),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step Indicator
              const KycStepIndicator(currentStep: 6),
              const SizedBox(height: 20),

              // Title
              Text(
                'Review & Confirm',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Verify your information before submission. Tap "Edit" on any section to modify details.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
              ),
              const SizedBox(height: 20),

              // Section 1: Personal Details
              _buildSectionCard(
                title: '1. Personal Details',
                onEdit: () {
                  Navigator.pushNamed(context, AppRoutes.kycPersonal).then((_) => setState(() {}));
                },
                rows: [
                  {'label': 'Full Name', 'value': personal.fullName.isNotEmpty ? personal.fullName : 'Not entered'},
                  {
                    'label': 'Date of Birth',
                    'value': personal.dateOfBirth != null
                        ? '${personal.dateOfBirth!.year}-${personal.dateOfBirth!.month.toString().padLeft(2, '0')}-${personal.dateOfBirth!.day.toString().padLeft(2, '0')}'
                        : 'Not selected'
                  },
                  {'label': 'NIC Number', 'value': personal.nicNumber.isNotEmpty ? personal.nicNumber : 'Not entered'},
                  {'label': 'Contact Phone', 'value': personal.contactNumber.isNotEmpty ? personal.contactNumber : 'Not entered'},
                  {'label': 'Email Address', 'value': personal.email.isNotEmpty ? personal.email : 'Not entered'},
                ],
              ),
              const SizedBox(height: 16),

              // Section 2: Identity Documents
              _buildSectionCard(
                title: '2. Identity Documents',
                onEdit: () {
                  Navigator.pushNamed(context, AppRoutes.kycDocuments).then((_) => setState(() {}));
                },
                rows: [
                  {
                    'label': 'NIC (Front)',
                    'value': docs.nicFront != null ? 'Uploaded: ${docs.nicFront!.fileName}' : 'Missing (Required)'
                  },
                  {
                    'label': 'NIC (Back)',
                    'value': docs.nicBack != null ? 'Uploaded: ${docs.nicBack!.fileName}' : 'Missing (Required)'
                  },
                  {
                    'label': 'Provider Selfie',
                    'value': docs.selfie != null ? 'Uploaded: ${docs.selfie!.fileName}' : 'Missing (Required)'
                  },
                ],
              ),
              const SizedBox(height: 16),

              // Section 3: Address Details
              _buildSectionCard(
                title: '3. Address & Coverage',
                onEdit: () {
                  Navigator.pushNamed(context, AppRoutes.kycAddress).then((_) => setState(() {}));
                },
                rows: [
                  {'label': 'Permanent Address', 'value': '${address.permanentAddressLine1}, ${address.city}'},
                  {'label': 'Province & District', 'value': '${address.district}, ${address.province}'},
                  {'label': 'Postal Code', 'value': address.postalCode.isNotEmpty ? address.postalCode : 'N/A'},
                  {
                    'label': 'Operating Areas',
                    'value': address.coverageAreas.isNotEmpty ? address.coverageAreas.join(', ') : 'None selected'
                  },
                  {
                    'label': 'Address Proof',
                    'value': address.addressProofDoc != null ? address.addressProofDoc!.fileName : 'Not provided (Optional)'
                  },
                ],
              ),
              const SizedBox(height: 16),

              // Section 4: Service & Skills
              _buildSectionCard(
                title: '4. Services & Qualifications',
                onEdit: () {
                  Navigator.pushNamed(context, AppRoutes.kycSkills).then((_) => setState(() {}));
                },
                rows: [
                  {'label': 'Service Trades', 'value': skills.selectedCategories.join(', ')},
                  {'label': 'Experience', 'value': skills.yearsOfExperience},
                  {'label': 'Specializations', 'value': skills.specializations.join(', ')},
                  {'label': 'Professional Bio', 'value': skills.bio.isNotEmpty ? skills.bio : 'Not entered'},
                  {
                    'label': 'Certificates',
                    'value': skills.certificateDocs.isNotEmpty ? skills.certificateDocs.first.fileName : 'None uploaded'
                  },
                ],
              ),
              const SizedBox(height: 16),

              // Section 5: Bank Details
              _buildSectionCard(
                title: '5. Banking Payout Details',
                onEdit: () {
                  Navigator.pushNamed(context, AppRoutes.kycBank).then((_) => setState(() {}));
                },
                rows: bank.isSkipped
                    ? [
                        {'label': 'Bank Status', 'value': 'Skipped for onboarding (Can add later)'}
                      ]
                    : [
                        {'label': 'Account Holder', 'value': bank.accountHolderName},
                        {'label': 'Bank Name', 'value': bank.bankName},
                        {'label': 'Branch', 'value': bank.branchName},
                        {'label': 'Account Number', 'value': bank.maskedAccountNumber},
                      ],
              ),
              const SizedBox(height: 20),

              // Declaration & Terms Checkbox
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.softSage.withValues(alpha: 0.5)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _agreedToDeclaration,
                        activeColor: AppColors.primaryGreen,
                        onChanged: (val) {
                          setState(() {
                            _agreedToDeclaration = val ?? false;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'I hereby confirm that all information and identity documents provided are genuine and belong to me. I acknowledge that falsified information will lead to immediate provider account termination.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade800,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Submit Application Button
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 2,
                  ),
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  child: _isSubmitting
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            SizedBox(width: 12),
                            Text('Submitting Application...', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                          ],
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.send_rounded, size: 18),
                            SizedBox(width: 8),
                            Text('Submit for Verification', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required VoidCallback onEdit,
    required List<Map<String, String>> rows,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 14, color: AppColors.primaryGreen),
                  label: const Text(
                    'Edit',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                  ),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 4),
            ...rows.map((row) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 125,
                      child: Text(
                        row['label']!,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        row['value']!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.darkForest,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
