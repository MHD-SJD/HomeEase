import 'package:flutter/material.dart';

/// KYC status lifecycle states
enum KycStatus {
  notStarted,
  draft,
  pendingReview,
  underReview,
  actionRequired,
  approved,
  rejected,
}

extension KycStatusExtension on KycStatus {
  String get label {
    switch (this) {
      case KycStatus.notStarted:
        return 'Not Started';
      case KycStatus.draft:
        return 'Draft';
      case KycStatus.pendingReview:
        return 'Pending Review';
      case KycStatus.underReview:
        return 'Under Review';
      case KycStatus.actionRequired:
        return 'Action Required';
      case KycStatus.approved:
        return 'Approved';
      case KycStatus.rejected:
        return 'Rejected';
    }
  }

  String toApiValue() => name;

  static KycStatus fromApiValue(String? value) {
    switch (value?.toLowerCase()) {
      case 'draft':
        return KycStatus.draft;
      case 'pendingreview':
      case 'pending_review':
      case 'pending':
        return KycStatus.pendingReview;
      case 'underreview':
      case 'under_review':
        return KycStatus.underReview;
      case 'actionrequired':
      case 'action_required':
        return KycStatus.actionRequired;
      case 'approved':
      case 'verified':
        return KycStatus.approved;
      case 'rejected':
        return KycStatus.rejected;
      case 'notstarted':
      case 'not_started':
      default:
        return KycStatus.notStarted;
    }
  }

  Color get color {
    switch (this) {
      case KycStatus.notStarted:
        return Colors.grey;
      case KycStatus.draft:
        return const Color(0xFFF59E0B); // Amber
      case KycStatus.pendingReview:
        return const Color(0xFF3B82F6); // Blue
      case KycStatus.underReview:
        return const Color(0xFF8B5CF6); // Purple
      case KycStatus.actionRequired:
        return const Color(0xFFEF4444); // Red/Orange
      case KycStatus.approved:
        return const Color(0xFFD97706); // Emerald Green
      case KycStatus.rejected:
        return const Color(0xFFDC2626); // Dark Red
    }
  }

  IconData get icon {
    switch (this) {
      case KycStatus.notStarted:
        return Icons.assignment_outlined;
      case KycStatus.draft:
        return Icons.edit_note_rounded;
      case KycStatus.pendingReview:
        return Icons.hourglass_top_rounded;
      case KycStatus.underReview:
        return Icons.manage_search_rounded;
      case KycStatus.actionRequired:
        return Icons.warning_amber_rounded;
      case KycStatus.approved:
        return Icons.verified_rounded;
      case KycStatus.rejected:
        return Icons.cancel_outlined;
    }
  }
}

/// An uploaded KYC document
class KycDocument {
  final String id;
  final String title;
  final String documentType; // 'nic_front', 'nic_back', 'selfie', 'address_proof', 'certificate', 'portfolio'
  final String fileName;
  final int fileSizeBytes;
  final String mimeType;
  final DateTime uploadedAt;
  final bool isSimulated;
  final double uploadProgress; // 1.0 when complete
  final String? fileUrl;

  const KycDocument({
    required this.id,
    required this.title,
    required this.documentType,
    required this.fileName,
    required this.fileSizeBytes,
    this.mimeType = 'image/jpeg',
    required this.uploadedAt,
    this.isSimulated = true,
    this.uploadProgress = 1.0,
    this.fileUrl,
  });

  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  factory KycDocument.fromJson(Map<String, dynamic> json) {
    return KycDocument(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      documentType: (json['documentType'] ?? json['document_type'] ?? '').toString(),
      fileName: (json['fileName'] ?? json['file_name'] ?? '').toString(),
      fileSizeBytes: int.tryParse((json['fileSizeBytes'] ?? 0).toString()) ?? 0,
      mimeType: (json['mimeType'] ?? 'image/jpeg').toString(),
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.tryParse(json['uploadedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      isSimulated: json['isSimulated'] == true,
      uploadProgress: double.tryParse((json['uploadProgress'] ?? 1.0).toString()) ?? 1.0,
      fileUrl: json['fileUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'documentType': documentType,
      'fileName': fileName,
      'fileSizeBytes': fileSizeBytes,
      'mimeType': mimeType,
      'uploadedAt': uploadedAt.toIso8601String(),
      if (fileUrl != null) 'fileUrl': fileUrl,
    };
  }

  KycDocument copyWith({
    String? id,
    String? title,
    String? documentType,
    String? fileName,
    int? fileSizeBytes,
    String? mimeType,
    DateTime? uploadedAt,
    bool? isSimulated,
    double? uploadProgress,
    String? fileUrl,
  }) {
    return KycDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      documentType: documentType ?? this.documentType,
      fileName: fileName ?? this.fileName,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      mimeType: mimeType ?? this.mimeType,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      isSimulated: isSimulated ?? this.isSimulated,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      fileUrl: fileUrl ?? this.fileUrl,
    );
  }
}

/// Step 1: Personal Details
class PersonalDetails {
  String fullName;
  DateTime? dateOfBirth;
  String nicNumber;
  String contactNumber;
  String email;

  PersonalDetails({
    this.fullName = '',
    this.dateOfBirth,
    this.nicNumber = '',
    this.contactNumber = '',
    this.email = '',
  });

  bool get isValid {
    return fullName.trim().length >= 3 &&
        dateOfBirth != null &&
        isNicValid(nicNumber) &&
        contactNumber.trim().length >= 9 &&
        email.contains('@');
  }

  static bool isNicValid(String nic) {
    final clean = nic.trim().toUpperCase();
    // Old format: 9 digits followed by V or X
    final oldNicRegex = RegExp(r'^[0-9]{9}[VX]$');
    // New format: 12 digits
    final newNicRegex = RegExp(r'^[0-9]{12}$');
    return oldNicRegex.hasMatch(clean) || newNicRegex.hasMatch(clean);
  }

  String get maskedNicNumber {
    if (nicNumber.trim().isEmpty) return 'Not Provided';
    final clean = nicNumber.trim();
    if (clean.length <= 4) return '••••';
    final start = clean.substring(0, 4);
    final end = clean.substring(clean.length - 2);
    return '$start••••$end';
  }

  factory PersonalDetails.fromJson(Map<String, dynamic> json) {
    return PersonalDetails(
      fullName: (json['fullName'] ?? json['full_name'] ?? '').toString(),
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.tryParse(json['dateOfBirth'].toString())
          : null,
      nicNumber: (json['nicNumber'] ?? json['nic_number'] ?? '').toString(),
      contactNumber:
          (json['contactNumber'] ?? json['contact_number'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth!.toIso8601String(),
      'nicNumber': nicNumber,
      'contactNumber': contactNumber,
      'email': email,
    };
  }

  PersonalDetails copyWith({
    String? fullName,
    DateTime? dateOfBirth,
    String? nicNumber,
    String? contactNumber,
    String? email,
  }) {
    return PersonalDetails(
      fullName: fullName ?? this.fullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      nicNumber: nicNumber ?? this.nicNumber,
      contactNumber: contactNumber ?? this.contactNumber,
      email: email ?? this.email,
    );
  }
}

/// Step 2: Identity Documents
class IdentityDocuments {
  KycDocument? nicFront;
  KycDocument? nicBack;
  KycDocument? selfie;

  IdentityDocuments({
    this.nicFront,
    this.nicBack,
    this.selfie,
  });

  bool get isValid => nicFront != null && nicBack != null && selfie != null;

  factory IdentityDocuments.fromJson(Map<String, dynamic> json) {
    return IdentityDocuments(
      nicFront: json['nicFront'] is Map<String, dynamic>
          ? KycDocument.fromJson(json['nicFront'] as Map<String, dynamic>)
          : null,
      nicBack: json['nicBack'] is Map<String, dynamic>
          ? KycDocument.fromJson(json['nicBack'] as Map<String, dynamic>)
          : null,
      selfie: json['selfie'] is Map<String, dynamic>
          ? KycDocument.fromJson(json['selfie'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (nicFront != null) 'nicFront': nicFront!.toJson(),
      if (nicBack != null) 'nicBack': nicBack!.toJson(),
      if (selfie != null) 'selfie': selfie!.toJson(),
    };
  }

  IdentityDocuments copyWith({
    KycDocument? nicFront,
    KycDocument? nicBack,
    KycDocument? selfie,
  }) {
    return IdentityDocuments(
      nicFront: nicFront ?? this.nicFront,
      nicBack: nicBack ?? this.nicBack,
      selfie: selfie ?? this.selfie,
    );
  }
}

/// Step 3: Address Details
class AddressDetails {
  String permanentAddressLine1;
  String permanentAddressLine2;
  String currentAddressLine1;
  String currentAddressLine2;
  bool sameAsPermanent;
  String province;
  String district;
  String city;
  String postalCode;
  KycDocument? addressProofDoc;
  List<String> coverageAreas;

  AddressDetails({
    this.permanentAddressLine1 = '',
    this.permanentAddressLine2 = '',
    this.currentAddressLine1 = '',
    this.currentAddressLine2 = '',
    this.sameAsPermanent = true,
    this.province = 'Western Province',
    this.district = 'Colombo',
    this.city = '',
    this.postalCode = '',
    this.addressProofDoc,
    List<String>? coverageAreas,
  }) : coverageAreas =
            coverageAreas ?? ['Colombo 1-15', 'Dehiwala-Mount Lavinia'];

  bool get isValid {
    final hasPerm = permanentAddressLine1.trim().isNotEmpty &&
        city.trim().isNotEmpty &&
        district.trim().isNotEmpty &&
        province.trim().isNotEmpty;
    if (!sameAsPermanent) {
      return hasPerm && currentAddressLine1.trim().isNotEmpty;
    }
    return hasPerm;
  }

  factory AddressDetails.fromJson(Map<String, dynamic> json) {
    return AddressDetails(
      permanentAddressLine1: (json['permanentAddressLine1'] ?? '').toString(),
      permanentAddressLine2: (json['permanentAddressLine2'] ?? '').toString(),
      currentAddressLine1: (json['currentAddressLine1'] ?? '').toString(),
      currentAddressLine2: (json['currentAddressLine2'] ?? '').toString(),
      sameAsPermanent: json['sameAsPermanent'] != false,
      province: (json['province'] ?? 'Western Province').toString(),
      district: (json['district'] ?? 'Colombo').toString(),
      city: (json['city'] ?? '').toString(),
      postalCode: (json['postalCode'] ?? '').toString(),
      addressProofDoc: json['addressProofDoc'] is Map<String, dynamic>
          ? KycDocument.fromJson(
              json['addressProofDoc'] as Map<String, dynamic>)
          : null,
      coverageAreas: json['coverageAreas'] is List
          ? List<String>.from(
              (json['coverageAreas'] as List).map((e) => e.toString()))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'permanentAddressLine1': permanentAddressLine1,
      'permanentAddressLine2': permanentAddressLine2,
      'currentAddressLine1': currentAddressLine1,
      'currentAddressLine2': currentAddressLine2,
      'sameAsPermanent': sameAsPermanent,
      'province': province,
      'district': district,
      'city': city,
      'postalCode': postalCode,
      if (addressProofDoc != null)
        'addressProofDoc': addressProofDoc!.toJson(),
      'coverageAreas': coverageAreas,
    };
  }

  AddressDetails copyWith({
    String? permanentAddressLine1,
    String? permanentAddressLine2,
    String? currentAddressLine1,
    String? currentAddressLine2,
    bool? sameAsPermanent,
    String? province,
    String? district,
    String? city,
    String? postalCode,
    KycDocument? addressProofDoc,
    List<String>? coverageAreas,
  }) {
    return AddressDetails(
      permanentAddressLine1:
          permanentAddressLine1 ?? this.permanentAddressLine1,
      permanentAddressLine2:
          permanentAddressLine2 ?? this.permanentAddressLine2,
      currentAddressLine1: currentAddressLine1 ?? this.currentAddressLine1,
      currentAddressLine2: currentAddressLine2 ?? this.currentAddressLine2,
      sameAsPermanent: sameAsPermanent ?? this.sameAsPermanent,
      province: province ?? this.province,
      district: district ?? this.district,
      city: city ?? this.city,
      postalCode: postalCode ?? this.postalCode,
      addressProofDoc: addressProofDoc ?? this.addressProofDoc,
      coverageAreas: coverageAreas ?? List.from(this.coverageAreas),
    );
  }
}

/// Step 4: Service & Skills
class ServiceSkillsDetails {
  List<String> selectedCategories;
  String yearsOfExperience;
  List<String> specializations;
  String bio;
  String businessName;
  List<KycDocument> certificateDocs;
  List<KycDocument> portfolioDocs;
  List<String> availableDays;
  String workingHours;

  ServiceSkillsDetails({
    List<String>? selectedCategories,
    this.yearsOfExperience = '3-5 years',
    List<String>? specializations,
    this.bio = '',
    this.businessName = '',
    List<KycDocument>? certificateDocs,
    List<KycDocument>? portfolioDocs,
    List<String>? availableDays,
    this.workingHours = '8:00 AM - 6:00 PM',
  })  : selectedCategories = selectedCategories ?? ['Plumbing'],
        specializations =
            specializations ?? ['Pipe Leak Repair', 'Bathroom Fitting'],
        certificateDocs = certificateDocs ?? [],
        portfolioDocs = portfolioDocs ?? [],
        availableDays = availableDays ??
            [
              'Monday',
              'Tuesday',
              'Wednesday',
              'Thursday',
              'Friday',
              'Saturday'
            ];

  bool get isValid => selectedCategories.isNotEmpty && bio.trim().length >= 20;

  factory ServiceSkillsDetails.fromJson(Map<String, dynamic> json) {
    return ServiceSkillsDetails(
      selectedCategories: json['selectedCategories'] is List
          ? List<String>.from(
              (json['selectedCategories'] as List).map((e) => e.toString()))
          : null,
      yearsOfExperience:
          (json['yearsOfExperience'] ?? '3-5 years').toString(),
      specializations: json['specializations'] is List
          ? List<String>.from(
              (json['specializations'] as List).map((e) => e.toString()))
          : null,
      bio: (json['bio'] ?? '').toString(),
      businessName: (json['businessName'] ?? '').toString(),
      certificateDocs: json['certificateDocs'] is List
          ? (json['certificateDocs'] as List)
              .whereType<Map<String, dynamic>>()
              .map(KycDocument.fromJson)
              .toList()
          : null,
      portfolioDocs: json['portfolioDocs'] is List
          ? (json['portfolioDocs'] as List)
              .whereType<Map<String, dynamic>>()
              .map(KycDocument.fromJson)
              .toList()
          : null,
      availableDays: json['availableDays'] is List
          ? List<String>.from(
              (json['availableDays'] as List).map((e) => e.toString()))
          : null,
      workingHours: (json['workingHours'] ?? '8:00 AM - 6:00 PM').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'selectedCategories': selectedCategories,
      'yearsOfExperience': yearsOfExperience,
      'specializations': specializations,
      'bio': bio,
      'businessName': businessName,
      'certificateDocs': certificateDocs.map((d) => d.toJson()).toList(),
      'portfolioDocs': portfolioDocs.map((d) => d.toJson()).toList(),
      'availableDays': availableDays,
      'workingHours': workingHours,
    };
  }

  ServiceSkillsDetails copyWith({
    List<String>? selectedCategories,
    String? yearsOfExperience,
    List<String>? specializations,
    String? bio,
    String? businessName,
    List<KycDocument>? certificateDocs,
    List<KycDocument>? portfolioDocs,
    List<String>? availableDays,
    String? workingHours,
  }) {
    return ServiceSkillsDetails(
      selectedCategories:
          selectedCategories ?? List.from(this.selectedCategories),
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
      specializations: specializations ?? List.from(this.specializations),
      bio: bio ?? this.bio,
      businessName: businessName ?? this.businessName,
      certificateDocs: certificateDocs ?? List.from(this.certificateDocs),
      portfolioDocs: portfolioDocs ?? List.from(this.portfolioDocs),
      availableDays: availableDays ?? List.from(this.availableDays),
      workingHours: workingHours ?? this.workingHours,
    );
  }
}

/// Step 5: Bank Details
class BankDetails {
  String accountHolderName;
  String bankName;
  String branchName;
  String accountNumber;
  String confirmAccountNumber;
  bool isSkipped;

  BankDetails({
    this.accountHolderName = '',
    this.bankName = 'Commercial Bank of Ceylon',
    this.branchName = '',
    this.accountNumber = '',
    this.confirmAccountNumber = '',
    this.isSkipped = false,
  });

  bool get isValid {
    if (isSkipped) return true;
    return accountHolderName.trim().length >= 3 &&
        bankName.trim().isNotEmpty &&
        accountNumber.trim().length >= 8 &&
        accountNumber == confirmAccountNumber;
  }

  String get maskedAccountNumber {
    if (accountNumber.isEmpty) return '';
    if (accountNumber.length <= 4) return '•••• $accountNumber';
    final last4 = accountNumber.substring(accountNumber.length - 4);
    return '•••• •••• $last4';
  }

  factory BankDetails.fromJson(Map<String, dynamic> json) {
    final accNum = (json['accountNumber'] ?? '').toString();
    return BankDetails(
      accountHolderName: (json['accountHolderName'] ?? '').toString(),
      bankName:
          (json['bankName'] ?? 'Commercial Bank of Ceylon').toString(),
      branchName: (json['branchName'] ?? '').toString(),
      accountNumber: accNum,
      confirmAccountNumber:
          (json['confirmAccountNumber'] ?? accNum).toString(),
      isSkipped: json['isSkipped'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accountHolderName': accountHolderName,
      'bankName': bankName,
      'branchName': branchName,
      'accountNumber': accountNumber,
      'isSkipped': isSkipped,
    };
  }

  BankDetails copyWith({
    String? accountHolderName,
    String? bankName,
    String? branchName,
    String? accountNumber,
    String? confirmAccountNumber,
    bool? isSkipped,
  }) {
    return BankDetails(
      accountHolderName: accountHolderName ?? this.accountHolderName,
      bankName: bankName ?? this.bankName,
      branchName: branchName ?? this.branchName,
      accountNumber: accountNumber ?? this.accountNumber,
      confirmAccountNumber:
          confirmAccountNumber ?? this.confirmAccountNumber,
      isSkipped: isSkipped ?? this.isSkipped,
    );
  }
}

/// Complete KYC Form Data holding all steps
class KycFormData {
  String applicationId;
  KycStatus status;
  int currentStep; // 1 to 6
  DateTime? createdAt;
  DateTime? submittedAt;
  DateTime? lastUpdatedAt;
  String? reviewComments;
  String? actionRequiredReason;
  bool agreedToTerms;

  PersonalDetails personal;
  IdentityDocuments documents;
  AddressDetails address;
  ServiceSkillsDetails skills;
  BankDetails bank;

  KycFormData({
    String? applicationId,
    this.status = KycStatus.notStarted,
    this.currentStep = 1,
    DateTime? createdAt,
    this.submittedAt,
    this.lastUpdatedAt,
    this.reviewComments,
    this.actionRequiredReason,
    this.agreedToTerms = false,
    PersonalDetails? personal,
    IdentityDocuments? documents,
    AddressDetails? address,
    ServiceSkillsDetails? skills,
    BankDetails? bank,
  })  : applicationId = applicationId ??
            'KYC-${DateTime.now().year}-LK-${(10000 + (DateTime.now().millisecondsSinceEpoch % 90000))}',
        createdAt = createdAt ?? DateTime.now(),
        personal = personal ?? PersonalDetails(),
        documents = documents ?? IdentityDocuments(),
        address = address ?? AddressDetails(),
        skills = skills ?? ServiceSkillsDetails(),
        bank = bank ?? BankDetails();

  factory KycFormData.fromJson(Map<String, dynamic> json) {
    return KycFormData(
      applicationId: json['applicationId']?.toString(),
      status: KycStatusExtension.fromApiValue(json['status']?.toString()),
      currentStep: int.tryParse((json['currentStep'] ?? 1).toString()) ?? 1,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      submittedAt: json['submittedAt'] != null
          ? DateTime.tryParse(json['submittedAt'].toString())
          : null,
      lastUpdatedAt: json['lastUpdatedAt'] != null
          ? DateTime.tryParse(json['lastUpdatedAt'].toString())
          : null,
      reviewComments: json['reviewComments']?.toString(),
      actionRequiredReason: json['actionRequiredReason']?.toString(),
      agreedToTerms: json['agreedToTerms'] == true,
      personal: json['personal'] is Map<String, dynamic>
          ? PersonalDetails.fromJson(json['personal'] as Map<String, dynamic>)
          : null,
      documents: json['documents'] is Map<String, dynamic>
          ? IdentityDocuments.fromJson(
              json['documents'] as Map<String, dynamic>)
          : null,
      address: json['address'] is Map<String, dynamic>
          ? AddressDetails.fromJson(json['address'] as Map<String, dynamic>)
          : null,
      skills: json['skills'] is Map<String, dynamic>
          ? ServiceSkillsDetails.fromJson(
              json['skills'] as Map<String, dynamic>)
          : null,
      bank: json['bank'] is Map<String, dynamic>
          ? BankDetails.fromJson(json['bank'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'applicationId': applicationId,
      'status': status.toApiValue(),
      'currentStep': currentStep,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (submittedAt != null) 'submittedAt': submittedAt!.toIso8601String(),
      if (lastUpdatedAt != null)
        'lastUpdatedAt': lastUpdatedAt!.toIso8601String(),
      if (reviewComments != null) 'reviewComments': reviewComments,
      if (actionRequiredReason != null)
        'actionRequiredReason': actionRequiredReason,
      'agreedToTerms': agreedToTerms,
      'personal': personal.toJson(),
      'documents': documents.toJson(),
      'address': address.toJson(),
      'skills': skills.toJson(),
      'bank': bank.toJson(),
    };
  }

  double get completionPercentage {
    int completed = 0;
    if (personal.isValid) completed++;
    if (documents.isValid) completed++;
    if (address.isValid) completed++;
    if (skills.isValid) completed++;
    if (bank.isValid) completed++;
    if (agreedToTerms) completed++;
    return completed / 6.0;
  }

  bool get isApproved => status == KycStatus.approved;
  bool get isPending =>
      status == KycStatus.pendingReview || status == KycStatus.underReview;
  bool get isActionRequired => status == KycStatus.actionRequired;
}
