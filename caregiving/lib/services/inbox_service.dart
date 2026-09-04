import 'package:flutter/material.dart';

/// Model representing an incoming chat message or care notification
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

/// Central singleton service managing incoming user messages and notifications
class InboxService extends ChangeNotifier {
  static final InboxService instance = InboxService._();
  InboxService._() {
    _initializeDefaultMessages();
  }

  final List<InboxMessage> _messages = [];

  List<InboxMessage> get messages => List.unmodifiable(_messages);

  int get unreadCount => _messages.where((m) => !m.isRead).length;

  void _initializeDefaultMessages() {
    _messages.addAll([
      InboxMessage(
        id: 'msg_1',
        senderName: 'Sanduni Fernando',
        senderRole: 'Senior Home Cleaning Specialist',
        category: 'Home Cleaning',
        message: 'Hello! I have confirmed your Home Cleaning appointment for tomorrow at 10:00 AM. I will bring all necessary eco-friendly dusting & mopping supplies. See you soon!',
        time: 'Just now',
        icon: Icons.cleaning_services_rounded,
        iconBg: const Color(0xFFE8F8F8),
        iconFg: const Color(0xFF2BAAAA),
        isRead: false,
      ),
      InboxMessage(
        id: 'msg_2',
        senderName: 'Kamal Perera',
        senderRole: 'Kitchen & Appliance Deep Cleaner',
        category: 'Kitchen Cleaning',
        message: 'Hi there! Just checking if you need specialized degreasing for your oven and chimney exhaust as well?',
        time: '25m ago',
        icon: Icons.kitchen_rounded,
        iconBg: const Color(0xFFFFECEF),
        iconFg: const Color(0xFFE85D7A),
        isRead: false,
      ),
      InboxMessage(
        id: 'msg_3',
        senderName: 'Dr. Anoma Jayasinghe',
        senderRole: 'Deep Cleaning & Sanitization Expert',
        category: 'Deep Cleaning',
        message: 'Your full house sanitization request has been successfully scheduled. Our team is prepared.',
        time: '2h ago',
        icon: Icons.sanitizer_rounded,
        iconBg: const Color(0xFFEEECFF),
        iconFg: const Color(0xFF6C63FF),
        isRead: false,
      ),
      InboxMessage(
        id: 'msg_4',
        senderName: 'CareConnect Support',
        senderRole: 'Customer Care & Updates',
        category: 'System',
        message: 'Welcome to CareConnect! You can now easily find verified caregivers and book home services instantly.',
        time: 'Yesterday',
        icon: Icons.verified_user_rounded,
        iconBg: const Color(0xFFE9F5EC),
        iconFg: const Color(0xFF2E7D45),
        isRead: true,
      ),
    ]);
  }

  /// Mark single message as read
  void markAsRead(String id) {
    final index = _messages.indexWhere((m) => m.id == id);
    if (index != -1 && !_messages[index].isRead) {
      _messages[index].isRead = true;
      notifyListeners();
    }
  }

  /// Mark all messages as read
  void markAllAsRead() {
    bool changed = false;
    for (var m in _messages) {
      if (!m.isRead) {
        m.isRead = true;
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  /// Delete message
  void deleteMessage(String id) {
    _messages.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  /// Add new incoming message
  void addMessage({
    required String senderName,
    required String senderRole,
    required String category,
    required String message,
    IconData icon = Icons.chat_bubble_outline_rounded,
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
  }
}
