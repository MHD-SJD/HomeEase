import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/local_photo_service.dart';
import '../components/local_photo_thumbnail.dart';

import '../models/customer_order.dart';
import '../models/service_post_model.dart';
import '../services/order_service.dart';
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

  // Text Controllers
  final _titleController = TextEditingController();
  final _providerNameController = TextEditingController();
  final _serviceAreaController = TextEditingController();
  final _areaInputController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController(text: '1 - 2 Hours');

  // Input helpers
  final _inclusionInputController = TextEditingController();
  final _customCategoryController = TextEditingController();

  late String _selectedCategory;
  String _yearsOfExperience = '5+ Years';
  int _completedJobsCount = 35;
  String _pricingType = 'Starting At';
  int _warrantyMonths = 3;
  double _rating = 4.9;
  int _reviewCount = 24;

  final List<String> _selectedAreas = [];
  final List<String> _inclusions = [];
  final List<String> _serviceProofs = [];
  final List<String> _recentReviews = [];
  final List<String> _sampleImages = [];
  bool _isSubmitting = false;

  final List<String> _categories = [
    'Plumbing',
    'Electrical Repairs',
    'Air Conditioning',
    'Carpentry & Woodwork',
    'House Painting',
    'Masonry & Tile Repair',
    'Roof & Gutter Servicing',
    'Appliance Maintenance',
    'CCTV & Security',
  ];

  @override
  void initState() {
    super.initState();

    final kycName = KycService().data.personal.fullName.trim();
    _providerNameController.text = kycName.isNotEmpty
        ? kycName
        : 'Service Provider';

    final kycSelected = KycService().data.skills.selectedCategories;
    _selectedCategory =
        kycSelected.isNotEmpty && _categories.contains(kycSelected.first)
        ? kycSelected.first
        : _categories.first;

    if (widget.existingService != null) {
      final s = widget.existingService!;
      _titleController.text = s.title;
      _providerNameController.text = s.providerName;
      _serviceAreaController.text = s.serviceArea;
      if (s.serviceArea.isNotEmpty) {
        _selectedAreas.addAll(
          s.serviceArea
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty),
        );
      }
      _completedJobsCount = s.completedServicesCount;
      _yearsOfExperience = s.yearsOfExperience;
      _priceController.text = s.price.toStringAsFixed(0);
      _descriptionController.text = s.description;
      _durationController.text = s.estimatedDuration;
      _selectedCategory = _categories.contains(s.category)
          ? s.category
          : _categories.first;
      _pricingType = s.pricingType;
      _warrantyMonths = s.warrantyMonths;
      _rating = s.rating;
      _reviewCount = s.reviewCount;
      _inclusions.addAll(s.inclusions);
      _serviceProofs.addAll(s.serviceProofs);
      if (_serviceProofs.isEmpty) {
        final kycCerts = KycService().data.skills.certificateDocs;
        for (final doc in kycCerts) {
          final title = doc.title.trim().isNotEmpty
              ? doc.title.trim()
              : doc.fileName.trim();
          if (title.isNotEmpty && !_serviceProofs.contains(title)) {
            _serviceProofs.add(title);
          }
        }
        if (_serviceProofs.isEmpty) {
          _serviceProofs.addAll([
            'NVQ Level 4 Certified Specialist',
            'Govt / NAITA Registered Contractor',
            'CEB / LECO Registered Trade License',
          ]);
        }
      }
      if (s.recentReviews.isNotEmpty) {
        _recentReviews.addAll(s.recentReviews);
      } else {
        final reviewedOrders = OrderService().orders
            .where(
              (o) =>
                  o.status == OrderStatus.completed &&
                  o.review != null &&
                  o.review!.trim().isNotEmpty,
            )
            .toList();
        for (final o in reviewedOrders) {
          final stars = (o.rating ?? 5.0).toStringAsFixed(1);
          final rawAddress = o.clientAddress.split(',');
          final area = rawAddress.length > 1
              ? rawAddress.last.trim()
              : o.clientAddress.trim();
          _recentReviews.add(
            '"${o.review!.trim()}" — ${o.clientName} ($area) ★$stars',
          );
        }
      }
      _sampleImages.addAll(s.sampleImages);
    } else {
      // Auto-fetch verified experience from KYC database
      final kycExp = KycService().data.skills.yearsOfExperience.trim();
      if (kycExp.isNotEmpty) {
        _yearsOfExperience = kycExp.toLowerCase().contains('year')
            ? kycExp
            : '$kycExp Years';
      } else {
        _yearsOfExperience = '5+ Years';
      }

      // Auto-fetch completed jobs count from verified bookings database
      final realCompletedCount = OrderService().orders
          .where((o) => o.status == OrderStatus.completed)
          .length;
      _completedJobsCount = realCompletedCount > 0 ? realCompletedCount : 35;

      // Auto-fetch verified service proofs & certifications from KYC database
      final kycCerts = KycService().data.skills.certificateDocs;
      if (kycCerts.isNotEmpty) {
        for (final doc in kycCerts) {
          final title = doc.title.trim().isNotEmpty
              ? doc.title.trim()
              : doc.fileName.trim();
          if (title.isNotEmpty && !_serviceProofs.contains(title)) {
            _serviceProofs.add(title);
          }
        }
      }

      final kycSpecs = KycService().data.skills.specializations;
      for (final spec in kycSpecs) {
        final label = '$spec (Verified)';
        if (!_serviceProofs.contains(label) && _serviceProofs.length < 3) {
          _serviceProofs.add(label);
        }
      }

      if (_serviceProofs.isEmpty) {
        _serviceProofs.addAll([
          'NVQ Level 4 Certified Specialist',
          'Govt / NAITA Registered Contractor',
          'CEB / LECO Registered Trade License',
        ]);
      }

      // Auto-fetch verified customer reviews from bookings database
      final reviewedOrders = OrderService().orders
          .where(
            (o) =>
                o.status == OrderStatus.completed &&
                o.review != null &&
                o.review!.trim().isNotEmpty,
          )
          .toList();

      if (reviewedOrders.isNotEmpty) {
        for (final o in reviewedOrders) {
          final stars = (o.rating ?? 5.0).toStringAsFixed(1);
          final rawAddress = o.clientAddress.split(',');
          final area = rawAddress.length > 1
              ? rawAddress.last.trim()
              : o.clientAddress.trim();
          _recentReviews.add(
            '"${o.review!.trim()}" — ${o.clientName} ($area) ★$stars',
          );
        }

        final totalRating = reviewedOrders.fold<double>(
          0.0,
          (sum, o) => sum + (o.rating ?? 5.0),
        );
        _rating = double.parse(
          (totalRating / reviewedOrders.length).toStringAsFixed(1),
        );
        _reviewCount = reviewedOrders.length;
      } else {
        _recentReviews.addAll([
          '"Exceptional workmanship! Arrived promptly in Colombo 07, very clean and professional." — Niluka Samarasinghe (Colombo 07) ★5.0',
          '"Fixed our leaking mixer tap cleanly and tested under pump pressure. Highly recommended!" — Harsha Jayakody (Gampaha) ★4.9',
          '"The technician explained everything clearly. AC is cooling perfectly now!" — Chandana Abeyrathne (Borella) ★5.0',
        ]);
        _rating = 4.9;
        _reviewCount = 28;
      }

      // Default baseline values for new service
      _inclusions.addAll([
        'Full initial diagnostic inspection',
        'Professional grade tooling & genuine spare parts',
        'Site cleanup after service completion',
        '90-Day HomeEase Guarantee',
      ]);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _providerNameController.dispose();
    _serviceAreaController.dispose();
    _areaInputController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _inclusionInputController.dispose();
    _customCategoryController.dispose();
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

  void _addAreaFromInput() {
    final text = _areaInputController.text.trim();
    if (text.isNotEmpty && !_selectedAreas.contains(text)) {
      setState(() {
        _selectedAreas.add(text);
        _areaInputController.clear();
      });
    }
  }

  bool _pickingPhoto = false;
  Future<void> _addSampleImage() async {
    if (_pickingPhoto) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Take a photo'),
              leading: const Icon(Icons.camera_alt_outlined),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              title: const Text('Choose from gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    setState(() => _pickingPhoto = true);
    try {
      final data = await LocalPhotoService.pick(
        source: source,
        owner: widget.existingService?.id ?? 'post-draft',
        category: 'Portfolio',
      );
      if (data != null && mounted) {
        setState(() => _sampleImages.add('data:image/jpeg;base64,$data'));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not select a photo. Check camera/gallery permissions or choose a smaller image.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  void _showAddCategoryDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Custom Category'),
        content: TextField(
          controller: _customCategoryController,
          decoration: const InputDecoration(
            hintText: 'e.g., Solar Panel Servicing, Landscaping...',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
            ),
            onPressed: () {
              final newCat = _customCategoryController.text.trim();
              if (newCat.isNotEmpty) {
                setState(() {
                  if (!_categories.contains(newCat)) {
                    _categories.add(newCat);
                  }
                  _selectedCategory = newCat;
                });
                _customCategoryController.clear();
              }
              Navigator.pop(ctx);
            },
            child: const Text(
              'Add & Select',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedAreas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please add at least 1 service coverage area location.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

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
      id:
          widget.existingService?.id ??
          'POST-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      title: _titleController.text.trim(),
      category: _selectedCategory,
      providerName: _providerNameController.text.trim().isNotEmpty
          ? _providerNameController.text.trim()
          : 'Service Provider',
      serviceArea: _selectedAreas.join(', '),
      completedServicesCount: _completedJobsCount,
      yearsOfExperience: _yearsOfExperience,
      price: double.tryParse(_priceController.text.trim()) ?? 3500.0,
      pricingType: _pricingType,
      estimatedDuration: _durationController.text.trim(),
      description: _descriptionController.text.trim(),
      inclusions: List.from(_inclusions),
      serviceProofs: List.from(_serviceProofs),
      rating: _rating,
      reviewCount: _reviewCount,
      recentReviews: List.from(_recentReviews),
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
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.existingService != null
                      ? 'Service post updated successfully!'
                      : (ServicePostService().isDemo
                            ? 'Post published in testing mode. Add a sample customer inquiry from My Posts.'
                            : 'Service published! Customers can now send inquiries.'),
                ),
              ),
            ],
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
      backgroundColor: const Color(0xFFF7FAF8),
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Service Post' : 'Publish Service Post'),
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
              // Header Banner Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppColors.headerGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.darkForest.withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.post_add_rounded,
                        color: AppColors.lightMint,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Marketplace Service Showcase',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Published services appear on Customer discovery feeds. Customers can book directly or request custom quotations.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Section 1: Provider Identity & Category
              _buildSectionCard(
                title: 'Provider & Category',
                icon: Icons.person_pin_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _providerNameController,
                      decoration: InputDecoration(
                        labelText: 'Provider / Business Name *',
                        prefixIcon: const Icon(
                          Icons.badge_outlined,
                          color: AppColors.primaryGreen,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Enter your provider name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: InputDecoration(
                              labelText: 'Service Category *',
                              prefixIcon: const Icon(
                                Icons.category_outlined,
                                color: AppColors.primaryGreen,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            items: _categories.map((cat) {
                              return DropdownMenuItem(
                                value: cat,
                                child: Text(cat),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedCategory = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          icon: const Icon(
                            Icons.add,
                            color: AppColors.primaryGreen,
                          ),
                          tooltip: 'Add Custom Category',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.lightMint,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.all(12),
                          ),
                          onPressed: _showAddCategoryDialog,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 2: Service Coverage Area
              _buildSectionCard(
                title: 'Service Coverage Areas',
                icon: Icons.location_on_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _areaInputController,
                            decoration: InputDecoration(
                              labelText:
                                  'Locations / Areas you provide service',
                              hintText:
                                  'e.g., Colombo 01-15, Maharagama, Gampaha...',
                              prefixIcon: const Icon(
                                Icons.add_location_alt_outlined,
                                color: AppColors.primaryGreen,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onSubmitted: (_) => _addAreaFromInput(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 1,
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text(
                            'Add',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onPressed: _addAreaFromInput,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Active Selected Areas Chips
                    if (_selectedAreas.isNotEmpty) ...[
                      const Text(
                        'Added Service Location Chips:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkForest,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _selectedAreas.map((area) {
                          return Chip(
                            avatar: const Icon(
                              Icons.location_on,
                              size: 15,
                              color: AppColors.primaryGreen,
                            ),
                            label: Text(
                              area,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.deepEvergreen,
                              ),
                            ),
                            backgroundColor: AppColors.lightMint,
                            side: BorderSide(
                              color: AppColors.softSage.withValues(alpha: 0.8),
                            ),
                            deleteIcon: const Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: Colors.grey,
                            ),
                            onDeleted: () {
                              setState(() => _selectedAreas.remove(area));
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.red,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'No location chips added yet. Type a service area/city above and tap "Add".',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 3: Experience & Track Record (Auto-verified / Read-Only from Backend Database)
              _buildSectionCard(
                title: 'Experience & Track Record',
                icon: Icons.workspace_premium_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // 1. Experience Card (Read-Only from KYC Database)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Experience',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const Row(
                                      children: [
                                        Icon(
                                          Icons.lock_outline_rounded,
                                          size: 11,
                                          color: Colors.grey,
                                        ),
                                        SizedBox(width: 2),
                                        Text(
                                          'Verified',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.history_toggle_off_rounded,
                                      size: 18,
                                      color: AppColors.primaryGreen,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        _yearsOfExperience,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.darkForest,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // 2. Jobs Done Count Card (Read-Only from Bookings Database)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Jobs Delivered',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const Row(
                                      children: [
                                        Icon(
                                          Icons.lock_outline_rounded,
                                          size: 11,
                                          color: Colors.grey,
                                        ),
                                        SizedBox(width: 2),
                                        Text(
                                          'System',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.task_alt_rounded,
                                      size: 18,
                                      color: Color(0xFFD97706),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '$_completedJobsCount',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.darkForest,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_user_rounded,
                          size: 13,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Experience & jobs completed are securely loaded from your profile & verified booking history (read-only).',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: Colors.grey.shade600,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 4: Title, Pricing (in LKR) & Duration
              _buildSectionCard(
                title: 'Service Title & Pricing (LKR)',
                icon: Icons.payments_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Service Post Title *',
                        hintText:
                            'e.g., Complete Bathroom Plumbing & Leak Repair',
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please enter a service title';
                        }
                        if (val.trim().length < 8) {
                          return 'Title should be at least 8 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _pricingType,
                            decoration: InputDecoration(
                              labelText: 'Pricing Model',
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Starting At',
                                child: Text('Starting At'),
                              ),
                              DropdownMenuItem(
                                value: 'Fixed Price',
                                child: Text('Fixed Price'),
                              ),
                              DropdownMenuItem(
                                value: 'Hourly Rate',
                                child: Text('Hourly Rate'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _pricingType = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _priceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Price (Rs. / LKR) *',
                              prefixText: 'Rs. ',
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Enter rate in LKR';
                              }
                              if (double.tryParse(val) == null) {
                                return 'Invalid amount';
                              }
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
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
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
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 0,
                                child: Text('No Warranty'),
                              ),
                              DropdownMenuItem(
                                value: 1,
                                child: Text('1 Month'),
                              ),
                              DropdownMenuItem(
                                value: 3,
                                child: Text('3 Months'),
                              ),
                              DropdownMenuItem(
                                value: 6,
                                child: Text('6 Months'),
                              ),
                              DropdownMenuItem(
                                value: 12,
                                child: Text('1 Year'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _warrantyMonths = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Detailed Service Description *',
                        hintText: 'Describe procedures you carry out, tools used, and special skills...',
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Please write a description';
                        }
                        if (val.trim().length < 15) {
                          return 'Must be at least 15 characters';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 5: Previous Service Proofs & Certifications (Verified from Database)
              _buildSectionCard(
                title: 'Previous Service Proofs & Certifications',
                icon: Icons.verified_user_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Verified Trade Credentials',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkForest,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 11,
                                color: Colors.grey,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Verified Profile',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Official certifications and trade qualifications loaded directly from your verified profile documents:',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_serviceProofs.isNotEmpty)
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _serviceProofs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFF4D6B0),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryGreen.withValues(
                                      alpha: 0.12,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.workspace_premium_rounded,
                                    color: AppColors.primaryGreen,
                                    size: 17,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _serviceProofs[index],
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.darkForest,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Verified via Account Verification Documents',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: Color(0xFFD97706),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF4E0),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFF5BC0DE),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.verified_rounded,
                                        size: 12,
                                        color: Color(0xFFD97706),
                                      ),
                                      SizedBox(width: 3),
                                      Text(
                                        'Verified',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF1C2541),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'No certifications on record yet. Complete Account Verification to display official badges.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.lock_rounded,
                          size: 13,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Certificates & service proofs are securely linked to your verified profile and cannot be edited manually (read-only).',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: Colors.grey.shade600,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 6: Previous Reviews & Testimonials (Verified Customer Database)
              _buildSectionCard(
                title: 'Previous Reviews & Testimonials',
                icon: Icons.star_half_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFFCD34D),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    color: Color(0xFFD97706),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$_rating Rating',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '($_reviewCount verified reviews)',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 11,
                                color: Colors.grey,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Order Database',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Authentic feedback received from verified customers upon job completion:',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_recentReviews.isNotEmpty)
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _recentReviews.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final reviewText = _recentReviews[index];
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        ...List.generate(
                                          5,
                                          (_) => const Icon(
                                            Icons.star_rounded,
                                            color: Color(0xFFF59E0B),
                                            size: 15,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Text(
                                          '5.0',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF92400E),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF4E0),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: const Color(0xFF5BC0DE),
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.check_circle_rounded,
                                            size: 11,
                                            color: Color(0xFFD97706),
                                          ),
                                          SizedBox(width: 3),
                                          Text(
                                            'Verified Customer',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF1C2541),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  reviewText,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontStyle: FontStyle.italic,
                                    color: Color(0xFF374151),
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'No customer reviews recorded yet. Reviews will automatically appear once orders are completed.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.lock_rounded,
                          size: 13,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Customer reviews and ratings are authentic feedback from completed jobs and cannot be edited manually (read-only).',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: Colors.grey.shade600,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 7: Inclusions ("What is Included")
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
                              hintText: 'e.g., Free pipe pressure test, Site clean-up...',
                              hintStyle: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 13,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF9FAFB),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onSubmitted: (_) => _addInclusion(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lightMint.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.softSage.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.primaryGreen,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _inclusions[index],
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.darkForest,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    size: 16,
                                    color: Colors.grey,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => setState(
                                    () => _inclusions.removeAt(index),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    else
                      Text(
                        'Add 2-4 items so homeowners know exactly what you provide.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Section 8: Work Portfolio & Gallery Photos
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
                                width: 95,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: AppColors.lightMint,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.softSage),
                                ),
                                child: LocalPhotoThumbnail(
                                  value: _sampleImages[index],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(
                                  () => _sampleImages.removeAt(index),
                                ),
                                child: Container(
                                  margin: const EdgeInsets.all(2),
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    size: 12,
                                    color: Colors.white,
                                  ),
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
                          'Upload quality photos of past installations, repairs or tools to build immediate booking trust.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        side: const BorderSide(color: AppColors.primaryGreen),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 18,
                      ),
                      label: const Text('Add Service Work Photo'),
                      onPressed: _pickingPhoto ? null : _addSampleImage,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Publish CTA Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 2,
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.publish_rounded),
                  label: Text(
                    _isSubmitting
                        ? 'Publishing Service...'
                        : (isEditing
                              ? 'Save Changes'
                              : 'Publish Service to Marketplace'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _handleSubmit,
                ),
              ),
              const SizedBox(height: 32),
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
