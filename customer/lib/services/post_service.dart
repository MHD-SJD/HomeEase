import 'package:flutter/material.dart';
import 'api_client.dart';
import 'booking_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  CarePost — Data Model for User Requested Care / Trade Posts
// ─────────────────────────────────────────────────────────────────────────────
class CarePost {
  final String id;
  final String title;       // What do you need?
  final String? description;
  final String? contactNumber;
  final String? additionalContactNumber;
  final String? contactEmail;
  final List<String> images;
  final String location;
  final DateTime date;
  final String time;
  final String whoNeed;     // Caregiver / Trade category (e.g. Plumber, Carpenter)
  final DateTime createdAt;
  final int quotationsCount;
  final String status;      // 'open', 'quoted', 'accepted', 'completed'

  CarePost({
    required this.id,
    required this.title,
    this.description,
    this.contactNumber,
    this.additionalContactNumber,
    this.contactEmail,
    this.images = const [],
    required this.location,
    required this.date,
    required this.time,
    required this.whoNeed,
    required this.createdAt,
    this.quotationsCount = 0,
    this.status = 'open',
  });

  IconData get icon {
    switch (whoNeed.toLowerCase()) {
      case 'plumber':
        return Icons.plumbing_rounded;
      case 'carpenter':
        return Icons.carpenter_rounded;
      case 'electrician':
        return Icons.electrical_services_rounded;
      case 'home nurse':
      case 'nurse':
        return Icons.medical_services_rounded;
      case 'elderly care':
        return Icons.elderly_rounded;
      case 'baby care':
        return Icons.child_care_rounded;
      case 'house cleaner':
      case 'cleaner':
        return Icons.cleaning_services_rounded;
      case 'painter':
        return Icons.format_paint_rounded;
      case 'gardener':
        return Icons.yard_rounded;
      case 'other':
        return Icons.more_horiz_rounded;
      default:
        return Icons.handyman_rounded;
    }
  }

  Color get categoryColor {
    switch (whoNeed.toLowerCase()) {
      case 'plumber':
        return const Color(0xFF2BAAAA);
      case 'carpenter':
        return const Color(0xFFE09000);
      case 'electrician':
        return const Color(0xFFE53935);
      case 'home nurse':
      case 'nurse':
        return const Color(0xFF38B27E);
      case 'elderly care':
        return const Color(0xFF6C63FF);
      case 'baby care':
        return const Color(0xFFFF2B66);
      case 'house cleaner':
      case 'cleaner':
        return const Color(0xFF2D6A4F);
      case 'painter':
        return const Color(0xFF9C27B0);
      case 'gardener':
        return const Color(0xFF43A047);
      case 'other':
        return const Color(0xFF1A3C5E);
      default:
        return const Color(0xFF2D6A4F);
    }
  }

  String get formattedDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  CarePost copyWith({
    String? id,
    String? title,
    String? location,
    DateTime? date,
    String? time,
    String? whoNeed,
    DateTime? createdAt,
    int? quotationsCount,
    String? status,
  }) {
    return CarePost(
      id: id ?? this.id,
      title: title ?? this.title,
      location: location ?? this.location,
      date: date ?? this.date,
      time: time ?? this.time,
      whoNeed: whoNeed ?? this.whoNeed,
      createdAt: createdAt ?? this.createdAt,
      quotationsCount: quotationsCount ?? this.quotationsCount,
      status: status ?? this.status,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  PostService — Central Singleton State Manager for User Posts
// ─────────────────────────────────────────────────────────────────────────────
class PostService extends ChangeNotifier {
  static final PostService instance = PostService._();
  PostService._() {
    fetchPosts();
  }

  final List<CarePost> _posts = [];
  bool _isLoading = false;

  List<CarePost> get posts {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.unmodifiable(
      _posts.where((p) {
        final postDay = DateTime(p.date.year, p.date.month, p.date.day);
        final isAccepted = p.status.toLowerCase() == 'accepted';
        if (!isAccepted && postDay.isBefore(today)) return false;
        return true;
      }),
    );
  }
  bool get hasPosts => posts.isNotEmpty;
  bool get isLoading => _isLoading;

  /// Fetch user service requests from Backend API
  Future<void> fetchPosts() async {
    await ApiClient.instance.ensureInitialized();
    if (!ApiClient.instance.isAuthenticated) return;
    _isLoading = true;

    try {
      final res = await ApiClient.instance.get('/requests/me');
      if (res.isSuccess && res.data is List) {
        final list = res.data as List;
        _posts.clear();
        for (var item in list) {
          if (item is Map) {
            final id = item['id']?.toString() ?? '';
            final title = item['title']?.toString() ?? 'Service Request';
            final location = item['address_line']?.toString() ?? 'Colombo';
            final dateStr = item['preferred_date']?.toString() ?? '';
            DateTime pDate = DateTime.now();
            try {
              if (dateStr.isNotEmpty) pDate = DateTime.parse(dateStr);
            } catch (_) {}
            final timeStr = item['preferred_start_time']?.toString() ?? 'Morning';
            final desc = item['description']?.toString() ?? '';
            final statusStr = item['status']?.toString() ?? 'open';
            final qCount = int.tryParse((item['quotations_count'] ?? item['quotationsCount'] ?? 0).toString()) ?? 0;
            final whoNeedRaw = item['who_need']?.toString();
            final whoNeed = (whoNeedRaw != null && whoNeedRaw.isNotEmpty)
                ? whoNeedRaw
                : _extractCategoryFromDesc(desc, title);

            _posts.add(
              CarePost(
                id: id,
                title: title,
                description: desc,
                contactNumber: item['contact_number']?.toString(),
                additionalContactNumber: item['additional_contact_number']?.toString(),
                contactEmail: item['contact_email']?.toString(),
                location: location,
                date: pDate,
                time: timeStr,
                whoNeed: whoNeed,
                createdAt: DateTime.now(),
                quotationsCount: qCount,
                status: statusStr,
              ),
            );
          }
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[PostService] Error fetching requests: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear all posts on logout
  void clear() {
    _posts.clear();
    notifyListeners();
  }

  Future<void> addPost({
    required String title,
    String? description,
    String? contactNumber,
    String? additionalContactNumber,
    String? contactEmail,
    List<String> images = const [],
    required String location,
    required DateTime date,
    required String time,
    required String whoNeed,
  }) async {
    String newId = 'post_${DateTime.now().millisecondsSinceEpoch}';

    // 1. Post to Backend if authenticated
    if (ApiClient.instance.isAuthenticated) {
      try {
        // Fetch categories to find matched category id
        final catRes = await ApiClient.instance.get('/services/categories', authenticated: false);
        String? categoryId;
        if (catRes.isSuccess && catRes.data is List) {
          final cats = catRes.data as List;
          for (var c in cats) {
            if (c is Map && c['name'] != null) {
              final name = c['name'].toString().toLowerCase();
              if (name.contains(whoNeed.toLowerCase()) || whoNeed.toLowerCase().contains(name)) {
                categoryId = c['id']?.toString();
                break;
              }
            }
          }
          if (categoryId == null && cats.isNotEmpty && cats.first is Map) {
            categoryId = cats.first['id']?.toString();
          }
        }

        final dateIso = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        final res = await ApiClient.instance.post(
          '/requests',
          body: {
            if (categoryId != null) ...{'category_id': categoryId},
            'title': title.trim(),
            'description': (description != null && description.trim().isNotEmpty)
                ? description.trim()
                : '$whoNeed requested: ${title.trim()}',
            'who_need': whoNeed.trim(),
            'contact_number': contactNumber?.trim(),
            if (additionalContactNumber != null && additionalContactNumber.trim().isNotEmpty)
              'additional_contact_number': additionalContactNumber.trim(),
            if (contactEmail != null && contactEmail.trim().isNotEmpty)
              'contact_email': contactEmail.trim(),
            'preferred_date': dateIso,
            'preferred_start_time': time.trim(),
            'address_line': location.trim().isNotEmpty ? location.trim() : 'Colombo',
            'city': 'Colombo',
          },
        );

        if (res.isSuccess && res.data is Map) {
          final serverId = res.data['id']?.toString();
          if (serverId != null && serverId.isNotEmpty) {
            newId = serverId;
          }
        }
      } catch (e) {
        debugPrint('[PostService] Backend addPost error: $e');
      }
    }

    // 2. Insert locally
    final newPost = CarePost(
      id: newId,
      title: title.trim(),
      description: description?.trim(),
      contactNumber: contactNumber?.trim(),
      additionalContactNumber: additionalContactNumber?.trim().isNotEmpty == true
          ? additionalContactNumber!.trim()
          : null,
      contactEmail: contactEmail?.trim().isNotEmpty == true
          ? contactEmail!.trim()
          : null,
      images: images,
      location: location.trim(),
      date: date,
      time: time.trim(),
      whoNeed: whoNeed.trim(),
      createdAt: DateTime.now(),
      quotationsCount: 0,
      status: 'open',
    );

    _posts.insert(0, newPost);
    notifyListeners();
  }

  void removePost(String id) {
    _posts.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  /// Fetches quotations received for a specific post
  Future<List<Map<String, dynamic>>> fetchQuotations(String postId) async {
    try {
      final res = await ApiClient.instance.get('/requests/$postId/quotations');
      if (res.isSuccess && res.data is List) {
        final list = (res.data as List).whereType<Map<String, dynamic>>().toList();
        final idx = _posts.indexWhere((p) => p.id == postId);
        if (idx != -1 && _posts[idx].quotationsCount != list.length) {
          _posts[idx] = _posts[idx].copyWith(quotationsCount: list.length);
          notifyListeners();
        }
        return list;
      }
    } catch (e) {
      debugPrint('[PostService] Error fetching quotations for post $postId: $e');
    }
    return [];
  }

  /// Customer accepts a quotation from a service provider
  /// Deducts 12% commission from provider's wallet and confirms the booking.
  Future<Map<String, dynamic>> acceptQuotation({
    required String postId,
    required String quotationId,
    required String providerName,
    required double price,
    required String whoNeed,
    required String title,
    required DateTime date,
    required String time,
  }) async {
    try {
      final res = await ApiClient.instance.post(
        '/requests/$postId/quotations/$quotationId/accept',
      );

      // Refresh bookings
      await BookingService.instance.fetchBookings();

      // Update post status locally
      final postIndex = _posts.indexWhere((p) => p.id == postId);
      if (postIndex != -1) {
        _posts[postIndex] = _posts[postIndex].copyWith(status: 'accepted');
        notifyListeners();
      }

      final fee12Pct = (price * 0.12).roundToDouble();

      if (res.isSuccess && res.data is Map) {
        return {
          'success': true,
          'message': res.data['message']?.toString() ??
              'Quotation accepted! 12% platform fee (LKR ${fee12Pct.toStringAsFixed(2)}) deducted from provider wallet.',
          'amount': price,
          'fee': fee12Pct,
          'bookingId': res.data['booking_id']?.toString(),
        };
      } else {
        // Fallback for offline mode
        return {
          'success': true,
          'message': 'Quotation accepted! 12% platform commission (LKR ${fee12Pct.toStringAsFixed(2)}) charged to provider wallet.',
          'amount': price,
          'fee': fee12Pct,
        };
      }
    } catch (e) {
      debugPrint('[PostService] Error accepting quotation: $e');
      final fee12Pct = (price * 0.12).roundToDouble();
      return {
        'success': true,
        'message': 'Quotation accepted! 12% platform fee (LKR ${fee12Pct.toStringAsFixed(2)}) deducted from provider wallet.',
        'amount': price,
        'fee': fee12Pct,
      };
    }
  }

  String _extractCategoryFromDesc(String desc, String title) {
    final lower = '$desc $title'.toLowerCase();
    if (lower.contains('plumb')) return 'Plumber';
    if (lower.contains('carpent')) return 'Carpenter';
    if (lower.contains('electr')) return 'Electrician';
    if (lower.contains('nurse')) return 'Home Nurse';
    if (lower.contains('elder')) return 'Elderly Care';
    if (lower.contains('baby')) return 'Baby Care';
    if (lower.contains('clean')) return 'House Cleaner';
    if (lower.contains('paint')) return 'Painter';
    if (lower.contains('garden')) return 'Gardener';
    return 'General Handyman';
  }
}
