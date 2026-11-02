import 'package:flutter/material.dart';
import '../../models/kyc_model.dart';
import '../../services/kyc_service.dart';
import '../../theme/app_colors.dart';
import '../../routers/app_routes.dart';
import 'widgets/kyc_dev_status_sheet.dart';

class KycStatusPage extends StatefulWidget {
  const KycStatusPage({super.key});

  @override
  State<KycStatusPage> createState() => _KycStatusPageState();
}

class _KycStatusPageState extends State<KycStatusPage> {
  final _kycService = KycService();

  @override
  void initState() {
    super.initState();
    _kycService.addListener(_onServiceChange);
  }

  @override
  void dispose() {
    _kycService.removeListener(_onServiceChange);
    super.dispose();
  }

  void _onServiceChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = _kycService.data;
    final status = data.status;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F7),
      appBar: AppBar(
        title: const Text('Verification Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.darkForest),
          onPressed: () {
            Navigator.pushReplacementNamed(context, AppRoutes.home);
          },
        ),
        actions: [
          TextButton.icon(
            onPressed: () => KycDevStatusSheet.show(context),
            icon: const Icon(Icons.tune_rounded, size: 16, color: AppColors.primaryGreen),
            label: const Text(
              'Switch Status',
              style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Hero Status Card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: status.color.withValues(alpha: 0.3), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: status.color.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: status.color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(status.icon, size: 48, color: status.color),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: status.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status.label.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: status.color,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _getTitleForStatus(status),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkForest,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getSubtitleForStatus(status),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Action required / review comments card (if present)
              if (status == KycStatus.actionRequired && data.actionRequiredReason != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 22),
                          const SizedBox(width: 8),
                          Text(
                            'Action Required by Compliance',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red.shade900),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        data.actionRequiredReason!,
                        style: TextStyle(fontSize: 12, color: Colors.red.shade900, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              if (status == KycStatus.rejected && data.reviewComments != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.cancel_outlined, color: Colors.red.shade700, size: 22),
                          const SizedBox(width: 8),
                          Text(
                            'Rejection Reason',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red.shade900),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        data.reviewComments!,
                        style: TextStyle(fontSize: 12, color: Colors.red.shade900, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Application details card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Application Summary',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                    ),
                    const Divider(),
                    _buildInfoRow('Application Reference', data.applicationId),
                    _buildInfoRow('Provider Name', data.personal.fullName),
                    _buildInfoRow('NIC Number', data.personal.nicNumber),
                    _buildInfoRow(
                      'Submission Date',
                      data.submittedAt != null
                          ? '${data.submittedAt!.year}-${data.submittedAt!.month.toString().padLeft(2, '0')}-${data.submittedAt!.day.toString().padLeft(2, '0')} (${data.submittedAt!.hour}:${data.submittedAt!.minute.toString().padLeft(2, '0')})'
                          : 'Not submitted yet',
                    ),
                    _buildInfoRow(
                      'Estimated Review Time',
                      status == KycStatus.approved
                          ? 'Completed'
                          : status == KycStatus.rejected
                              ? 'Concluded'
                              : 'Within 24 - 48 Hours',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Contextual Action Buttons based on state
              _buildActionButtons(context, status),

              const SizedBox(height: 24),

              // Developer Quick Switcher Section
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.developer_mode_rounded, color: Colors.amber.shade800, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Developer Quick Status Preview',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap any chip below to simulate that specific KYC approval lifecycle state:',
                      style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: KycStatus.values.map((st) {
                        final isSel = st == status;
                        return ChoiceChip(
                          label: Text(st.label, style: TextStyle(fontSize: 11, color: isSel ? Colors.white : AppColors.darkForest)),
                          selected: isSel,
                          selectedColor: st.color,
                          onSelected: (_) {
                            _kycService.setDevStatus(st);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, KycStatus status) {
    switch (status) {
      case KycStatus.notStarted:
        return ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            Navigator.pushNamed(context, AppRoutes.kycIntro);
          },
          child: const Text('Start KYC Application', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        );

      case KycStatus.draft:
        return Column(
          children: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pushNamed(context, AppRoutes.kycPersonal);
              },
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.edit_note_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('Continue Draft Application', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pushReplacementNamed(context, AppRoutes.home),
              child: const Text('Back to Home Dashboard'),
            ),
          ],
        );

      case KycStatus.actionRequired:
        return Column(
          children: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                // Navigate straight to Step 2: Identity Documents
                Navigator.pushNamed(context, AppRoutes.kycDocuments);
              },
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.upload_file_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('Update Documents & Resubmit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pushReplacementNamed(context, AppRoutes.home),
              child: const Text('Back to Home Dashboard'),
            ),
          ],
        );

      case KycStatus.approved:
        return Column(
          children: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pushReplacementNamed(context, AppRoutes.home);
              },
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.dashboard_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('Go to Provider Dashboard (Verified)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pushNamed(context, AppRoutes.kycProfile);
              },
              icon: const Icon(Icons.person_pin_rounded, size: 18),
              label: const Text('View Verified Profile Details', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );

      case KycStatus.rejected:
        return Column(
          children: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                _kycService.reset();
                Navigator.pushNamed(context, AppRoutes.kycPersonal);
              },
              child: const Text('Submit New Application', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pushReplacementNamed(context, AppRoutes.home),
              child: const Text('Back to Home Dashboard'),
            ),
          ],
        );

      case KycStatus.pendingReview:
      case KycStatus.underReview:
        return Column(
          children: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pushReplacementNamed(context, AppRoutes.home);
              },
              child: const Text('Go to Provider Dashboard (Pending)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pushNamed(context, AppRoutes.kycProfile);
              },
              icon: const Icon(Icons.person_outline_rounded, size: 18),
              label: const Text('View Submitted Profile Details'),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                _kycService.approveDemo();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Simulated KYC Approval activated [Frontend Demo Control].'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text('Simulate Admin Approval [Demo]', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Checking latest verification status... Application is in queue.')),
                );
              },
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh Status'),
            ),
          ],
        );
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkForest),
            ),
          ),
        ],
      ),
    );
  }

  String _getTitleForStatus(KycStatus status) {
    switch (status) {
      case KycStatus.notStarted:
        return 'KYC Verification Not Started';
      case KycStatus.draft:
        return 'KYC Application Saved as Draft';
      case KycStatus.pendingReview:
        return 'Application Under Initial Review';
      case KycStatus.underReview:
        return 'Compliance Review In Progress';
      case KycStatus.actionRequired:
        return 'Document Re-upload Required';
      case KycStatus.approved:
        return 'Congratulations! You Are Verified';
      case KycStatus.rejected:
        return 'KYC Verification Unsuccessful';
    }
  }

  String _getSubtitleForStatus(KycStatus status) {
    switch (status) {
      case KycStatus.notStarted:
        return 'Please complete identity verification to start receiving customer service requests.';
      case KycStatus.draft:
        return 'You have partially completed your onboarding application. Continue whenever you are ready.';
      case KycStatus.pendingReview:
        return 'Your documents were submitted successfully and are queued for verification by our operations team.';
      case KycStatus.underReview:
        return 'Our compliance officer is actively verifying your NIC and trade qualifications.';
      case KycStatus.actionRequired:
        return 'One or more of your documents could not be validated. Please see reviewer feedback below.';
      case KycStatus.approved:
        return 'Your provider profile now displays the official verified badge and is eligible for all client bookings.';
      case KycStatus.rejected:
        return 'Unfortunately, we could not authenticate your details. Please contact support or re-apply.';
    }
  }
}
