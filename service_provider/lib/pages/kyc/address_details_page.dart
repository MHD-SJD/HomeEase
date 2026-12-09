import 'package:flutter/material.dart';
import '../../models/kyc_model.dart';
import '../../services/kyc_service.dart';
import '../../theme/app_colors.dart';
import '../../routers/app_routes.dart';
import 'widgets/kyc_step_indicator.dart';
import 'widgets/document_upload_card.dart';
import 'widgets/kyc_dev_status_sheet.dart';

class AddressDetailsPage extends StatefulWidget {
  const AddressDetailsPage({super.key});

  @override
  State<AddressDetailsPage> createState() => _AddressDetailsPageState();
}

class _AddressDetailsPageState extends State<AddressDetailsPage> {
  final _formKey = GlobalKey<FormState>();
  final _kycService = KycService();

  late TextEditingController _permLine1Controller;
  late TextEditingController _permLine2Controller;
  late TextEditingController _currLine1Controller;
  late TextEditingController _currLine2Controller;
  late TextEditingController _cityController;
  late TextEditingController _postalCodeController;
  late TextEditingController _newAreaController;

  bool _sameAsPermanent = true;
  String _selectedProvince = 'Western Province';
  String _selectedDistrict = 'Colombo';
  KycDocument? _addressProofDoc;
  List<String> _coverageAreas = [];

  static const List<String> _sriLankaProvinces = [
    'Western Province',
    'Central Province',
    'Southern Province',
    'Northern Province',
    'Eastern Province',
    'North Western Province',
    'North Central Province',
    'Uva Province',
    'Sabaragamuwa Province',
  ];

  static const Map<String, List<String>> _districtsByProvince = {
    'Western Province': ['Colombo', 'Gampaha', 'Kalutara'],
    'Central Province': ['Kandy', 'Matale', 'Nuwara Eliya'],
    'Southern Province': ['Galle', 'Matara', 'Hambantota'],
    'Northern Province': ['Jaffna', 'Kilinochchi', 'Mannar', 'Vavuniya', 'Mullaitivu'],
    'Eastern Province': ['Batticaloa', 'Ampara', 'Trincomalee'],
    'North Western Province': ['Kurunegala', 'Puttalam'],
    'North Central Province': ['Anuradhapura', 'Polonnaruwa'],
    'Uva Province': ['Badulla', 'Monaragala'],
    'Sabaragamuwa Province': ['Ratnapura', 'Kegalle'],
  };

  static const List<String> _defaultSuggestedAreas = [
    'Colombo 1-15',
    'Dehiwala-Mount Lavinia',
    'Sri Jayawardenepura Kotte',
    'Maharagama',
    'Nugegoda',
    'Moratuwa',
    'Negombo',
    'Gampaha City',
    'Kandy Town',
    'All District Zones',
  ];

  @override
  void initState() {
    super.initState();
    final address = _kycService.data.address;
    _permLine1Controller = TextEditingController(text: address.permanentAddressLine1);
    _permLine2Controller = TextEditingController(text: address.permanentAddressLine2);
    _currLine1Controller = TextEditingController(text: address.currentAddressLine1);
    _currLine2Controller = TextEditingController(text: address.currentAddressLine2);
    _cityController = TextEditingController(text: address.city);
    _postalCodeController = TextEditingController(text: address.postalCode);
    _newAreaController = TextEditingController();

    _sameAsPermanent = address.sameAsPermanent;
    _selectedProvince = address.province.isNotEmpty ? address.province : 'Western Province';
    _selectedDistrict = address.district.isNotEmpty ? address.district : 'Colombo';
    _addressProofDoc = address.addressProofDoc;
    _coverageAreas = List.from(address.coverageAreas);
  }

  @override
  void dispose() {
    _permLine1Controller.dispose();
    _permLine2Controller.dispose();
    _currLine1Controller.dispose();
    _currLine2Controller.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    _newAreaController.dispose();
    super.dispose();
  }

  void _saveCurrentState() {
    _kycService.updateAddress(
      AddressDetails(
        permanentAddressLine1: _permLine1Controller.text.trim(),
        permanentAddressLine2: _permLine2Controller.text.trim(),
        currentAddressLine1: _sameAsPermanent ? _permLine1Controller.text.trim() : _currLine1Controller.text.trim(),
        currentAddressLine2: _sameAsPermanent ? _permLine2Controller.text.trim() : _currLine2Controller.text.trim(),
        sameAsPermanent: _sameAsPermanent,
        province: _selectedProvince,
        district: _selectedDistrict,
        city: _cityController.text.trim(),
        postalCode: _postalCodeController.text.trim(),
        addressProofDoc: _addressProofDoc,
        coverageAreas: _coverageAreas,
      ),
    );
  }

  void _handleContinue() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_coverageAreas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one service coverage area.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    _saveCurrentState();
    _kycService.setCurrentStep(4);
    Navigator.pushNamed(context, AppRoutes.kycSkills);
  }

  void _handleSaveDraft() {
    _saveCurrentState();
    _kycService.saveDraft(3);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Address details draft saved.'),
        backgroundColor: AppColors.primaryGreen,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _addCustomArea() {
    final text = _newAreaController.text.trim();
    if (text.isNotEmpty && !_coverageAreas.contains(text)) {
      setState(() {
        _coverageAreas.add(text);
        _newAreaController.clear();
      });
      _saveCurrentState();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final availableDistricts = _districtsByProvince[_selectedProvince] ?? ['Colombo'];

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
                const KycStepIndicator(currentStep: 3),
                const SizedBox(height: 20),

                // Title
                Text(
                  'Address & Coverage',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter your residential address and define the localities where you can deliver on-site services.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                ),
                const SizedBox(height: 20),

                // Permanent Address Header
                const Text(
                  'Permanent Address (As in NIC/Utility Bill)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                ),
                const SizedBox(height: 10),

                TextFormField(
                  controller: _permLine1Controller,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _saveCurrentState(),
                  decoration: const InputDecoration(
                    labelText: 'Address Line 1 *',
                    hintText: 'House No, Street Name',
                    prefixIcon: Icon(Icons.home_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Address line 1 is required' : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _permLine2Controller,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _saveCurrentState(),
                  decoration: const InputDecoration(
                    labelText: 'Address Line 2 (Optional)',
                    hintText: 'Apartment, Suite, Landmark',
                    prefixIcon: Icon(Icons.location_city_outlined),
                  ),
                ),
                const SizedBox(height: 16),

                // Province Dropdown
                DropdownButtonFormField<String>(
                  initialValue: _sriLankaProvinces.contains(_selectedProvince) ? _selectedProvince : _sriLankaProvinces.first,
                  decoration: const InputDecoration(
                    labelText: 'Province *',
                    prefixIcon: Icon(Icons.map_outlined),
                  ),
                  items: _sriLankaProvinces.map((prov) {
                    return DropdownMenuItem(value: prov, child: Text(prov));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedProvince = val;
                        final newDistricts = _districtsByProvince[val] ?? ['Colombo'];
                        if (!newDistricts.contains(_selectedDistrict)) {
                          _selectedDistrict = newDistricts.first;
                        }
                      });
                      _saveCurrentState();
                    }
                  },
                ),
                const SizedBox(height: 16),

                // District Dropdown
                DropdownButtonFormField<String>(
                  key: ValueKey('district_$_selectedProvince'),
                  initialValue: availableDistricts.contains(_selectedDistrict) ? _selectedDistrict : availableDistricts.first,
                  decoration: const InputDecoration(
                    labelText: 'District *',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  items: availableDistricts.map((dist) {
                    return DropdownMenuItem(value: dist, child: Text(dist));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedDistrict = val;
                      });
                      _saveCurrentState();
                    }
                  },
                ),
                const SizedBox(height: 16),

                // City and Postal Code
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _cityController,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => _saveCurrentState(),
                        decoration: const InputDecoration(
                          labelText: 'City / Town *',
                          hintText: 'e.g. Maharagama',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'City is required' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _postalCodeController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => _saveCurrentState(),
                        decoration: const InputDecoration(
                          labelText: 'Postal Code',
                          hintText: '10280',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Same as permanent checkbox
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _sameAsPermanent,
                  activeColor: AppColors.primaryGreen,
                  title: const Text(
                    'Current address is the same as permanent address',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  onChanged: (val) {
                    setState(() {
                      _sameAsPermanent = val ?? true;
                    });
                    _saveCurrentState();
                  },
                ),

                if (!_sameAsPermanent) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Current Operating Address',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _currLine1Controller,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _saveCurrentState(),
                    decoration: const InputDecoration(
                      labelText: 'Current Address Line 1 *',
                      hintText: 'Street / Building name',
                      prefixIcon: Icon(Icons.business_outlined),
                    ),
                    validator: (v) {
                      if (!_sameAsPermanent && (v == null || v.trim().isEmpty)) {
                        return 'Current address line 1 is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _currLine2Controller,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _saveCurrentState(),
                    decoration: const InputDecoration(
                      labelText: 'Current Address Line 2',
                      hintText: 'Area / Landmark',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                ],

                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),

                // Optional Address Proof Document
                DocumentUploadCard(
                  title: 'Address Proof (Optional)',
                  subtitle: 'Utility bill, Grama Niladhari certificate, or tenancy agreement issued within 3 months.',
                  documentType: 'address_proof',
                  isRequired: false,
                  currentDocument: _addressProofDoc,
                  onDocumentChanged: (doc) {
                    setState(() {
                      _addressProofDoc = doc;
                    });
                    _saveCurrentState();
                  },
                ),

                const SizedBox(height: 12),

                // Service Coverage Areas
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Service Coverage Localities *',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                    ),
                    Text(
                      '${_coverageAreas.length} selected',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Select the regions where you can travel to fulfill home service requests without delay.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 12),

                // Suggested chips
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _defaultSuggestedAreas.map((area) {
                    final isSelected = _coverageAreas.contains(area);
                    return FilterChip(
                      label: Text(area),
                      selected: isSelected,
                      selectedColor: AppColors.lightMint,
                      checkmarkColor: AppColors.primaryGreen,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? AppColors.primaryGreen : AppColors.darkForest,
                      ),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _coverageAreas.add(area);
                          } else {
                            _coverageAreas.remove(area);
                          }
                        });
                        _saveCurrentState();
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // Add Custom Area field
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newAreaController,
                        decoration: const InputDecoration(
                          hintText: 'Add custom town or area...',
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _addCustomArea(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _addCustomArea,
                      child: const Text('Add'),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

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
                            Text('Continue to Skills', style: TextStyle(fontWeight: FontWeight.bold)),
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
