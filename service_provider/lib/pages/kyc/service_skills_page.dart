import 'package:flutter/material.dart';
import '../../models/kyc_model.dart';
import '../../services/kyc_service.dart';
import '../../theme/app_colors.dart';
import '../../routers/app_routes.dart';
import 'widgets/kyc_step_indicator.dart';
import 'widgets/document_upload_card.dart';
import 'widgets/kyc_dev_status_sheet.dart';

class ServiceSkillsPage extends StatefulWidget {
  const ServiceSkillsPage({super.key});

  @override
  State<ServiceSkillsPage> createState() => _ServiceSkillsPageState();
}

class _ServiceSkillsPageState extends State<ServiceSkillsPage> {
  final _formKey = GlobalKey<FormState>();
  final _kycService = KycService();

  late TextEditingController _bioController;
  late TextEditingController _businessNameController;
  late TextEditingController _newSpecController;

  List<String> _selectedCategories = [];
  String _yearsOfExperience = '3-5 years';
  List<String> _specializations = [];
  List<KycDocument> _certificateDocs = [];
  List<KycDocument> _portfolioDocs = [];
  List<String> _availableDays = [];
  String _workingHours = '8:00 AM - 6:00 PM';

  static const List<Map<String, dynamic>> _allCategories = [
    {'name': 'Plumbing', 'icon': Icons.plumbing_rounded, 'desc': 'Pipes, taps & sanitary ware'},
    {'name': 'Electrical Repairs', 'icon': Icons.electrical_services_rounded, 'desc': 'Wiring, switches & breakers'},
    {'name': 'Home Cleaning', 'icon': Icons.cleaning_services_rounded, 'desc': 'Deep clean & sanitation'},
    {'name': 'AC Repair', 'icon': Icons.ac_unit_rounded, 'desc': 'Inverter & HVAC service'},
    {'name': 'Carpentry', 'icon': Icons.handyman_rounded, 'desc': 'Woodwork & furniture'},
    {'name': 'Painting', 'icon': Icons.format_paint_rounded, 'desc': 'Interior & exterior painting'},
    {'name': 'Appliance Repair', 'icon': Icons.kitchen_rounded, 'desc': 'Fridges, washers & ovens'},
    {'name': 'Gardening', 'icon': Icons.yard_rounded, 'desc': 'Lawn & landscaping'},
    {'name': 'Masonry & Roofing', 'icon': Icons.roofing_rounded, 'desc': 'Tile, brick & roof maintenance'},
    {'name': 'Pest Control', 'icon': Icons.pest_control_rounded, 'desc': 'Termite & pest prevention'},
    {'name': 'Curtain & Blinds Installation', 'icon': Icons.curtains_rounded, 'desc': 'Window drapes, blinds & tracks'},
    {'name': 'Glass & Aluminium Repairs', 'icon': Icons.window_rounded, 'desc': 'Windows, doors & glass fittings'},
    {'name': 'Water Pump Repair', 'icon': Icons.water_damage_rounded, 'desc': 'Pressure pumps & motor servicing'},
    {'name': 'Roof Gutter Cleaning', 'icon': Icons.water_drop_rounded, 'desc': 'Rain gutter clearing & repair'},
    {'name': 'Septic Tank Services', 'icon': Icons.sanitizer_rounded, 'desc': 'Gully bowser & waste drainage'},
    {'name': 'Laundry & Ironing', 'icon': Icons.local_laundry_service_rounded, 'desc': 'Washing, folding & steam press'},
    {'name': 'Mattress Cleaning', 'icon': Icons.bed_rounded, 'desc': 'Deep steam & allergen removal'},
    {'name': 'Water Filter Installation & Maintenance', 'icon': Icons.filter_alt_rounded, 'desc': 'RO filters, cartridges & UV units'},
    {'name': 'Smart Home Installation', 'icon': Icons.home_max_rounded, 'desc': 'CCTV, smart locks & automation'},
    {'name': 'House Disinfection Services', 'icon': Icons.health_and_safety_rounded, 'desc': 'Sanitization & germ control'},
  ];

  static const List<String> _experienceOptions = [
    'Less than 1 year',
    '1-2 years',
    '3-5 years',
    '5-10 years',
    '10+ years',
  ];

  static const List<String> _suggestedSpecs = [
    'Emergency 24/7 Calls',
    'Pipe Fitting & Leak Repair',
    'Water Pump Installation',
    'Bathroom Fittings',
    'Circuit Breakers & Wiring',
    'Inverter AC Servicing',
    'Commercial Grade Works',
  ];

  static const List<String> _daysOfWeek = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    final skills = _kycService.data.skills;
    _bioController = TextEditingController(text: skills.bio);
    _businessNameController = TextEditingController(text: skills.businessName);
    _newSpecController = TextEditingController();

    _selectedCategories = List.from(skills.selectedCategories);
    _yearsOfExperience = skills.yearsOfExperience;
    if (!_experienceOptions.contains(_yearsOfExperience)) {
      _yearsOfExperience = _experienceOptions.firstWhere(
        (o) => o.replaceAll(' ', '') == _yearsOfExperience.replaceAll(' ', ''),
        orElse: () => _experienceOptions[2],
      );
    }
    _specializations = List.from(skills.specializations);
    _certificateDocs = List.from(skills.certificateDocs);
    _portfolioDocs = List.from(skills.portfolioDocs);
    _availableDays = List.from(skills.availableDays);
    _workingHours = skills.workingHours;
  }

  @override
  void dispose() {
    _bioController.dispose();
    _businessNameController.dispose();
    _newSpecController.dispose();
    super.dispose();
  }

  void _saveCurrentState() {
    _kycService.updateSkills(
      ServiceSkillsDetails(
        selectedCategories: _selectedCategories,
        yearsOfExperience: _yearsOfExperience,
        specializations: _specializations,
        bio: _bioController.text.trim(),
        businessName: _businessNameController.text.trim(),
        certificateDocs: _certificateDocs,
        portfolioDocs: _portfolioDocs,
        availableDays: _availableDays,
        workingHours: _workingHours,
      ),
    );
  }

  void _handleContinue() {
    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one primary service category.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    _saveCurrentState();
    _kycService.setCurrentStep(5);
    Navigator.pushNamed(context, AppRoutes.kycBank);
  }

  void _handleSaveDraft() {
    _saveCurrentState();
    _kycService.saveDraft(4);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Service skills draft saved.'),
        backgroundColor: AppColors.primaryGreen,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _addCustomSpecialization() {
    final text = _newSpecController.text.trim();
    if (text.isNotEmpty && !_specializations.contains(text)) {
      setState(() {
        _specializations.add(text);
        _newSpecController.clear();
      });
      _saveCurrentState();
    }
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
                const KycStepIndicator(currentStep: 4),
                const SizedBox(height: 20),

                // Title
                Text(
                  'Services & Qualifications',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Select your trade specializations, work experience, and optional certifications to attract verified customers.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                ),
                const SizedBox(height: 20),

                // Service Categories Multi-select Grid
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Primary Service Categories *',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                    ),
                    Text(
                      '${_selectedCategories.length} selected',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _allCategories.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.38,
                  ),
                  itemBuilder: (context, index) {
                    final cat = _allCategories[index];
                    final name = cat['name'] as String;
                    final icon = cat['icon'] as IconData;
                    final desc = cat['desc'] as String;
                    final isSelected = _selectedCategories.contains(name);

                    return InkWell(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedCategories.remove(name);
                          } else {
                            _selectedCategories.add(name);
                          }
                        });
                        _saveCurrentState();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.lightMint.withValues(alpha: 0.6) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppColors.primaryGreen : Colors.grey.shade200,
                            width: isSelected ? 1.8 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Icon(
                                  icon,
                                  color: isSelected ? AppColors.primaryGreen : Colors.grey.shade700,
                                  size: 22,
                                ),
                                if (isSelected)
                                  const Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen, size: 18),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                color: isSelected ? AppColors.darkForest : Colors.grey.shade800,
                                height: 1.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              desc,
                              style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 20),

                // Years of Experience
                const Text(
                  'Years of Practical Experience *',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _experienceOptions.contains(_yearsOfExperience) ? _yearsOfExperience : _experienceOptions[2],
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.history_edu_rounded),
                  ),
                  items: _experienceOptions.map((exp) {
                    return DropdownMenuItem(value: exp, child: Text(exp));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _yearsOfExperience = val;
                      });
                      _saveCurrentState();
                    }
                  },
                ),
                const SizedBox(height: 20),

                // Skills & Specializations
                const Text(
                  'Specialized Skills & Capabilities',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _suggestedSpecs.map((spec) {
                    final isSelected = _specializations.contains(spec);
                    return FilterChip(
                      label: Text(spec),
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
                            _specializations.add(spec);
                          } else {
                            _specializations.remove(spec);
                          }
                        });
                        _saveCurrentState();
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),

                // Add Custom Specialization
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newSpecController,
                        decoration: const InputDecoration(
                          hintText: 'Add specialized skill...',
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _addCustomSpecialization(),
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
                      onPressed: _addCustomSpecialization,
                      child: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Professional Bio
                TextFormField(
                  controller: _bioController,
                  maxLines: 3,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _saveCurrentState(),
                  decoration: const InputDecoration(
                    labelText: 'Professional Bio & Description *',
                    hintText: 'Describe your service experience, quality guarantee, and work background...',
                    alignLabelWithHint: true,
                    helperText: 'Minimum 20 characters',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Please provide a brief professional bio';
                    }
                    if (v.trim().length < 20) {
                      return 'Bio must be at least 20 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Optional Business Name
                TextFormField(
                  controller: _businessNameController,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _saveCurrentState(),
                  decoration: const InputDecoration(
                    labelText: 'Business / Company Name (Optional)',
                    hintText: 'e.g. QuickFix Plumbing Services',
                    prefixIcon: Icon(Icons.store_outlined),
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),

                // Professional Certificates Upload
                const Text(
                  'Certificates & Qualifications (Optional)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                ),
                const SizedBox(height: 4),
                Text(
                  'Upload NVQ level 3/4, City & Guilds, or vocational institute certifications to receive higher client ratings.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 12),

                DocumentUploadCard(
                  title: 'Vocational / Trade Certificate',
                  subtitle: 'NVQ certification or vocational training certificate (JPG or PDF).',
                  documentType: 'certificate',
                  isRequired: false,
                  currentDocument: _certificateDocs.isNotEmpty ? _certificateDocs.first : null,
                  onDocumentChanged: (doc) {
                    setState(() {
                      _certificateDocs = doc != null ? [doc] : [];
                    });
                    _saveCurrentState();
                  },
                ),

                // Work Portfolio Document Upload
                DocumentUploadCard(
                  title: 'Previous Work / Portfolio Proof',
                  subtitle: 'Photo of completed plumbing, electrical, or repair work for customer review.',
                  documentType: 'portfolio',
                  isRequired: false,
                  currentDocument: _portfolioDocs.isNotEmpty ? _portfolioDocs.first : null,
                  onDocumentChanged: (doc) {
                    setState(() {
                      _portfolioDocs = doc != null ? [doc] : [];
                    });
                    _saveCurrentState();
                  },
                ),

                const SizedBox(height: 16),

                // Working Days & Availability
                const Text(
                  'Available Working Days',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkForest),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _daysOfWeek.map((day) {
                    final isSelected = _availableDays.contains(day);
                    return FilterChip(
                      label: Text(day.substring(0, 3)),
                      selected: isSelected,
                      selectedColor: AppColors.lightMint,
                      checkmarkColor: AppColors.primaryGreen,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _availableDays.add(day);
                          } else {
                            _availableDays.remove(day);
                          }
                        });
                        _saveCurrentState();
                      },
                    );
                  }).toList(),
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
                            Text('Continue to Banking', style: TextStyle(fontWeight: FontWeight.bold)),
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
