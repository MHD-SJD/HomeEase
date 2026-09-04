import 'package:flutter/material.dart';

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
  PostService._();

  final List<CarePost> _posts = [];

  List<CarePost> get posts => List.unmodifiable(_posts);

  bool get hasPosts => _posts.isNotEmpty;

  void addPost({
    required String title,
    required String location,
    required DateTime date,
    required String time,
    required String whoNeed,
  }) {
    final newPost = CarePost(
      id: 'post_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      location: location.trim(),
      date: date,
      time: time.trim(),
      whoNeed: whoNeed.trim(),
      createdAt: DateTime.now(),
    );

    // Insert at the beginning so newest posts show first
    _posts.insert(0, newPost);
    notifyListeners();
  }

  void removePost(String id) {
    _posts.removeWhere((p) => p.id == id);
    notifyListeners();
  }
}
