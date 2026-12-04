import 'package:flutter/material.dart';

/// The dashboard's compact welcome panel and live availability controls.
class DashboardHeader extends StatelessWidget {
  final String name;
  final String role;
  final bool verified;
  final bool online;
  final bool immediate;
  final VoidCallback onProfile;
  final VoidCallback onManage;
  final VoidCallback onLanguage;
  final VoidCallback onLogout;
  final ValueChanged<bool> onImmediateChanged;
  final VoidCallback? onSimulateQuickJob;

  const DashboardHeader({
    super.key,
    required this.name,
    required this.role,
    required this.verified,
    required this.online,
    required this.immediate,
    required this.onProfile,
    required this.onManage,
    required this.onLanguage,
    required this.onLogout,
    required this.onImmediateChanged,
    this.onSimulateQuickJob,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF009B69), Color(0xFF005444), Color(0xFF073B32)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF005444).withValues(alpha: .18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -99,
            left: -45,
            child: Container(
              width: 310,
              height: 130,
              decoration: const BoxDecoration(
                color: Color(0xFFD9EFE5),
                borderRadius: BorderRadius.all(Radius.elliptical(180, 75)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 46, 14, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: const Color(0xFFD8F8E4),
                          child: Text(
                            name.isEmpty
                                ? 'P'
                                : name.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              color: Color(0xFF087957),
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: online
                                  ? const Color(0xFF2DE47C)
                                  : Colors.grey,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Welcome back,',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (verified) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  color: Color(0xFF2DE47C),
                                  size: 16,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            role,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFC3E2D7),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Account options',
                      icon: const Icon(
                        Icons.more_horiz_rounded,
                        color: Colors.white,
                      ),
                      onSelected: (value) {
                        switch (value) {
                          case 'profile':
                            onProfile();
                          case 'language':
                            onLanguage();
                          case 'logout':
                            onLogout();
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'profile',
                          child: Text('My Profile'),
                        ),
                        PopupMenuItem(
                          value: 'language',
                          child: Text('Change Language'),
                        ),
                        PopupMenuItem(value: 'logout', child: Text('Sign Out')),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.only(
                    left: 10,
                    right: 4,
                    top: 3,
                    bottom: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 7,
                        color: online
                            ? const Color(0xFF2DE47C)
                            : Colors.white54,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          online
                              ? 'Active – Receiving Customer Orders'
                              : 'Offline – Orders paused',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onManage,
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFD9EFE5),
                          foregroundColor: const Color(0xFF164C3D),
                          minimumSize: const Size(0, 28),
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Manage Status',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 7, 4, 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3D6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFBF35), Color(0xFFFF8200)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.bolt_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              immediate
                                  ? 'Immediate Works ACTIVE'
                                  : 'Immediate Works OFF',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF182C26),
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Prioritize your service for urgent requests',
                              style: TextStyle(
                                fontSize: 9,
                                color: Color(0xFF9D5A13),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onSimulateQuickJob != null)
                        TextButton.icon(
                          onPressed: onSimulateQuickJob,
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFFEA580C),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 28),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.bolt_rounded, size: 13),
                          label: const Text(
                            'Test Quick Job',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      Switch(
                        value: immediate,
                        onChanged: onImmediateChanged,
                        activeTrackColor: const Color(0xFF22C55E),
                        activeThumbColor: Colors.white,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardShortcut extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const DashboardShortcut({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF173E32).withValues(alpha: .06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Color.lerp(Colors.white, color, .06),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 3),
              child: Column(
                children: [
                  Icon(icon, color: color, size: 25),
                  const SizedBox(height: 7),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF192F28),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
