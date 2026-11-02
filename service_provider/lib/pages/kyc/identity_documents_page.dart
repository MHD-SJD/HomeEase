import 'package:flutter/material.dart';
import '../../models/kyc_model.dart';
import '../../services/kyc_service.dart';
import '../../theme/app_colors.dart';
import '../../routers/app_routes.dart';
import 'widgets/kyc_step_indicator.dart';
import 'widgets/document_upload_card.dart';
import 'widgets/kyc_dev_status_sheet.dart';

class IdentityDocumentsPage extends StatefulWidget {
  const IdentityDocumentsPage({super.key});

  @override
  State<IdentityDocumentsPage> createState() => _IdentityDocumentsPageState();
}

class _IdentityDocumentsPageState extends State<IdentityDocumentsPage> {
  final _kycService = KycService();

  KycDocument? _nicFront;
  KycDocument? _nicBack;
  KycDocument? _selfie;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final docs = _kycService.data.documents;
    _nicFront = docs.nicFront;
    _nicBack = docs.nicBack;
    _selfie = docs.selfie;
  }

  void _saveCurrentState() {
    _kycService.updateDocuments(
      IdentityDocuments(
        nicFront: _nicFront,
        nicBack: _nicBack,
        selfie: _selfie,
      ),
    );
  }

  void _handleContinue() {
    setState(() {
      _validationError = null;
    });

    if (_nicFront == null || _nicBack == null || _selfie == null) {
      setState(() {
        _validationError = 'Please upload all 3 required identity documents (NIC Front, NIC Back, and Provider Selfie) to proceed.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload all required identity documents to continue.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    _saveCurrentState();
    _kycService.setCurrentStep(3);
    Navigator.pushNamed(context, AppRoutes.kycAddress);
  }

  void _handleSaveDraft() {
    _saveCurrentState();
    _kycService.saveDraft(2);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Identity documents draft saved.'),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step Indicator
              const KycStepIndicator(currentStep: 2),
              const SizedBox(height: 20),

              // Title
              Text(
                'Identity Documents',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Upload clear photographs of your Sri Lankan National Identity Card and a front-facing selfie portrait.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
              ),
              const SizedBox(height: 16),

              // Photo capture guideline card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.lightMint.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.softSage.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lightbulb_outline_rounded, color: AppColors.primaryGreen, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Guidelines for Quick Verification',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.darkForest),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildGuidelineBullet('Ensure all 4 corners of the NIC card are clearly visible.'),
                    _buildGuidelineBullet('Avoid flash reflections, dark shadows, or blurred text.'),
                    _buildGuidelineBullet('For selfie, look directly into the camera with good ambient lighting.'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Validation banner if error
              if (_validationError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded, color: Colors.red.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _validationError!,
                          style: TextStyle(fontSize: 12, color: Colors.red.shade900, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // 1. NIC Front Image
              DocumentUploadCard(
                title: 'Sri Lankan NIC (Front Side)',
                subtitle: 'Photo of the front side showing your full name, photo, and NIC number.',
                documentType: 'nic_front',
                isRequired: true,
                currentDocument: _nicFront,
                onDocumentChanged: (doc) {
                  setState(() {
                    _nicFront = doc;
                  });
                  _saveCurrentState();
                },
              ),

              // 2. NIC Back Image
              DocumentUploadCard(
                title: 'Sri Lankan NIC (Back Side)',
                subtitle: 'Photo of the back side showing barcode, signature, and issue date.',
                documentType: 'nic_back',
                isRequired: true,
                currentDocument: _nicBack,
                onDocumentChanged: (doc) {
                  setState(() {
                    _nicBack = doc;
                  });
                  _saveCurrentState();
                },
              ),

              // 3. Provider Selfie Photo
              DocumentUploadCard(
                title: 'Live Provider Selfie Portrait',
                subtitle: 'Clear, front-facing portrait of yourself without sunglasses or face masks.',
                documentType: 'selfie',
                isRequired: true,
                currentDocument: _selfie,
                onDocumentChanged: (doc) {
                  setState(() {
                    _selfie = doc;
                  });
                  _saveCurrentState();
                },
              ),

              const SizedBox(height: 8),

              // Security notice
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.verified_outlined, color: Colors.grey.shade700, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Simulated storage: In this demo, documents are previewed locally and are not saved on external cloud servers.',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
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
                          Text('Continue to Address', style: TextStyle(fontWeight: FontWeight.bold)),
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
    );
  }

  Widget _buildGuidelineBullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 12, color: Colors.grey.shade800, height: 1.3)),
          ),
        ],
      ),
    );
  }
}
