import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/booking_service.dart';
import '../services/theme_service.dart';

/// Optional Ratings & Feedback bottom sheet shown when a service booking is completed.
/// Customers can either submit a 1–5 star rating + feedback or skip it at any time.
class RateProviderSheet extends StatefulWidget {
  final Booking booking;

  const RateProviderSheet({super.key, required this.booking});

  static Future<bool?> show(BuildContext context, {required Booking booking}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RateProviderSheet(booking: booking),
    );
  }

  @override
  State<RateProviderSheet> createState() => _RateProviderSheetState();
}

class _RateProviderSheetState extends State<RateProviderSheet> {
  static const _kHeaderGreen = Color(0xFF2D6A4F);
  static const _kGold = Color(0xFFF59E0B);

  double _rating = 5.0;
  final TextEditingController _feedbackController = TextEditingController();
  final Set<String> _selectedTags = {};
  bool _isSubmitting = false;

  final List<String> _quickTags = const [
    'Punctual',
    'Professional',
    'Clean Work',
    'Friendly',
    'Great Value',
  ];

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  String get _ratingLabel {
    if (_rating >= 5.0) return 'Excellent!';
    if (_rating >= 4.0) return 'Very Good';
    if (_rating >= 3.0) return 'Good';
    if (_rating >= 2.0) return 'Fair';
    return 'Needs Improvement';
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    HapticFeedback.mediumImpact();

    final typed = _feedbackController.text.trim();
    final tagsText = _selectedTags.join(', ');
    final combinedComment = [
      if (tagsText.isNotEmpty) tagsText,
      if (typed.isNotEmpty) typed,
    ].join(' — ');

    final error = await BookingService.instance.submitBookingReview(
      bookingId: widget.booking.id,
      rating: _rating,
      comment: combinedComment,
      skip: false,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Thank you for rating ${widget.booking.caregiverName}!',
        ),
        backgroundColor: _kHeaderGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Future<void> _skip() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    await BookingService.instance.submitBookingReview(
      bookingId: widget.booking.id,
      skip: true,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    final card = ThemeService.instance.card;
    final text = ThemeService.instance.text;
    final subtext = ThemeService.instance.subtext;
    final border = ThemeService.instance.border;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: widget.booking.avatarGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Icon(
                      widget.booking.icon,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rate Service Provider',
                          style: TextStyle(
                            color: text,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.booking.caregiverName} • ${widget.booking.serviceTitle}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: subtext, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _isSubmitting ? null : _skip,
                    child: Text(
                      'Skip',
                      style: TextStyle(
                        color: subtext,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Star rating selector
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: _kGold.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _kGold.withValues(alpha: 0.25)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starVal = index + 1.0;
                        final selected = _rating >= starVal;
                        return IconButton(
                          onPressed: _isSubmitting
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _rating = starVal);
                                },
                          iconSize: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          icon: Icon(
                            selected
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: selected ? _kGold : Colors.grey.shade400,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_rating.toStringAsFixed(1)} / 5.0 — $_ratingLabel',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quick feedback tags (optional)
              Text(
                'What went well? (Optional)',
                style: TextStyle(
                  color: text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickTags.map((tag) {
                  final isSelected = _selectedTags.contains(tag);
                  return FilterChip(
                    label: Text(tag),
                    selected: isSelected,
                    showCheckmark: false,
                    selectedColor: _kHeaderGreen,
                    backgroundColor: card,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : text,
                    ),
                    side: BorderSide(
                      color: isSelected ? _kHeaderGreen : border,
                    ),
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _selectedTags.add(tag);
                        } else {
                          _selectedTags.remove(tag);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Written feedback (optional)
              Text(
                'Share your feedback (Optional)',
                style: TextStyle(
                  color: text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _feedbackController,
                maxLines: 3,
                style: TextStyle(color: text, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Write a few words about the service quality...',
                  hintStyle: TextStyle(color: subtext, fontSize: 12.5),
                  filled: true,
                  fillColor: ThemeService.instance.bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: _kHeaderGreen,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Action buttons: Skip for Now + Submit Feedback
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting ? null : _skip,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: subtext,
                        side: BorderSide(color: border),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Skip for Now',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kHeaderGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Submit Feedback',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
