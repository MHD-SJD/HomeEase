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
          colors: [Color(0xFF0B132B), Color(0xFF1C2541), Color(0xFF3A506B)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B132B).withValues(alpha: .22),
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
              decoration: BoxDecoration(
                color: const Color(0xFF5BC0DE).withValues(alpha: 0.14),
                borderRadius: const BorderRadius.all(Radius.elliptical(180, 75)),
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
                          backgroundColor: const Color(0xFFEAF6FA),
                          child: Text(
                            name.isEmpty
                                ? 'P'
                                : name.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              color: Color(0xFF0B132B),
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
                                  ? const Color(0xFF5BC0DE)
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
                                  color: Color(0xFF5BC0DE),
                                  size: 16,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              role,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFF4D6B0),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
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
                          case 'manage':
                            onManage();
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
                          value: 'manage',
                          child: Text('Manage Availability'),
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
                const SizedBox(height: 16),
                // Single sleek status + Immediate Works bar (matching photo)
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: onManage,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: online
                                      ? const Color(0xFFFFD35B)
                                      : Colors.white54,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    '${online ? 'Active' : 'Offline'} • ${immediate ? 'Immediate Works' : 'Immediate Off'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Switch(
                        value: immediate,
                        onChanged: onImmediateChanged,
                        activeTrackColor: const Color(0xFFD97706),
                        activeThumbColor: Colors.white,
                        inactiveTrackColor: Colors.white24,
                        inactiveThumbColor: Colors.white,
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
