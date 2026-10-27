import 'package:flutter/material.dart';
import 'api_client.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  CarePost — Data Model for User Requested Care / Trade Posts
// ─────────────────────────────────────────────────────────────────────────────
class CarePost {
  final String id;
  final String title;       // What do you need?
  final String location;
  final DateTime date;
  final String time;
  final String whoNeed;     // Caregiver / Trade category (e.g. Plumber, Carpenter)
  final DateTime createdAt;

  CarePost({
    required this.id,
    required this.title,
    required this.location,
    required this.date,
    required this.time,
    required this.whoNeed,
    required this.createdAt,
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

  List<CarePost> get posts => List.unmodifiable(_posts);
  bool get hasPosts => _posts.isNotEmpty;
  bool get isLoading => _isLoading;

  /// Fetch user service requests from Backend API
  Future<void> fetchPosts() async {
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

            _posts.add(
              CarePost(
                id: id,
                title: title,
                location: location,
                date: pDate,
                time: timeStr,
                whoNeed: _extractCategoryFromDesc(desc, title),
                createdAt: DateTime.now(),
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

  Future<void> addPost({
    required String title,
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

        if (categoryId != null) {
          final dateIso = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
          final res = await ApiClient.instance.post(
            '/requests',
            body: {
              'category_id': categoryId,
              'title': title.trim(),
              'description': '$whoNeed requested: ${title.trim()}',
              'preferred_date': dateIso,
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
        }
      } catch (e) {
        debugPrint('[PostService] Backend addPost error: $e');
      }
    }

    // 2. Insert locally
    final newPost = CarePost(
      id: newId,
      title: title.trim(),
      location: location.trim(),
      date: date,
      time: time.trim(),
      whoNeed: whoNeed.trim(),
      createdAt: DateTime.now(),
    );

    _posts.insert(0, newPost);
    notifyListeners();
  }

  void removePost(String id) {
    _posts.removeWhere((p) => p.id == id);
    notifyListeners();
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
