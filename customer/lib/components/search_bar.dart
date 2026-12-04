import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../pages/peoples_page.dart';
import '../pages/caregiver_detail_page.dart';
import '../services/api_client.dart';
import '../services/theme_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Dynamic Design Tokens
// ─────────────────────────────────────────────────────────────────────────────
Color get _kBg => ThemeService.instance.bg;
Color get _kCard => ThemeService.instance.card;
Color get _kText => ThemeService.instance.text;
Color get _kSubtext => ThemeService.instance.subtext;
const _kHeaderGreen = Color(0xFF2D6A4F);

/// Reusable SearchBar Component that allows users to search services and displays
/// matching caregiver/service members with live interactive results.
class CareSearchBar extends StatefulWidget {
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<CaregiverPerson>? onMemberSelected;
  final bool isExpandableModal;

  const CareSearchBar({
    super.key,
    this.hintText = 'Search for a service (e.g. Plumbing, Cleaning...)',
    this.onChanged,
    this.onMemberSelected,
    this.isExpandableModal = true,
  });

  @override
  State<CareSearchBar> createState() => _CareSearchBarState();
}

class _CareSearchBarState extends State<CareSearchBar> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openSearchModal(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ServiceSearchModal(
        initialQuery: _searchCtrl.text,
        hintText: widget.hintText,
        onMemberSelected: widget.onMemberSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.isExpandableModal ? () => _openSearchModal(context) : null,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 21),
            const SizedBox(width: 10),
            Expanded(
              child: widget.isExpandableModal
                  ? Text(
                      _searchCtrl.text.isNotEmpty ? _searchCtrl.text : widget.hintText,
                      style: TextStyle(
                        color: _searchCtrl.text.isNotEmpty ? _kText : const Color(0xFF94A3B8),
                        fontSize: 13,
                        fontWeight: _searchCtrl.text.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : TextField(
                      controller: _searchCtrl,
                      onChanged: widget.onChanged,
                      decoration: InputDecoration(
                        hintText: widget.hintText,
                        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: TextStyle(color: _kText, fontSize: 13),
                    ),
            ),
            if (_searchCtrl.text.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF64748B)),
                onPressed: () {
                  setState(() => _searchCtrl.clear());
                  if (widget.onChanged != null) widget.onChanged!('');
                },
              )
            else
              const Icon(Icons.tune_rounded, color: Color(0xFF64748B), size: 20),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Full Interactive Live Service Search Modal
// ─────────────────────────────────────────────────────────────────────────────
class _ServiceSearchModal extends StatefulWidget {
  final String initialQuery;
  final String hintText;
  final ValueChanged<CaregiverPerson>? onMemberSelected;

  const _ServiceSearchModal({
    required this.initialQuery,
    required this.hintText,
    this.onMemberSelected,
  });

  @override
  State<_ServiceSearchModal> createState() => _ServiceSearchModalState();
}

class _ServiceSearchModalState extends State<_ServiceSearchModal> {
  late final TextEditingController _queryCtrl;
  String _query = '';
  List<CaregiverPerson> _liveProviders = [];

  final List<String> _quickCategories = [
    'Home Cleaning',
    'Plumber',
    'Electrician',
    'Carpenter',
    'Home Nurse',
    'Elderly Care',
    'Baby Care',
    'Painter',
    'AC Servicing',
    'Landscaping',
  ];

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _queryCtrl = TextEditingController(text: widget.initialQuery);
    _loadProvidersFromDb();
  }

  Future<void> _loadProvidersFromDb() async {
    try {
      final res = await ApiClient.instance.get('/profiles/providers', authenticated: false);
      if (res.isSuccess && res.data is List) {
        final list = res.data as List;
        final parsed = <CaregiverPerson>[];
        for (final item in list) {
          if (item is Map) {
            final firstName = item['first_name']?.toString() ?? '';
            final lastName = item['last_name']?.toString() ?? '';
            final name = '$firstName $lastName'.trim();
            final headline = item['headline']?.toString() ?? 'Home Specialist';
            final cat = item['category']?.toString() ?? 'General';
            final city = item['city']?.toString() ?? 'Colombo';
            final rating = (item['rating'] as num?)?.toDouble() ?? 5.0;
            final reviews = (item['review_count'] as num?)?.toInt() ?? 0;
            final exp = (item['years_of_experience'] as num?)?.toInt() ?? 3;
            final rate = (item['hourly_rate'] as num?)?.toDouble() ?? 3500.0;
            final isBusy = item['is_busy'] == true;
            parsed.add(
              CaregiverPerson(
                profileId: item['profile_id']?.toString(),
                name: name,
                role: headline,
                category: cat,
                rating: rating,
                reviewsCount: reviews,
                experience: '$exp+ yrs exp',
                location: city,
                rate: 'LKR ${rate.toStringAsFixed(0)}/session',
                isAvailable: !isBusy,
                tags: const ['Verified', 'Top Rated'],
                avatarIcon: Icons.verified_user_rounded,
                avatarGradient: const [Color(0xFF2BAAAA), Color(0xFF1A3C5E)],
                isBusy: isBusy,
                busyReason: item['busy_reason']?.toString(),
                availabilityStatus: item['availability_status']?.toString() ?? 'Free',
              ),
            );
          }
        }
        if (mounted) {
          setState(() => _liveProviders = parsed);
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  List<CaregiverPerson> get _matchedMembers {
    if (_query.trim().isEmpty) {
      return _liveProviders;
    }

    final q = _query.trim().toLowerCase();
    return _liveProviders.where((p) {
      final nameMatch = p.name.toLowerCase().contains(q);
      final categoryMatch = p.category.toLowerCase().contains(q);
      final roleMatch = p.role.toLowerCase().contains(q);
      final locationMatch = p.location.toLowerCase().contains(q);
      final tagMatch = p.tags.any((t) => t.toLowerCase().contains(q));

      return nameMatch || categoryMatch || roleMatch || locationMatch || tagMatch;
    }).toList();
  }

  void _onSelectMember(CaregiverPerson member) {
    Navigator.pop(context);
    if (widget.onMemberSelected != null) {
      widget.onMemberSelected!(member);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CaregiverDetailPage(caregiver: member),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matchedMembers;
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      margin: EdgeInsets.only(top: topPadding + 10),
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag Handle
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 12),

          // Header Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: _kCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _kHeaderGreen.withValues(alpha: 0.25), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: _kHeaderGreen, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _queryCtrl,
                            autofocus: true,
                            onChanged: (val) => setState(() => _query = val),
                            style: TextStyle(
                              color: _kText,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              hintText: widget.hintText,
                              hintStyle: TextStyle(color: _kSubtext, fontSize: 13),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_query.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _queryCtrl.clear();
                              setState(() => _query = '');
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.grey.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.close_rounded, size: 16, color: _kText),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: _kHeaderGreen,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Quick Filter Chips Row
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _quickCategories.length,
              separatorBuilder: (_, s) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final cat = _quickCategories[i];
                final isSelected = _query.toLowerCase() == cat.toLowerCase();

                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (isSelected) {
                        _query = '';
                        _queryCtrl.clear();
                      } else {
                        _query = cat;
                        _queryCtrl.text = cat;
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? _kHeaderGreen : _kCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? _kHeaderGreen : const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        color: isSelected ? Colors.white : _kText,
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          // Search Results Header Count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _query.isEmpty
                      ? 'All Available Service Members (${matches.length})'
                      : 'Found ${matches.length} Members for "$_query"',
                  style: TextStyle(
                    color: _kText,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // Members List
          Expanded(
            child: matches.isEmpty
                ? _buildEmptyState()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                    physics: const BouncingScrollPhysics(),
                    itemCount: matches.length,
                    separatorBuilder: (_, s) => const SizedBox(height: 12),
                    itemBuilder: (ctx, i) {
                      final member = matches[i];
                      return _MemberSearchResultCard(
                        member: member,
                        onTap: () => _onSelectMember(member),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _kHeaderGreen.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 38,
                color: _kHeaderGreen,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Members Found for "$_query"',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _kText,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Try searching with a different service like "Cleaning", "Sofa", or "Deep Cleaning"',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _kSubtext,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Member Search Result Card Component
// ─────────────────────────────────────────────────────────────────────────────
class _MemberSearchResultCard extends StatelessWidget {
  final CaregiverPerson member;
  final VoidCallback onTap;

  const _MemberSearchResultCard({
    required this.member,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEAEFF5), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: member.avatarGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: member.avatarGradient.first.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(member.avatarIcon, color: Colors.white, size: 26),
            ),

            const SizedBox(width: 14),

            // Member Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          member.name,
                          style: TextStyle(
                            color: _kText,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4E4),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, size: 13, color: Color(0xFFE09000)),
                            const SizedBox(width: 3),
                            Text(
                              '${member.rating}',
                              style: const TextStyle(
                                color: Color(0xFFE09000),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    member.role,
                    style: TextStyle(
                      color: _kSubtext,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _kHeaderGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          member.category,
                          style: const TextStyle(
                            color: _kHeaderGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.location_on_outlined, size: 13, color: _kSubtext),
                      const SizedBox(width: 2),
                      Text(
                        member.location,
                        style: TextStyle(
                          color: _kSubtext,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: _kSubtext, size: 22),
          ],
        ),
      ),
    );
  }
}
