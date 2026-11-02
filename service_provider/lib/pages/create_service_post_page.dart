import 'package:flutter/material.dart';
import '../models/service_post_model.dart';
import '../services/service_post_service.dart';
import '../services/kyc_service.dart';
import '../theme/app_colors.dart';

class CreateServicePostPage extends StatefulWidget {
  final ServicePostModel? existingService;

  const CreateServicePostPage({super.key, this.existingService});

  @override
  State<CreateServicePostPage> createState() => _CreateServicePostPageState();
}

class _CreateServicePostPageState extends State<CreateServicePostPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController(text: '1 - 2 Hours');
  final _inclusionInputController = TextEditingController();

  late String _selectedCategory;
  String _pricingType = 'Starting At';
  int _warrantyMonths = 3;
  final List<String> _inclusions = [];
  final List<String> _sampleImages = [];
  bool _isSubmitting = false;

  final List<String> _categories = const [
    'Plumbing',
    'Electrical Repairs',
    'Air Conditioning',
    'Carpentry & Woodwork',
    'House Painting',
    'Masonry & Tile Repair',
    'Roof & Gutter Servicing',
    'Appliance Maintenance',
  ];

  @override
  void initState() {
    super.initState();
    final kycSelected = KycService().data.skills.selectedCategories;
    _selectedCategory = kycSelected.isNotEmpty && _categories.contains(kycSelected.first)
        ? kycSelected.first
        : _categories.first;

    if (widget.existingService != null) {
      final s = widget.existingService!;
      _titleController.text = s.title;
      _priceController.text = s.price.toStringAsFixed(0);
      _descriptionController.text = s.description;
      _durationController.text = s.estimatedDuration;
      _selectedCategory = _categories.contains(s.category) ? s.category : _categories.first;
      _pricingType = s.pricingType;
      _warrantyMonths = s.warrantyMonths;
      _inclusions.addAll(s.inclusions);
      _sampleImages.addAll(s.sampleImages);
    } else {
      // Default sample inclusions
      _inclusions.addAll([
        'Full initial diagnostic inspection',
        'Professional grade tooling & hardware',
        'Site cleanup after service completion',
      ]);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _inclusionInputController.dispose();
    super.dispose();
  }

  void _addInclusion() {
    final text = _inclusionInputController.text.trim();
    if (text.isNotEmpty) {
      setState(() {
        _inclusions.add(text);
        _inclusionInputController.clear();
      });
    }
  }

  void _removeInclusion(int index) {
    setState(() => _inclusions.removeAt(index));
  }

  void _addSampleImage() {
    setState(() {
      final id = DateTime.now().millisecondsSinceEpoch % 1000;
      _sampleImages.add('Portfolio_Work_$id.jpg');
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sample work photo added to listing!'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_inclusions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least 1 item to "What is included".'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final service = ServicePostModel(
      id: widget.existingService?.id ??
          'POST-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      title: _titleController.text.trim(),
      category: _selectedCategory,
      price: double.tryParse(_priceController.text) ?? 50.0,
      pricingType: _pricingType,
      estimatedDuration: _durationController.text.trim(),
      description: _descriptionController.text.trim(),
      inclusions: List.from(_inclusions),
      warrantyMonths: _warrantyMonths,
      isActive: widget.existingService?.isActive ?? true,
      sampleImages: List.from(_sampleImages),
      createdAt: widget.existingService?.createdAt,
    );

    bool success;
    if (widget.existingService != null) {
      success = await ServicePostService().updateService(service);
    } else {
      success = await ServicePostService().createService(service);
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existingService != null
                ? 'Service listing updated successfully!'
                : 'Service published! Customers can now view & book it.',
          ),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingService != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Service Listing' : 'Publish New Service'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppColors.headerGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.storefront_rounded, color: AppColors.lightMint, size: 26),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Customer Marketplace Gig',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Published services appear instantly on HomeEase customer discovery feed',
                            style: TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Basic Service Details
              _buildSectionCard(
                title: 'General Information',
                icon: Icons.info_outline_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Service Title *',
                        hintText: 'e.g., Inverter AC Deep Cleaning & Chemical Servicing',
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Please enter a service title';
                        if (val.trim().length < 8) return 'Title should be at least 8 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      decoration: InputDecoration(
                        labelText: 'Service Category *',
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: _categories.map((cat) {
                        return DropdownMenuItem(value: cat, child: Text(cat));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedCategory = val);
                      },
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Detailed Service Description *',
                        hintText: 'Explain the procedures you perform, equipment used, and quality standards...',
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Please write a description';
                        if (val.trim().length < 20) return 'Must be at least 20 characters';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Pricing & Duration Card
              _buildSectionCard(
                title: 'Pricing & Timelines',
                icon: Icons.payments_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _pricingType,
                            decoration: InputDecoration(
                              labelText: 'Pricing Model',
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'Starting At', child: Text('Starting At')),
                              DropdownMenuItem(value: 'Fixed', child: Text('Fixed Price')),
                              DropdownMenuItem(value: 'Hourly', child: Text('Hourly Rate')),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _pricingType = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _priceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Price (\$)',
                              prefixText: '\$ ',
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) return 'Enter price';
                              if (double.tryParse(val) == null) return 'Invalid amount';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _durationController,
                            decoration: InputDecoration(
                              labelText: 'Typical Duration',
                              hintText: 'e.g., 2 - 3 Hours',
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: _warrantyMonths,
                            decoration: InputDecoration(
                              labelText: 'Warranty Period',
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            items: const [
                              DropdownMenuItem(value: 0, child: Text('No Warranty')),
                              DropdownMenuItem(value: 1, child: Text('1 Month')),
                              DropdownMenuItem(value: 3, child: Text('3 Months')),
                              DropdownMenuItem(value: 6, child: Text('6 Months')),
                              DropdownMenuItem(value: 12, child: Text('1 Year')),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _warrantyMonths = val);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Inclusions ("What is Included") Card
              _buildSectionCard(
                title: 'What Is Included in Service',
                icon: Icons.checklist_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _inclusionInputController,
                            decoration: InputDecoration(
                              hintText: 'e.g., Chemical wash, Gas pressure test...',
                              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onSubmitted: (_) => _addInclusion(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add'),
                          onPressed: _addInclusion,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_inclusions.isNotEmpty)
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _inclusions.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.lightMint.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.softSage.withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _inclusions[index],
                                    style: const TextStyle(fontSize: 13, color: AppColors.darkForest),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 16, color: Colors.grey),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _removeInclusion(index),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    else
                      Text(
                        'Add 2-4 items so homeowners know exactly what you provide.',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Portfolio / Sample Work Photos Card
              _buildSectionCard(
                title: 'Portfolio & Work Photos',
                icon: Icons.photo_library_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_sampleImages.isNotEmpty)
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: List.generate(_sampleImages.length, (index) {
                          return Stack(
                            alignment: Alignment.topRight,
                            children: [
                              Container(
                                width: 90,
                                height: 75,
                                decoration: BoxDecoration(
                                  color: AppColors.lightMint,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.softSage),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.image, color: AppColors.primaryGreen, size: 28),
                                    const SizedBox(height: 2),
                                    Text(
                                      _sampleImages[index],
                                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _sampleImages.removeAt(index)),
                                child: Container(
                                  margin: const EdgeInsets.all(2),
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close, size: 12, color: Colors.white),
                                ),
                              ),
                            ],
                          );
                        }),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                          'Upload quality photos of your past installations or repairs to increase booking trust.',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        side: const BorderSide(color: AppColors.primaryGreen),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                      label: const Text('Add Service Evidence Photo'),
                      onPressed: _addSampleImage,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Publish CTA
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.publish_rounded),
                  label: Text(
                    _isSubmitting
                        ? 'Publishing Service...'
                        : (isEditing ? 'Save Changes' : 'Publish Service to Marketplace'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  onPressed: _isSubmitting ? null : _handleSubmit,
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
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
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkForest,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          child,
        ],
      ),
    );
  }
}
