import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/kyc_model.dart';
import 'api_client.dart';
import 'api_config.dart';

class KycService extends ChangeNotifier {
  static final KycService _instance = KycService._internal();
  factory KycService() => _instance;
  KycService._internal() {
    _initDefault();
  }

  final ApiClient _apiClient = ApiClient();

  late KycFormData _data;
  String _avatarUrl = '';
  bool _isSubmitting = false;
  bool _isLoading = false;
  String? _errorMessage;

  KycFormData get data => _data;
  String get avatarUrl => resolveAvatarUrl(_avatarUrl);
  bool get isSubmitting => _isSubmitting;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  KycStatus get status => _data.status;

  String resolveAvatarUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      final baseUri = Uri.parse(ApiConfig.baseUrl);
      return '${baseUri.scheme}://${baseUri.authority}$trimmed';
    }
    return '';
  }

  void _initDefault() {
    if (!ApiConfig.frontendDemoMode) {
      _data = KycFormData(
        status: KycStatus.notStarted,
        currentStep: 1,
        personal: PersonalDetails(),
        address: AddressDetails(),
        skills: ServiceSkillsDetails(
          selectedCategories: [],
          specializations: [],
          bio: '',
        ),
        bank: BankDetails(),
      );
      return;
    }
    _data = KycFormData(
      status: KycStatus.approved,
      currentStep: 6,
      personal: PersonalDetails(
        fullName: 'Dilan Sandaruwan',
        dateOfBirth: DateTime(1995, 6, 15),
        nicNumber: '199516701234',
        contactNumber: '+94 77 123 4567',
        email: 'dilan.provider@example.com',
      ),
      address: AddressDetails(
        permanentAddressLine1: 'No. 45, Temple Road',
        permanentAddressLine2: 'Maharagama',
        sameAsPermanent: true,
        province: 'Western Province',
        district: 'Colombo',
        city: 'Maharagama',
        postalCode: '10280',
        coverageAreas: [
          'Colombo 1-15',
          'Maharagama',
          'Nugegoda',
          'Dehiwala-Mount Lavinia'
        ],
      ),
      skills: ServiceSkillsDetails(
        selectedCategories: ['Plumbing', 'Electrical Repairs'],
        yearsOfExperience: '3-5 years',
        specializations: [
          'Pipe Fitting & Leak Repair',
          'Water Pump Installation',
          'Circuit Breakers'
        ],
        bio:
            'Certified plumbing and electrical maintenance technician with over 4 years of residential service experience across Colombo district.',
        businessName: 'DS Home Care Solutions',
        availableDays: [
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday'
        ],
        workingHours: '8:00 AM - 6:00 PM',
      ),
      bank: BankDetails(
        accountHolderName: 'K D D Sandaruwan',
        bankName: 'Commercial Bank of Ceylon',
        branchName: 'Maharagama Branch',
        accountNumber: '8001234567',
        confirmAccountNumber: '8001234567',
        isSkipped: false,
      ),
    );
  }

  /// Fetch KYC profile and verification status from backend (`GET /api/kyc`)
  Future<KycFormData> fetchKycProfile() async {
    if (ApiConfig.frontendDemoMode) return _data;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.get(ApiConfig.kycProfile);
      if (response is Map<String, dynamic>) {
        final payload = response['data'] is Map<String, dynamic>
            ? response['data'] as Map<String, dynamic>
            : response;
        _data = KycFormData.fromJson(payload);
        final rawAvatar =
            (payload['avatarUrl'] ?? payload['avatar_url'] ?? '').toString();
        if (rawAvatar.isNotEmpty) {
          _avatarUrl = rawAvatar;
        }
      }
      try {
        final profRes = await _apiClient.get(ApiConfig.providerProfile);
        if (profRes is Map<String, dynamic>) {
          final rawAvatar =
              (profRes['avatarUrl'] ?? profRes['avatar_url'] ?? '').toString();
          if (rawAvatar.isNotEmpty) {
            _avatarUrl = rawAvatar;
          }
        }
      } catch (_) {}
      _isLoading = false;
      notifyListeners();
      return _data;
    } catch (e) {
      if (!ApiConfig.enableMockFallback) {
        _errorMessage =
            e is ApiException ? e.message : 'Failed to fetch verification details.';
      }
      _isLoading = false;
      notifyListeners();
      return _data;
    }
  }

  /// Upload compressed profile photo bytes to PostgreSQL (`POST /api/profiles/me/avatar`)
  /// Returns `null` on success, or an error message on failure.
  Future<String?> uploadProfileAvatar(
    Uint8List bytes, {
    String mimeType = 'image/jpeg',
  }) async {
    if (bytes.isEmpty) return 'Selected image is empty.';
    if (bytes.length > 5 * 1024 * 1024) {
      return 'Profile picture is too large (max 5 MB). Please choose a smaller photo.';
    }
    try {
      final res = await _apiClient.post(
        '/profiles/me/avatar',
        body: {
          'image_base64': base64Encode(bytes),
          'mime_type': mimeType,
        },
      );
      if (res is Map<String, dynamic>) {
        final rawUrl =
            (res['avatarUrl'] ?? res['avatar_url'] ?? '').toString();
        if (rawUrl.isNotEmpty) {
          _avatarUrl = rawUrl;
          notifyListeners();
        }
      }
      return null;
    } catch (e) {
      return e is ApiException
          ? e.message
          : 'Failed to upload profile photo.';
    }
  }

  /// Upload a real KYC document (image or PDF) to PostgreSQL (`POST /kyc/documents/upload`).
  Future<KycDocument> uploadKycDocument({
    required String documentType,
    required String title,
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    if (bytes.isEmpty) {
      throw const ApiException(message: 'Selected file is empty.');
    }
    if (bytes.length > 5 * 1024 * 1024) {
      throw const ApiException(
        message: 'File is too large (max 5 MB). Please choose a smaller file.',
      );
    }

    final response = await _apiClient.post(
      ApiConfig.kycUploadDocument,
      body: {
        'document_type': documentType,
        'file_name': fileName,
        'mime_type': mimeType,
        'file_base64': base64Encode(bytes),
      },
    );

    if (response is Map<String, dynamic>) {
      final rawUrl = (response['fileUrl'] ?? response['file_url'] ?? '').toString();
      String? resolvedUrl;
      if (rawUrl.isNotEmpty) {
        if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
          resolvedUrl = rawUrl;
        } else {
          final origin = Uri.parse(ApiConfig.baseUrl).origin;
          resolvedUrl = '$origin${rawUrl.startsWith('/') ? rawUrl : '/$rawUrl'}';
        }
      }
      return KycDocument(
        id: (response['id'] ?? 'DOC-${DateTime.now().millisecondsSinceEpoch}').toString(),
        title: title,
        documentType: (response['documentType'] ?? documentType).toString(),
        fileName: (response['fileName'] ?? fileName).toString(),
        fileSizeBytes: int.tryParse((response['fileSizeBytes'] ?? bytes.length).toString()) ?? bytes.length,
        mimeType: (response['mimeType'] ?? mimeType).toString(),
        uploadedAt: response['uploadedAt'] != null
            ? DateTime.tryParse(response['uploadedAt'].toString()) ?? DateTime.now()
            : DateTime.now(),
        isSimulated: false,
        uploadProgress: 1.0,
        fileUrl: resolvedUrl ?? rawUrl,
      );
    }
    throw const ApiException(message: 'Unexpected response while uploading document.');
  }

  void updatePersonal(PersonalDetails personal) {
    _data.personal = personal;
    _data.lastUpdatedAt = DateTime.now();
    notifyListeners();
  }

  void updateDocuments(IdentityDocuments documents) {
    _data.documents = documents;
    _data.lastUpdatedAt = DateTime.now();
    notifyListeners();
  }

  void updateAddress(AddressDetails address) {
    _data.address = address;
    _data.lastUpdatedAt = DateTime.now();
    notifyListeners();
  }

  void updateSkills(ServiceSkillsDetails skills) {
    _data.skills = skills;
    _data.lastUpdatedAt = DateTime.now();
    notifyListeners();
  }

  void updateBank(BankDetails bank) {
    _data.bank = bank;
    _data.lastUpdatedAt = DateTime.now();
    notifyListeners();
  }

  void setAgreedToTerms(bool agreed) {
    _data.agreedToTerms = agreed;
    notifyListeners();
  }

  void setCurrentStep(int step) {
    _data.currentStep = step;
    notifyListeners();
  }

  /// Save KYC progress as draft (`POST /api/kyc/draft`)
  Future<void> saveDraft(int step) async {
    _data.currentStep = step;
    _data.status = KycStatus.draft;
    _data.lastUpdatedAt = DateTime.now();
    notifyListeners();

    try {
      await _apiClient.post(
        ApiConfig.kycSaveDraft,
        body: _data.toJson(),
      );
    } catch (_) {
      // Keep local draft when offline if mock fallback is enabled
    }
  }

  /// Submit full KYC application (`POST /api/kyc/submit`)
  Future<bool> submitApplication() async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConfig.kycSubmit,
        body: _data.toJson(),
      );

      if (response is Map<String, dynamic> &&
          response['data'] is Map<String, dynamic>) {
        _data =
            KycFormData.fromJson(response['data'] as Map<String, dynamic>);
      } else {
        _data.status = KycStatus.pendingReview;
        _data.submittedAt = DateTime.now();
        _data.lastUpdatedAt = DateTime.now();
        _data.reviewComments =
            'Your verification documents have been received and are under review.';
      }

      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (ApiConfig.enableMockFallback) {
        await Future.delayed(const Duration(milliseconds: 1000));
        _data.status = KycStatus.pendingReview;
        _data.submittedAt = DateTime.now();
        _data.lastUpdatedAt = DateTime.now();
        _data.reviewComments =
            'Your verification documents have been received and are under review.';
        _isSubmitting = false;
        notifyListeners();
        return true;
      }

      _errorMessage =
          e is ApiException ? e.message : 'Failed to submit verification details.';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Developer / Reviewer test status switcher
  void setDevStatus(
    KycStatus status, {
    String? comments,
    String? actionRequired,
  }) {
    _data.status = status;
    if (status == KycStatus.pendingReview) {
      _data.submittedAt = DateTime.now().subtract(const Duration(hours: 3));
      _data.reviewComments =
          'Application queued for verification. Standard review takes 24-48 business hours.';
    } else if (status == KycStatus.underReview) {
      _data.submittedAt = DateTime.now().subtract(const Duration(hours: 12));
      _data.reviewComments =
          'A compliance officer is currently examining your national identity documents.';
    } else if (status == KycStatus.actionRequired) {
      _data.submittedAt = DateTime.now().subtract(const Duration(days: 1));
      _data.actionRequiredReason = actionRequired ??
          'The rear photo of your Sri Lankan NIC (back side) was blurred or had significant flash glare. Please re-capture in well-lit conditions with all 4 corners visible.';
      _data.reviewComments = 'Action needed on step 2 (Identity Documents).';
    } else if (status == KycStatus.approved) {
      _data.submittedAt = DateTime.now().subtract(const Duration(days: 2));
      _data.reviewComments =
          'Congratulations! Your profile has been officially verified as a Registered Service Provider.';
    } else if (status == KycStatus.rejected) {
      _data.submittedAt = DateTime.now().subtract(const Duration(days: 3));
      _data.reviewComments = comments ??
          'The provided national identity number does not correspond with the official registry or could not be authenticated.';
    }
    notifyListeners();
  }

  /// Clearly labelled demo-only approval control for frontend development and testing
  void approveDemo() {
    _data.status = KycStatus.approved;
    _data.submittedAt ??= DateTime.now().subtract(const Duration(hours: 4));
    _data.reviewComments =
        'Simulated Approval (Frontend Demo Mode): Verified for application preview. (Not an actual admin or government verification)';
    _data.lastUpdatedAt = DateTime.now();
    notifyListeners();
  }

  /// Sets status to pending review with submission timestamp
  void setPendingReview() {
    _data.status = KycStatus.pendingReview;
    _data.submittedAt = DateTime.now();
    _data.reviewComments =
        'Your verification documents have been received and are currently under review.';
    _data.lastUpdatedAt = DateTime.now();
    notifyListeners();
  }

  /// Helper to generate a realistic KycDocument
  KycDocument createSimulatedDocument({
    required String title,
    required String documentType,
    required String fileName,
    int fileSizeBytes = 1845200,
    String mimeType = 'image/jpeg',
  }) {
    return KycDocument(
      id: 'DOC-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      documentType: documentType,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
      mimeType: mimeType,
      uploadedAt: DateTime.now(),
      isSimulated: true,
      uploadProgress: 1.0,
    );
  }

  void reset() {
    _initDefault();
    notifyListeners();
  }
}
