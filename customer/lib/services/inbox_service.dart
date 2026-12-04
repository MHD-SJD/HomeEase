import 'package:flutter/material.dart';
import 'api_client.dart';

/// Model representing a live notification stored in PostgreSQL
class InboxMessage {
  final String id;
  final String senderName;
  final String senderRole;
  final String category;
  final String message;
  final String time;
  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  bool isRead;

  InboxMessage({
    required this.id,
    required this.senderName,
    required this.senderRole,
    required this.category,
    required this.message,
    required this.time,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    this.isRead = false,
  });
}

/// Central singleton service managing incoming user notifications strictly from PostgreSQL
class InboxService extends ChangeNotifier {
  static final InboxService instance = InboxService._();
  InboxService._() {
    fetchNotifications();
  }

  final List<InboxMessage> _messages = [];
  bool _isLoading = false;

  List<InboxMessage> get messages => List.unmodifiable(_messages);
  int get unreadCount => _messages.where((m) => !m.isRead).length;
  bool get isLoading => _isLoading;

  static String _formatRelativeTime(String? iso) {
    if (iso == null || iso.isEmpty) return 'Recent';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return 'Recent';
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  /// Sync live notifications strictly from PostgreSQL Backend API (`/notifications`)
  Future<void> fetchNotifications() async {
    await ApiClient.instance.ensureInitialized();
    if (!ApiClient.instance.isAuthenticated) return;
    _isLoading = true;
    notifyListeners();

    try {
      final res = await ApiClient.instance.get('/notifications');
      if (res.isSuccess && res.data is List) {
        final list = res.data as List;
        _messages.clear();
        for (var item in list) {
          if (item is Map) {
            final id = item['id']?.toString() ?? '';
            final title = item['title']?.toString() ?? 'HomeEase Notification';
            final body = item['body']?.toString() ?? '';
            final type = (item['type'] ?? 'system').toString().toLowerCase();
            final isRead = item['is_read'] == true;
            final createdStr = item['created_at']?.toString();

            IconData icn = Icons.notifications_active_rounded;
            Color bg = const Color(0xFFE8F8F8);
            Color fg = const Color(0xFF2BAAAA);
            String cat = 'System';
            String role = 'System Update';

            if (type == 'booking') {
              icn = Icons.calendar_month_rounded;
              bg = const Color(0xFFE9F5EC);
              fg = const Color(0xFF2E7D45);
              cat = 'Caregivers';
              role = 'Booking Update';
            } else if (type == 'emergency') {
              icn = Icons.emergency_share_rounded;
              bg = const Color(0xFFFFECEF);
              fg = const Color(0xFFE53935);
              cat = 'System';
              role = 'SOS Safety Response';
            }

            _messages.add(
              InboxMessage(
                id: id,
                senderName: title,
                senderRole: role,
                category: cat,
                message: body,
                time: _formatRelativeTime(createdStr),
                icon: icn,
                iconBg: bg,
                iconFg: fg,
                isRead: isRead,
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('[InboxService] Error fetching notifications: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mark single notification as read in PostgreSQL
  Future<void> markAsRead(String id) async {
    final index = _messages.indexWhere((m) => m.id == id);
    if (index != -1 && !_messages[index].isRead) {
      _messages[index].isRead = true;
      notifyListeners();
    }

    if (ApiClient.instance.isAuthenticated && id.contains('-')) {
      try {
        await ApiClient.instance.post('/notifications/$id/read');
      } catch (e) {
        debugPrint('[InboxService] Backend markAsRead error: $e');
      }
    }
  }

  /// Mark all notifications as read in PostgreSQL
  Future<void> markAllAsRead() async {
    bool changed = false;
    for (var m in _messages) {
      if (!m.isRead) {
        m.isRead = true;
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
      if (ApiClient.instance.isAuthenticated) {
        try {
          await ApiClient.instance.post('/notifications/read-all');
        } catch (e) {
          debugPrint('[InboxService] Backend markAllAsRead error: $e');
        }
      }
    }
  }

  /// Delete notification in PostgreSQL
  Future<void> deleteMessage(String id) async {
    _messages.removeWhere((m) => m.id == id);
    notifyListeners();
    if (ApiClient.instance.isAuthenticated && id.contains('-')) {
      try {
        await ApiClient.instance.delete('/notifications/$id');
      } catch (e) {
        debugPrint('[InboxService] Backend deleteMessage error: $e');
      }
    }
  }

  /// Add notification locally & refresh from DB
  void addMessage({
    required String senderName,
    required String senderRole,
    required String category,
    required String message,
    IconData icon = Icons.notifications_active_rounded,
    Color iconBg = const Color(0xFFE8F8F8),
    Color iconFg = const Color(0xFF2BAAAA),
  }) {
    _messages.insert(
      0,
      InboxMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        senderName: senderName,
        senderRole: senderRole,
        category: category,
        message: message,
        time: 'Just now',
        icon: icon,
        iconBg: iconBg,
        iconFg: iconFg,
        isRead: false,
      ),
    );
    notifyListeners();
    fetchNotifications();
  }
}
