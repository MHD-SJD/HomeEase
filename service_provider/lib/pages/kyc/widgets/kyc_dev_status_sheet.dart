import 'package:flutter/material.dart';
import '../../../models/kyc_model.dart';
import '../../../services/kyc_service.dart';
import '../../../theme/app_colors.dart';
import '../../../routers/app_routes.dart';

class KycDevStatusSheet extends StatelessWidget {
  const KycDevStatusSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => const KycDevStatusSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kycService = KycService();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.bug_report_rounded, color: Colors.amber, size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Developer Demo Controls',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkForest,
                        ),
                      ),
                      Text(
                        'Simulate KYC Status States (Frontend Only)',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            ...KycStatus.values.map((st) {
              final isCurrent = kycService.status == st;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isCurrent ? st.color.withValues(alpha: 0.1) : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isCurrent ? st.color : Colors.grey.shade200,
                    width: isCurrent ? 1.5 : 1.0,
                  ),
                ),
                child: ListTile(
                  dense: true,
                  leading: Icon(st.icon, color: st.color),
                  title: Text(
                    st.label,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isCurrent ? st.color : AppColors.darkForest,
                    ),
                  ),
                  subtitle: Text(
                    _getDescriptionForStatus(st),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  trailing: isCurrent
                      ? const Icon(Icons.check_circle_rounded, color: Color(0xFF1C2541), size: 18)
                      : const Icon(Icons.chevron_right_rounded, size: 18, color: Colors.grey),
                  onTap: () {
                    kycService.setDevStatus(st);
                    Navigator.pop(context);
                    Navigator.pushNamed(context, AppRoutes.kycStatus);
                  },
                ),
              );
            }),

            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                kycService.reset();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('KYC data reset to default demo mock.')),
                );
              },
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: const Text('Reset KYC Data to Demo Defaults'),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getDescriptionForStatus(KycStatus status) {
    switch (status) {
      case KycStatus.notStarted:
        return 'No KYC documents submitted yet.';
      case KycStatus.draft:
        return 'Draft saved locally, can resume anytime.';
      case KycStatus.pendingReview:
        return 'Application submitted, waiting in queue.';
      case KycStatus.underReview:
        return 'Compliance team reviewing identity documents.';
      case KycStatus.actionRequired:
        return 'NIC rear photo blurry, resubmission requested.';
      case KycStatus.approved:
        return 'KYC verified badge active, full provider access.';
      case KycStatus.rejected:
        return 'Application failed verification requirements.';
    }
  }
}
