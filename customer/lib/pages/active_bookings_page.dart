import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/booking_service.dart';
import '../services/theme_service.dart';
import '../components/sos_safety_sheet.dart';
import '../components/rate_provider_sheet.dart';

// ─────────────────────────────────────────────
//  Dynamic Design tokens via ThemeService
// ─────────────────────────────────────────────
Color get _kBg          => ThemeService.instance.bg;
Color get _kCard        => ThemeService.instance.card;
Color get _kText        => ThemeService.instance.text;
Color get _kSubtext     => ThemeService.instance.subtext;
Color get _kBorder      => ThemeService.instance.border;
const _kHeaderGreen = Color(0xFF2D6A4F);
const _kGreenActive = Color(0xFF2E7D45);
const _kAmber       = Color(0xFFE09000);
const _kTeal        = Color(0xFF2BAAAA);

class ActiveBookingsPage extends StatefulWidget {
  const ActiveBookingsPage({super.key});

  @override
  State<ActiveBookingsPage> createState() => _ActiveBookingsPageState();
}

class _ActiveBookingsPageState extends State<ActiveBookingsPage>
    with SingleTickerProviderStateMixin {
  String _selectedFilter = 'All';
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  final List<String> _filters = ['All', 'Requested', 'Provider Quoted', 'Confirmed', 'In Progress', 'Completed', 'Cancelled'];
  bool _hasPromptedReview = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    BookingService.instance.fetchBookings().then((_) => _maybePromptCompletedReview());
  }

  void _maybePromptCompletedReview() {
    if (!mounted || _hasPromptedReview) return;
    final pendingReview = BookingService.instance.bookings.where(
      (b) => b.status == 'Completed' && b.customerRating == null && !b.reviewSkipped,
    );
    if (pendingReview.isNotEmpty) {
      _hasPromptedReview = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          RateProviderSheet.show(context, booking: pendingReview.first);
        }
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<Booking> _getFilteredList(List<Booking> allBookings) {
    if (_selectedFilter == 'All') return allBookings;
    return allBookings.where((b) => b.status == _selectedFilter).toList();
  }

  void _cancelBooking(Booking item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 28),
            const SizedBox(width: 10),
            Text(
              'Cancel Request?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _kText),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to cancel the booking request for ${item.caregiverName} (${item.category})?',
          style: TextStyle(fontSize: 14, color: _kSubtext, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('No, Keep Request', style: TextStyle(color: _kSubtext)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              BookingService.instance.cancelBooking(item.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Booking request for ${item.caregiverName} has been cancelled.'),
                  backgroundColor: Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Cancel Booking'),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([BookingService.instance, ThemeService.instance]),
      builder: (context, _) {
        final allBookings = BookingService.instance.bookings;
        final filteredList = _getFilteredList(allBookings);

        return Scaffold(
          backgroundColor: _kBg,
          body: FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Column(
                children: [
                  // Top Header Bar
                  _buildHeader(),

                  // Filter Chips Row
                  _buildFilterChips(allBookings),

                  // Bookings List
                  Expanded(
                    child: filteredList.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                            itemCount: filteredList.length,
                            separatorBuilder: (_, s) => const SizedBox(height: 14),
                            itemBuilder: (ctx, i) => _buildBookingCard(filteredList[i]),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Top Header ─────────────────────────────────────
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                    'My Bookings',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => BookingService.instance.fetchBookings(),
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
              const SizedBox(height: 20),
              const Text(
                'Active & Scheduled Bookings',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Track requested care & confirmed cleaning services',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Filter Chips ───────────────────────────────────
  Widget _buildFilterChips(List<Booking> allBookings) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: SizedBox(
        height: 38,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          scrollDirection: Axis.horizontal,
          itemCount: _filters.length,
          separatorBuilder: (_, s) => const SizedBox(width: 8),
          itemBuilder: (ctx, i) {
            final f = _filters[i];
            final selected = _selectedFilter == f;

            int count = 0;
            if (f == 'All') {
              count = allBookings.length;
            } else {
              count = allBookings.where((b) => b.status == f).length;
            }

            return GestureDetector(
              onTap: () => setState(() => _selectedFilter = f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? _kHeaderGreen : _kCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected ? _kHeaderGreen : _kBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: selected
                          ? _kHeaderGreen.withValues(alpha: 0.25)
                          : Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Text(
                      f,
                      style: TextStyle(
                        color: selected ? Colors.white : _kText,
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.white.withValues(alpha: 0.25)
                            : _kHeaderGreen.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          color: selected ? Colors.white : _kHeaderGreen,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Empty State ────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy_rounded, size: 56, color: _kSubtext),
          const SizedBox(height: 12),
          Text(
            'No $_selectedFilter Bookings Found',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kText),
          ),
          const SizedBox(height: 4),
          Text(
            'Check back later or book a new care service',
            style: TextStyle(fontSize: 13, color: _kSubtext),
          ),
        ],
      ),
    );
  }

  // ── Booking Card ───────────────────────────────────
  Widget _buildBookingCard(Booking item) {
    Color statusBg;
    Color statusFg;
    IconData statusIcon;

    if (item.status == 'Requested') {
      statusBg = const Color(0xFFFFF4E4);
      statusFg = _kAmber;
      statusIcon = Icons.pending_actions_rounded;
    } else if (item.status == 'Provider Quoted') {
      statusBg = const Color(0xFFEBF3FF);
      statusFg = const Color(0xFF1E56A0);
      statusIcon = Icons.request_quote_rounded;
    } else if (item.status == 'Confirmed') {
      statusBg = const Color(0xFFE9F5EC);
      statusFg = _kGreenActive;
      statusIcon = Icons.event_available_rounded;
    } else if (item.status == 'Completed') {
      statusBg = const Color(0xFFE9F5EC);
      statusFg = _kGreenActive;
      statusIcon = Icons.task_alt_rounded;
    } else if (item.status == 'Cancelled' || item.status == 'Rejected') {
      statusBg = const Color(0xFFFFEBEE);
      statusFg = Colors.redAccent;
      statusIcon = Icons.cancel_outlined;
    } else {
      statusBg = const Color(0xFFE8F8F8);
      statusFg = _kTeal;
      statusIcon = Icons.autorenew_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(20),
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
          // Header Row: Avatar + Title & Status Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: item.avatarGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(item.icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.serviceTitle,
                      style: TextStyle(
                        color: _kText,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.person_rounded, size: 14, color: _kHeaderGreen),
                        const SizedBox(width: 4),
                        Text(
                          item.caregiverName,
                          style: const TextStyle(
                            color: _kHeaderGreen,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusFg, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      item.status,
                      style: TextStyle(
                        color: statusFg,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Divider(height: 1, color: _kBorder),
          const SizedBox(height: 12),

          // Date Time & Location Row
          Row(
            children: [
              Icon(Icons.access_time_rounded, size: 14, color: _kSubtext),
              const SizedBox(width: 6),
              Text(
                item.dateTime,
                style: TextStyle(
                  color: _kText,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 14, color: _kSubtext),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.location,
                  style: TextStyle(
                    color: _kSubtext,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          if (item.amount != null && item.amount! > 0) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: item.status == 'Provider Quoted'
                    ? const Color(0xFFEBF3FF)
                    : const Color(0xFFF3F8F5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: item.status == 'Provider Quoted'
                      ? const Color(0xFFC8DDFB)
                      : const Color(0xFFD5E8DD),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.payments_outlined,
                    size: 16,
                    color: item.status == 'Provider Quoted'
                        ? const Color(0xFF1E56A0)
                        : _kHeaderGreen,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.status == 'Provider Quoted'
                          ? 'Quoted Fee: LKR ${item.amount!.toStringAsFixed(2)}'
                          : 'Agreed Fee: LKR ${item.amount!.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: item.status == 'Provider Quoted'
                            ? const Color(0xFF1E56A0)
                            : _kHeaderGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (item.status == 'Provider Quoted') ...[
                OutlinedButton(
                  onPressed: () => _cancelBooking(item),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent, width: 1),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Reject', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () async {
                    await BookingService.instance.confirmBooking(item.id);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Approved booking with ${item.caregiverName}!'),
                          backgroundColor: _kGreenActive,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kGreenActive,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Approve', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ] else if (item.status == 'Requested') ...[
                OutlinedButton(
                  onPressed: () => _cancelBooking(item),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent, width: 1),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Cancel Request', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ] else if (item.status == 'Confirmed' || item.status == 'In Progress') ...[
                OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Calling ${item.caregiverName}...'),
                        backgroundColor: _kHeaderGreen,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kHeaderGreen,
                    side: const BorderSide(color: _kHeaderGreen, width: 1),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.phone_outlined, size: 14),
                  label: const Text('Call', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Tracking live location of ${item.caregiverName}...'),
                        backgroundColor: _kTeal,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kHeaderGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.navigation_rounded, size: 14),
                  label: const Text('Track Pro', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => SosSafetySheet.show(context, booking: item),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD90429),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.shield_rounded, size: 14),
                  label: const Text('SOS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                ),
              ] else if (item.status == 'Completed') ...[
                if (item.customerRating != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${item.customerRating!.toStringAsFixed(1)} • Rated',
                          style: const TextStyle(
                            color: Color(0xFFB45309),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  if (!item.reviewSkipped)
                    TextButton(
                      onPressed: () => BookingService.instance.submitBookingReview(
                        bookingId: item.id,
                        skip: true,
                      ),
                      child: Text(
                        'Skip',
                        style: TextStyle(
                          color: _kSubtext,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    onPressed: () => RateProviderSheet.show(context, booking: item),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.star_rounded, size: 15),
                    label: const Text(
                      'Rate & Feedback',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ],
      ),
    );
  }
}
