import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_client.dart';
import '../services/theme_service.dart';
import '../services/user_service.dart';

class ReviewActivity {
  final String id;
  final String providerProfileId;
  final String providerName;
  final String providerCategory;
  final String providerCity;
  final double providerAvgRating;
  final int providerReviewCount;
  final String providerAvatar;
  final String jobTitle;
  final String jobCategory;
  final String jobDate;
  final String customerName;
  final double rating;
  final String comment;
  final String reviewedAt;

  const ReviewActivity({
    required this.id,
    required this.providerProfileId,
    required this.providerName,
    required this.providerCategory,
    required this.providerCity,
    required this.providerAvgRating,
    required this.providerReviewCount,
    required this.providerAvatar,
    required this.jobTitle,
    required this.jobCategory,
    required this.jobDate,
    required this.customerName,
    required this.rating,
    required this.comment,
    required this.reviewedAt,
  });

  factory ReviewActivity.fromJson(Map<String, dynamic> json) {
    return ReviewActivity(
      id: (json['id'] ?? '').toString(),
      providerProfileId: (json['providerProfileId'] ?? '').toString(),
      providerName: (json['providerName'] ?? 'Service Provider').toString(),
      providerCategory: (json['providerCategory'] ?? 'Home Service').toString(),
      providerCity: (json['providerCity'] ?? 'Colombo').toString(),
      providerAvgRating: (json['providerAvgRating'] as num?)?.toDouble() ?? 5.0,
      providerReviewCount: (json['providerReviewCount'] as num?)?.toInt() ?? 0,
      providerAvatar: (json['providerAvatar'] ?? '').toString(),
      jobTitle: (json['jobTitle'] ?? 'Home Service').toString(),
      jobCategory: (json['jobCategory'] ?? 'General').toString(),
      jobDate: (json['jobDate'] ?? '').toString(),
      customerName: (json['customerName'] ?? 'Customer').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      comment: (json['comment'] ?? '').toString(),
      reviewedAt: (json['reviewedAt'] ?? '').toString(),
    );
  }
}

class ActivitiesPage extends StatefulWidget {
  const ActivitiesPage({super.key});

  @override
  State<ActivitiesPage> createState() => _ActivitiesPageState();
}

class _ActivitiesPageState extends State<ActivitiesPage> {
  static const _kHeaderGreen = Color(0xFF2D6A4F);
  static const _kGold = Color(0xFFF59E0B);

  final TextEditingController _searchController = TextEditingController();
  List<ReviewActivity> _activities = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  String _ratingFilter = 'All'; // 'All', '5.0', '4.0+'

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    _fetchActivities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchActivities() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await ApiClient.instance.ensureInitialized();
      final res = await ApiClient.instance.get(
        '/profiles/reviews/activities',
        authenticated: false,
      );
      if (res.isSuccess && res.data is List) {
        final parsed = (res.data as List)
            .whereType<Map>()
            .map((e) => ReviewActivity.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (mounted) {
          setState(() {
            _activities = parsed;
            _isLoading = false;
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          _errorMessage = res.errorMessage ?? 'Could not load activities.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Unable to connect to server.';
          _isLoading = false;
        });
      }
    }
  }

  List<ReviewActivity> get _filteredActivities {
    final q = _searchQuery.toLowerCase().trim();
    return _activities.where((a) {
      final matchesRating = switch (_ratingFilter) {
        '5.0' => a.rating >= 4.9,
        '4.0+' => a.rating >= 4.0,
        _ => true,
      };
      final matchesQuery =
          q.isEmpty ||
          a.providerName.toLowerCase().contains(q) ||
          a.providerCategory.toLowerCase().contains(q) ||
          a.jobTitle.toLowerCase().contains(q) ||
          a.comment.toLowerCase().contains(q) ||
          a.providerCity.toLowerCase().contains(q);
      return matchesRating && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final bg = ThemeService.instance.bg;
    final card = ThemeService.instance.card;
    final text = ThemeService.instance.text;
    final subtext = ThemeService.instance.subtext;
    final border = ThemeService.instance.border;
    final filtered = _filteredActivities;

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          // Header
          Container(
            decoration: const BoxDecoration(
              color: _kHeaderGreen,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                          'Activities',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        GestureDetector(
                          onTap: _fetchActivities,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.refresh_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Provider Ratings & Feedback',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Completed jobs, verified provider details & customer reviews',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Search & Filter Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: TextStyle(color: text, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search provider, job performed, or feedback...',
                    hintStyle: TextStyle(color: subtext, fontSize: 12.5),
                    prefixIcon: Icon(Icons.search_rounded, color: subtext, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, color: subtext, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: card,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: ['All', '5.0', '4.0+'].map((f) {
                    final selected = _ratingFilter == f;
                    final label = f == 'All' ? 'All Reviews' : '$f ★';
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(label),
                        selected: selected,
                        selectedColor: _kHeaderGreen,
                        backgroundColor: card,
                        labelStyle: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : text,
                        ),
                        side: BorderSide(color: selected ? _kHeaderGreen : border),
                        onSelected: (v) {
                          if (v) setState(() => _ratingFilter = f);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // Content List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _kHeaderGreen),
                  )
                : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.cloud_off_rounded, size: 42, color: subtext),
                          const SizedBox(height: 10),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: subtext, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _fetchActivities,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _kHeaderGreen,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.rate_review_outlined,
                            size: 48,
                            color: subtext.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _activities.isEmpty
                                ? 'No service reviews yet'
                                : 'No matching activities found',
                            style: TextStyle(
                              color: text,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _activities.isEmpty
                                ? 'Customer ratings and feedback for completed jobs will appear here.'
                                : 'Try clearing your search or rating filter.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: subtext, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _fetchActivities,
                    color: _kHeaderGreen,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 32),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (ctx, i) =>
                          _buildActivityCard(filtered[i], card, text, subtext, border),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(
    ReviewActivity item,
    Color card,
    Color text,
    Color subtext,
    Color border,
  ) {
    final avatarUrl = UserService.instance.resolveAvatarUrl(item.providerAvatar);
    final initial = item.providerName.trim().isNotEmpty
        ? item.providerName.trim()[0].toUpperCase()
        : 'P';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Essential Service Provider Info
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _kHeaderGreen.withValues(alpha: 0.12),
                ),
                child: ClipOval(
                  child: avatarUrl.isNotEmpty
                      ? Image.network(
                          avatarUrl,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: _kHeaderGreen,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: _kHeaderGreen,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.providerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: text,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _kHeaderGreen.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.providerCategory,
                            style: const TextStyle(
                              color: _kHeaderGreen,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.location_on_outlined, size: 12, color: subtext),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            item.providerCity,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: subtext, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Overall Provider Rating Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: _kGold, size: 14),
                        const SizedBox(width: 2),
                        Text(
                          item.providerAvgRating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Color(0xFFB45309),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${item.providerReviewCount} reviews',
                      style: const TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 2. Job Performed Panel
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: ThemeService.instance.bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.home_repair_service_rounded,
                  size: 16,
                  color: _kHeaderGreen,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Job Performed: ${item.jobTitle}',
                        style: TextStyle(
                          color: text,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.jobCategory} • ${item.jobDate}',
                        style: TextStyle(color: subtext, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 3. Customer Rating & Feedback
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  ...List.generate(5, (idx) {
                    final filled = item.rating >= idx + 1;
                    final half = !filled && item.rating >= idx + 0.5;
                    return Icon(
                      filled
                          ? Icons.star_rounded
                          : half
                          ? Icons.star_half_rounded
                          : Icons.star_outline_rounded,
                      color: _kGold,
                      size: 17,
                    );
                  }),
                  const SizedBox(width: 6),
                  Text(
                    item.rating.toStringAsFixed(1),
                    style: TextStyle(
                      color: text,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Text(
                'By ${item.customerName}',
                style: TextStyle(
                  color: subtext,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (item.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '"${item.comment.trim()}"',
              style: TextStyle(
                color: text.withValues(alpha: 0.9),
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
            ),
          ] else ...[
            const SizedBox(height: 6),
            Text(
              'Customer rated this service ${item.rating.toStringAsFixed(1)} stars.',
              style: TextStyle(color: subtext, fontSize: 11.5),
            ),
          ],
          if (item.reviewedAt.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.reviewedAt,
              style: TextStyle(color: subtext, fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }
}
