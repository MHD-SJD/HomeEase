import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/inbox_service.dart';
import '../services/theme_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Dynamic Design Tokens via ThemeService
// ─────────────────────────────────────────────────────────────────────────────
Color get _kBg          => ThemeService.instance.bg;
Color get _kCard        => ThemeService.instance.card;
Color get _kText        => ThemeService.instance.text;
Color get _kSubtext     => ThemeService.instance.subtext;
Color get _kBorder      => ThemeService.instance.border;
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kThemeGreen  = Color(0xFF1B4D3E);
const _kMint        = Color(0xFF3ED8B4);
const _kRed         = Color(0xFFE53935);

class InboxPage extends StatefulWidget {
  const InboxPage({super.key});

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  String _selectedFilter = 'All'; // 'All', 'Unread', 'Caregivers', 'System'

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<InboxMessage> _getFilteredMessages(List<InboxMessage> all) {
    if (_selectedFilter == 'Unread') {
      return all.where((m) => !m.isRead).toList();
    } else if (_selectedFilter == 'Caregivers') {
      return all.where((m) => m.category != 'System').toList();
    } else if (_selectedFilter == 'System') {
      return all.where((m) => m.category == 'System').toList();
    }
    return all;
  }

  void _showMessageDetail(InboxMessage msg) {
    InboxService.instance.markAsRead(msg.id);
    HapticFeedback.lightImpact();

    final TextEditingController replyCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: _kCard,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag Handle
                  Center(
                    child: Container(
                      width: 44,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Sender Header
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: msg.iconBg,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(msg.icon, color: msg.iconFg, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg.senderName,
                              style: TextStyle(
                                color: _kText,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              msg.senderRole,
                              style: TextStyle(
                                color: _kSubtext,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _kBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          msg.time,
                          style: TextStyle(color: _kSubtext, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),
                  Divider(color: _kBorder, height: 1),
                  const SizedBox(height: 18),

                  // Message Content
                  Text(
                    msg.message,
                    style: TextStyle(
                      color: _kText,
                      fontSize: 14.5,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Quick Reply Chips
                  Text(
                    'Quick Replies',
                    style: TextStyle(
                      color: _kSubtext,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      'Thank you!',
                      'Sounds good, see you!',
                      'Please confirm time',
                      'OK, perfect',
                    ].map((text) {
                      return GestureDetector(
                        onTap: () {
                          replyCtrl.text = text;
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _kBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _kBorder),
                          ),
                          child: Text(
                            text,
                            style: TextStyle(color: _kText, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 18),

                  // Reply Input Row
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: _kBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _kBorder),
                          ),
                          child: TextField(
                            controller: replyCtrl,
                            decoration: InputDecoration(
                              hintText: 'Type your reply message...',
                              hintStyle: TextStyle(color: _kSubtext, fontSize: 13),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            style: TextStyle(color: _kText, fontSize: 13),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () {
                          if (replyCtrl.text.trim().isNotEmpty) {
                            HapticFeedback.mediumImpact();
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                                    const SizedBox(width: 10),
                                    Text('Reply sent to ${msg.senderName}!'),
                                  ],
                                ),
                                backgroundColor: _kHeaderGreen,
                                duration: const Duration(seconds: 2),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _kHeaderGreen,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeService.instance,
      builder: (context, _) => Scaffold(
        backgroundColor: _kBg,
        body: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: Column(
              children: [
                _buildHeader(),
                _buildFilterChips(),
                Expanded(
                  child: AnimatedBuilder(
                    animation: InboxService.instance,
                    builder: (context, _) {
                      final allMessages = InboxService.instance.messages;
                      final filtered = _getFilteredMessages(allMessages);

                      if (filtered.isEmpty) {
                        return _buildEmptyState();
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                        physics: const BouncingScrollPhysics(),
                        itemCount: filtered.length,
                        separatorBuilder: (_, s) => const SizedBox(height: 12),
                        itemBuilder: (ctx, i) {
                          final msg = filtered[i];
                          return _buildMessageCard(msg);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Header Component ──────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: _kHeaderGreen,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Action Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  const Text(
                    'Inbox & Messages',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  AnimatedBuilder(
                    animation: InboxService.instance,
                    builder: (context, _) {
                      final hasUnread = InboxService.instance.unreadCount > 0;
                      return GestureDetector(
                        onTap: hasUnread
                            ? () {
                                HapticFeedback.mediumImpact();
                                InboxService.instance.markAllAsRead();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('All messages marked as read'),
                                    backgroundColor: _kHeaderGreen,
                                    duration: const Duration(seconds: 2),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                );
                              }
                            : null,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: hasUnread ? 0.22 : 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.done_all_rounded,
                            color: hasUnread ? Colors.white : Colors.white54,
                            size: 20,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Title & Unread Summary Badge
              AnimatedBuilder(
                animation: InboxService.instance,
                builder: (context, _) {
                  final unread = InboxService.instance.unreadCount;
                  return Row(
                    children: [
                      const Text(
                        'Messages & Updates',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (unread > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: _kMint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$unread new',
                            style: const TextStyle(
                              color: _kThemeGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 4),
              Text(
                'Caregiver responses, booking confirmations & updates',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Filter Chips ──────────────────────────────────────────
  Widget _buildFilterChips() {
    final filters = ['All', 'Unread', 'Caregivers', 'System'];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: SizedBox(
        height: 38,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: filters.length,
          separatorBuilder: (_, s) => const SizedBox(width: 8),
          itemBuilder: (ctx, i) {
            final f = filters[i];
            final isSelected = _selectedFilter == f;

            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedFilter = f);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? _kHeaderGreen : _kCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? _kHeaderGreen : _kBorder,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  f,
                  style: TextStyle(
                    color: isSelected ? Colors.white : _kText,
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Single Message Card Tile ──────────────────────────────
  Widget _buildMessageCard(InboxMessage msg) {
    return Dismissible(
      key: Key(msg.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: _kRed.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
      ),
      onDismissed: (direction) {
        InboxService.instance.deleteMessage(msg.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Message from ${msg.senderName} deleted'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      child: GestureDetector(
        onTap: () => _showMessageDetail(msg),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _kCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: msg.isRead
                  ? _kBorder
                  : _kHeaderGreen.withValues(alpha: 0.35),
              width: msg.isRead ? 1.2 : 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: msg.isRead ? 0.03 : 0.06),
                blurRadius: msg.isRead ? 8 : 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Stack(
                alignment: Alignment.topRight,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: msg.iconBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(msg.icon, color: msg.iconFg, size: 24),
                  ),
                  if (!msg.isRead)
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: _kHeaderGreen,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),

              // Info & Message preview
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            msg.senderName,
                            style: TextStyle(
                              color: _kText,
                              fontSize: 15,
                              fontWeight: msg.isRead ? FontWeight.w700 : FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          msg.time,
                          style: TextStyle(
                            color: msg.isRead ? _kSubtext : _kHeaderGreen,
                            fontSize: 11,
                            fontWeight: msg.isRead ? FontWeight.w500 : FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      msg.senderRole,
                      style: TextStyle(
                        color: _kSubtext,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      msg.message,
                      style: TextStyle(
                        color: msg.isRead ? _kText.withValues(alpha: 0.8) : _kText,
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: msg.isRead ? FontWeight.w400 : FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Empty State ───────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: _kHeaderGreen.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mark_email_read_outlined, size: 40, color: _kHeaderGreen),
            ),
            const SizedBox(height: 18),
            Text(
              'No Messages Found',
              style: TextStyle(color: _kText, fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Your incoming messages, caregiver chat and care request responses will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _kSubtext, fontSize: 12.5, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}
