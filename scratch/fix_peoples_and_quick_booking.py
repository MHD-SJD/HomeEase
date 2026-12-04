import re

# 1. Update peoples_page.dart
with open("customer/lib/pages/peoples_page.dart", "rb") as f:
    raw = f.read()

text = raw.replace(b"\r\r\n", b"\n").replace(b"\r\n", b"\n").decode("utf-8")

# Class CaregiverPerson update
old_cls = """class CaregiverPerson {
  final String? profileId;
  final String name;
  final String role;
  final String category;
  final double rating;
  final int reviewsCount;
  final String experience;
  final String location;
  final String rate;
  final bool isAvailable;
  final bool isRequested;
  final List<String> tags;
  final IconData avatarIcon;
  final List<Color> avatarGradient;

  const CaregiverPerson({
    this.profileId,
    required this.name,
    required this.role,
    required this.category,
    required this.rating,
    required this.reviewsCount,
    required this.experience,
    required this.location,
    required this.rate,
    required this.isAvailable,
    this.isRequested = false,
    required this.tags,
    required this.avatarIcon,
    required this.avatarGradient,
  });
}"""

new_cls = """class CaregiverPerson {
  final String? profileId;
  final String name;
  final String role;
  final String category;
  final double rating;
  final int reviewsCount;
  final String experience;
  final String location;
  final String rate;
  final bool isAvailable;
  final bool isRequested;
  final List<String> tags;
  final IconData avatarIcon;
  final List<Color> avatarGradient;
  final bool isBusy;
  final String? busyReason;
  final String availabilityStatus;

  const CaregiverPerson({
    this.profileId,
    required this.name,
    required this.role,
    required this.category,
    required this.rating,
    required this.reviewsCount,
    required this.experience,
    required this.location,
    required this.rate,
    required this.isAvailable,
    this.isRequested = false,
    required this.tags,
    required this.avatarIcon,
    required this.avatarGradient,
    this.isBusy = false,
    this.busyReason,
    this.availabilityStatus = 'Free',
  });
}"""

assert old_cls in text, "old_cls not found in peoples_page.dart"
text = text.replace(old_cls, new_cls)

old_parse = """            parsed.add(
              CaregiverPerson(
                profileId: profileId,
                name: name,
                role: headline,
                category: _detectCategory(headline, item['category']?.toString()),
                rating: rating,
                reviewsCount: reviewCount,
                experience: '$yearsExp+ yrs exp',
                location: city,
                rate: 'LKR ${rate.toStringAsFixed(0)}/session',
                isAvailable: true,
                tags: const ['Verified', 'Top Rated'],
                avatarIcon: _categoryIcon(item['category']?.toString() ?? headline),
                avatarGradient: _avatarGradient(name),
              ),
            );"""

new_parse = """            final isBusy = item['is_busy'] == true;
            final busyReason = item['busy_reason']?.toString();
            final availStatus = item['availability_status']?.toString() ?? (isBusy ? 'Busy' : 'Free');

            parsed.add(
              CaregiverPerson(
                profileId: profileId,
                name: name,
                role: headline,
                category: _detectCategory(headline, item['category']?.toString()),
                rating: rating,
                reviewsCount: reviewCount,
                experience: '$yearsExp+ yrs exp',
                location: city,
                rate: 'LKR ${rate.toStringAsFixed(0)}/session',
                isAvailable: !isBusy,
                tags: const ['Verified', 'Top Rated'],
                avatarIcon: _categoryIcon(item['category']?.toString() ?? headline),
                avatarGradient: _avatarGradient(name),
                isBusy: isBusy,
                busyReason: busyReason,
                availabilityStatus: availStatus,
              ),
            );"""

assert old_parse in text, "old_parse not found in peoples_page.dart"
text = text.replace(old_parse, new_parse)

with open("customer/lib/pages/peoples_page.dart", "w", encoding="utf-8", newline="\n") as f:
    f.write(text)

print("peoples_page.dart updated successfully!")

