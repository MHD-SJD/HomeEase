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
  bool _showPersonal = false;
  bool _showAddress = false;
  bool _showSkills = false;
  bool _showBank = false;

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
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Compact Profile Summary Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE3EDE7)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.lightMint,
                  child: Text(
                    personal.fullName.trim().isNotEmpty
                        ? personal.fullName.trim()[0].toUpperCase()
                        : 'P',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        personal.fullName.trim().isNotEmpty
                            ? personal.fullName.trim()
                            : 'Service Provider',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkForest,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (personal.contactNumber.trim().isNotEmpty)
                            personal.contactNumber.trim(),
                          if (personal.email.trim().isNotEmpty)
                            personal.email.trim(),
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 1. Personal & Contact Details (Collapsible - View More)
          _buildCollapsibleSectionCard(
            title: 'Personal & Contact',
            subtitle: personal.contactNumber.trim().isNotEmpty
                ? '${personal.contactNumber} • ${data.documents.isValid ? 'ID Verified' : 'ID Pending'}'
                : 'Name, NIC, phone & identity documents',
            icon: Icons.person_outline_rounded,
            expanded: _showPersonal,
            onToggle: () => setState(() => _showPersonal = !_showPersonal),
            onEdit: () => Navigator.pushNamed(context, AppRoutes.kycPersonal),
            children: [
              _buildDetailTile('Legal Full Name', personal.fullName),
              _buildDetailTile(
                'Date of Birth',
                personal.dateOfBirth != null
                    ? '${personal.dateOfBirth!.year}-${personal.dateOfBirth!.month.toString().padLeft(2, '0')}-${personal.dateOfBirth!.day.toString().padLeft(2, '0')}'
                    : 'Not Entered',
              ),
              _buildDetailTile(
                'Sri Lankan NIC',
                personal.maskedNicNumber,
                isSecure: true,
              ),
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
          const SizedBox(height: 12),

          // 2. Address & Service Coverage (Collapsible - View More)
          _buildCollapsibleSectionCard(
            title: 'Address & Service Areas',
            subtitle: address.city.trim().isNotEmpty
                ? '${address.city}, ${address.district}'
                : 'Address & coverage areas',
            icon: Icons.location_on_outlined,
            expanded: _showAddress,
            onToggle: () => setState(() => _showAddress = !_showAddress),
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
              _buildDetailTile(
                'District & Province',
                '${address.district}, ${address.province}',
              ),
              if (address.coverageAreas.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Coverage Areas',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: address.coverageAreas.map((area) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightMint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        area,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepEvergreen,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // 3. Trade Services & Skills (Collapsible - View More)
          _buildCollapsibleSectionCard(
            title: 'Services & Skills',
            subtitle: skills.selectedCategories.isNotEmpty
                ? skills.selectedCategories.join(', ')
                : 'Categories, experience & schedule',
            icon: Icons.handyman_outlined,
            expanded: _showSkills,
            onToggle: () => setState(() => _showSkills = !_showSkills),
            onEdit: () => Navigator.pushNamed(context, AppRoutes.kycSkills),
            children: [
              if (skills.selectedCategories.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: skills.selectedCategories.map((cat) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightMint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        cat,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepEvergreen,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
              ],
              _buildDetailTile('Experience', skills.yearsOfExperience),
              if (skills.specializations.isNotEmpty)
                _buildDetailTile(
                  'Specializations',
                  skills.specializations.join(', '),
                ),
              _buildDetailTile(
                'Bio',
                skills.bio.isNotEmpty ? skills.bio : 'None provided',
              ),
              _buildDetailTile(
                'Certifications',
                skills.certificateDocs.isNotEmpty
                    ? '${skills.certificateDocs.first.fileName} (Attached)'
                    : 'None uploaded',
              ),
              _buildDetailTile(
                'Schedule',
                '${skills.availableDays.join(', ')} • ${skills.workingHours}',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4. Bank & Payout Details (Collapsible - View More)
          _buildCollapsibleSectionCard(
            title: 'Bank & Payout Details',
            subtitle: bank.isSkipped
                ? 'Not added yet'
                : '${bank.bankName} • ${bank.maskedAccountNumber}',
            icon: Icons.account_balance_outlined,
            expanded: _showBank,
            onToggle: () => setState(() => _showBank = !_showBank),
            onEdit: () => Navigator.pushNamed(context, AppRoutes.kycBank),
            children: bank.isSkipped
                ? [
                    _buildDetailTile(
                      'Bank Account',
                      'Not added yet (Add before payout)',
                    ),
                  ]
                : [
                    _buildDetailTile('Account Holder', bank.accountHolderName),
                    _buildDetailTile('Bank Name', bank.bankName),
                    _buildDetailTile('Branch', bank.branchName),
                    _buildDetailTile(
                      'Account Number',
                      bank.maskedAccountNumber,
                      isSecure: true,
                    ),
                  ],
          ),
          const SizedBox(height: 20),

          // Update Account Verification Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.kycIntro);
            },
            icon: const Icon(Icons.edit_note_rounded, size: 20),
            label: const Text(
              'Update Account Verification Details',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
            ),
          ),
          const SizedBox(height: 20),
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

  Widget _buildCollapsibleSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool expanded,
    required VoidCallback onToggle,
    required VoidCallback onEdit,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: expanded
              ? AppColors.primaryGreen.withValues(alpha: 0.35)
              : const Color(0xFFE3EDE7),
        ),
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
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.lightMint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 19, color: AppColors.primaryGreen),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkForest,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightMint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          expanded ? 'Show Less' : 'View More',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          expanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 15,
                          color: AppColors.primaryGreen,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1, color: Color(0xFFEAEFEA)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...children,
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onEdit,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: const Text(
                        'Edit Section',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
            width: 115,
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
                  Icon(
                    Icons.lock_rounded,
                    size: 12,
                    color: Colors.grey.shade500,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
