import 'package:flutter/material.dart';
import '../../services/kyc_service.dart';
import '../../theme/app_colors.dart';
import '../../routers/app_routes.dart';

class MyPersonalDetailsPage extends StatefulWidget {
  final bool showAppBar;
  const MyPersonalDetailsPage({super.key, this.showAppBar = true});

  @override
  State<MyPersonalDetailsPage> createState() => _MyPersonalDetailsPageState();
}

class _MyPersonalDetailsPageState extends State<MyPersonalDetailsPage> {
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
    final data = _kycService.data;
    final personal = data.personal;
    final address = data.address;
    final skills = data.skills;
    final bank = data.bank;

    final bodyContent = SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Personal & Contact Details Card
          _buildInfoSectionCard(
            title: 'Personal & Contact Details',
            icon: Icons.person_outline_rounded,
            onEdit: () => Navigator.pushNamed(context, AppRoutes.kycPersonal),
            children: [
              _buildDetailTile('Legal Full Name', personal.fullName),
              _buildDetailTile(
                'Date of Birth',
                personal.dateOfBirth != null
                    ? '${personal.dateOfBirth!.year}-${personal.dateOfBirth!.month.toString().padLeft(2, '0')}-${personal.dateOfBirth!.day.toString().padLeft(2, '0')}'
                    : 'Not Entered',
              ),
              _buildDetailTile('Sri Lankan NIC', personal.maskedNicNumber, isSecure: true),
              _buildDetailTile('Contact Phone', personal.contactNumber),
              _buildDetailTile('Email Address', personal.email),
              _buildDetailTile(
                'Identity Documents',
                data.documents.isValid
                    ? '3 of 3 Uploaded (NIC Front, Back, Selfie)'
                    : 'Incomplete documents',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. Address & Service Coverage Card
          _buildInfoSectionCard(
            title: 'Address & Service Coverage',
            icon: Icons.location_on_outlined,
            onEdit: () => Navigator.pushNamed(context, AppRoutes.kycAddress),
            children: [
              _buildDetailTile(
                'Permanent Address',
                '${address.permanentAddressLine1}${address.permanentAddressLine2.isNotEmpty ? ', ${address.permanentAddressLine2}' : ''}',
              ),
              _buildDetailTile(
                'Town & Postal Code',
                '${address.city}${address.postalCode.isNotEmpty ? ' (${address.postalCode})' : ''}',
              ),
              _buildDetailTile('District & Province', '${address.district}, ${address.province}'),
              const SizedBox(height: 8),
              const Text(
                'Operational Coverage Areas:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkForest),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: address.coverageAreas.map((area) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.lightMint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      area,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.deepEvergreen),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3. Trade Services & Skills Card
          _buildInfoSectionCard(
            title: 'Services & Trade Skills',
            icon: Icons.handyman_outlined,
            onEdit: () => Navigator.pushNamed(context, AppRoutes.kycSkills),
            children: [
              const Text(
                'Service Categories:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkForest),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: skills.selectedCategories.map((cat) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.lightMint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      cat,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.deepEvergreen),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              _buildDetailTile('Experience Level', skills.yearsOfExperience),
              if (skills.specializations.isNotEmpty)
                _buildDetailTile('Specializations', skills.specializations.join(', ')),
              _buildDetailTile('Professional Bio', skills.bio.isNotEmpty ? skills.bio : 'None provided'),
              _buildDetailTile(
                'Certifications',
                skills.certificateDocs.isNotEmpty
                    ? '${skills.certificateDocs.first.fileName} (Attached • Pending Compliance)'
                    : 'None uploaded',
              ),
              _buildDetailTile(
                'Available Schedule',
                '${skills.availableDays.join(', ')} • ${skills.workingHours}',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 4. Bank & Payout Details Card
          _buildInfoSectionCard(
            title: 'Bank & Payout Details',
            icon: Icons.account_balance_outlined,
            onEdit: () => Navigator.pushNamed(context, AppRoutes.kycBank),
            children: bank.isSkipped
                ? [
                    _buildDetailTile('Bank Account', 'Skipped during onboarding (Add before payout)'),
                  ]
                : [
                    _buildDetailTile('Account Holder', bank.accountHolderName),
                    _buildDetailTile('Bank Name', bank.bankName),
                    _buildDetailTile('Branch', bank.branchName),
                    _buildDetailTile('Account Number', bank.maskedAccountNumber, isSecure: true),
                  ],
          ),
          const SizedBox(height: 20),

          // Re-submit / Edit Full KYC
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.kycIntro);
            },
            icon: const Icon(Icons.edit_note_rounded, size: 20),
            label: const Text('Update / Re-submit Full KYC Information', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );

    if (!widget.showAppBar) {
      return bodyContent;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F7),
      appBar: AppBar(
        title: const Text('My Personal Details'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: bodyContent,
    );
  }

  Widget _buildInfoSectionCard({
    required String title,
    required IconData icon,
    required VoidCallback onEdit,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
              ),
              InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(4),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    'Edit',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailTile(String label, String value, {bool isSecure = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value.isNotEmpty ? value : 'Not provided',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkForest,
                    ),
                  ),
                ),
                if (isSecure) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.lock_rounded, size: 12, color: Colors.grey.shade500),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
