with open("customer/lib/pages/peoples_page.dart", "r", encoding="utf-8") as f:
    content = f.read()

target1 = """  final bool isAvailable;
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
  });"""

replacement1 = """  final bool isAvailable;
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
  });"""

target2 = """            parsed.add(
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

replacement2 = """            final isBusy = item['is_busy'] == true;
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

norm = content.replace("\r\n", "\n")
assert target1.replace("\r\n", "\n") in norm, "target1 not found"
norm = norm.replace(target1.replace("\r\n", "\n"), replacement1.replace("\r\n", "\n"))

assert target2.replace("\r\n", "\n") in norm, "target2 not found"
norm = norm.replace(target2.replace("\r\n", "\n"), replacement2.replace("\r\n", "\n"))

with open("customer/lib/pages/peoples_page.dart", "w", encoding="utf-8") as f:
    f.write(norm)

print("Successfully updated peoples_page.dart!")

