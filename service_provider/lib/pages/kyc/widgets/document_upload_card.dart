import 'package:flutter/material.dart';
import '../../../models/kyc_model.dart';
import '../../../theme/app_colors.dart';

class DocumentUploadCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String documentType;
  final bool isRequired;
  final KycDocument? currentDocument;
  final ValueChanged<KycDocument?> onDocumentChanged;

  const DocumentUploadCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.documentType,
    this.isRequired = true,
    this.currentDocument,
    required this.onDocumentChanged,
  });

  @override
  State<DocumentUploadCard> createState() => _DocumentUploadCardState();
}

class _DocumentUploadCardState extends State<DocumentUploadCard> {
  bool _isSimulatingUpload = false;
  double _uploadProgress = 0.0;
  String? _errorMessage;

  void _showImageSourcePicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Upload ${widget.title}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkForest,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Select document source (Simulated Frontend Demonstration)',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.lightMint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: AppColors.primaryGreen),
                  ),
                  title: const Text('Capture with Camera', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Take a clear photo in good lighting'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _simulateUpload(
                      sourceName: 'Camera_Capture_${widget.documentType}.jpg',
                      sizeBytes: 2420100, // 2.3 MB
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.lightMint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.photo_library_rounded, color: AppColors.primaryGreen),
                  ),
                  title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Select existing image from device storage'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _simulateUpload(
                      sourceName: '${widget.documentType}_official_scan.jpg',
                      sizeBytes: 1845600, // 1.76 MB
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.upload_file_rounded, color: Colors.grey.shade700),
                  ),
                  title: const Text('PDF Document (Max 5 MB)', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Upload PDF format document'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _simulateUpload(
                      sourceName: '${widget.documentType}_verified.pdf',
                      sizeBytes: 3120000,
                      mimeType: 'application/pdf',
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _simulateUpload({
    required String sourceName,
    required int sizeBytes,
    String mimeType = 'image/jpeg',
  }) async {
    setState(() {
      _isSimulatingUpload = true;
      _uploadProgress = 0.05;
      _errorMessage = null;
    });

    // Simulate multi-step progress bar
    for (int i = 1; i <= 10; i++) {
      await Future.delayed(const Duration(milliseconds: 60));
      if (!mounted) return;
      setState(() {
        _uploadProgress = i / 10.0;
      });
    }

    if (!mounted) return;

    final newDoc = KycDocument(
      id: 'DOC-${DateTime.now().millisecondsSinceEpoch}',
      title: widget.title,
      documentType: widget.documentType,
      fileName: sourceName,
      fileSizeBytes: sizeBytes,
      mimeType: mimeType,
      uploadedAt: DateTime.now(),
      isSimulated: true,
      uploadProgress: 1.0,
    );

    setState(() {
      _isSimulatingUpload = false;
    });

    widget.onDocumentChanged(newDoc);
  }

  void _removeDocument() {
    setState(() {
      _errorMessage = null;
    });
    widget.onDocumentChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.currentDocument;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: doc != null ? AppColors.softSage : Colors.grey.shade200,
          width: doc != null ? 1.5 : 1.0,
        ),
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
            // Title & required badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkForest,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: widget.isRequired ? Colors.red.shade50 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.isRequired ? 'Required' : 'Optional',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: widget.isRequired ? Colors.red.shade700 : Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              widget.subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 12),

            if (_isSimulatingUpload) ...[
              // Uploading state
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.lightMint.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Optimizing & simulating upload...',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryGreen),
                            ),
                          ],
                        ),
                        Text(
                          '${(_uploadProgress * 100).toInt()}%',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _uploadProgress,
                        backgroundColor: Colors.white,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (doc != null) ...[
              // Uploaded State
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FAF8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.softSage.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.lightMint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        doc.mimeType.contains('pdf') ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
                        color: AppColors.primaryGreen,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doc.fileName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.darkForest,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text(
                                doc.formattedSize,
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Ready (Simulated)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, size: 20, color: AppColors.primaryGreen),
                      tooltip: 'Replace',
                      onPressed: _showImageSourcePicker,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.redAccent),
                      tooltip: 'Remove',
                      onPressed: _removeDocument,
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Empty upload trigger button
              InkWell(
                onTap: _showImageSourcePicker,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.grey.shade300,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.cloud_upload_outlined, size: 30, color: Colors.grey.shade600),
                      const SizedBox(height: 8),
                      Text(
                        'Tap to upload or take a photo',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Supports JPG, PNG or PDF (Max 5MB)',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: const TextStyle(fontSize: 11, color: Colors.redAccent),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
