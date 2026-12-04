with open("customer/lib/pages/caregiver_detail_page.dart", "rb") as f:
    raw = f.read()

text = raw.replace(b"\r\r\n", b"\n").replace(b"\r\n", b"\n").decode("utf-8")

old_ctor = """class CaregiverDetailPage extends StatefulWidget {
  final CaregiverPerson caregiver;
  final bool isRequested;

  const CaregiverDetailPage({
    super.key,
    required this.caregiver,
    this.isRequested = false,
  });"""

new_ctor = """class CaregiverDetailPage extends StatefulWidget {
  final CaregiverPerson caregiver;
  final bool isRequested;
  final DateTime? initialDate;

  const CaregiverDetailPage({
    super.key,
    required this.caregiver,
    this.isRequested = false,
    this.initialDate,
  });"""

assert old_ctor in text, "old_ctor not found"
text = text.replace(old_ctor, new_ctor)

old_booking_call = """                                    BookingService.instance.addBooking(
                                      caregiverName: widget.caregiver.name,
                                      serviceTitle: widget.caregiver.role,
                                      category: widget.caregiver.category,
                                      icon: widget.caregiver.avatarIcon,
                                      avatarGradient: widget.caregiver.avatarGradient,
                                      bookingDate: selectedDate!,
                                      selectedTime: selectedTime,
                                    );"""

new_booking_call = """                                    BookingService.instance.addBooking(
                                      providerProfileId: widget.caregiver.profileId,
                                      caregiverName: widget.caregiver.name,
                                      serviceTitle: widget.caregiver.role,
                                      category: widget.caregiver.category,
                                      icon: widget.caregiver.avatarIcon,
                                      avatarGradient: widget.caregiver.avatarGradient,
                                      bookingDate: selectedDate!,
                                      selectedTime: selectedTime,
                                    );"""

assert old_booking_call in text, "old_booking_call not found"
text = text.replace(old_booking_call, new_booking_call)

with open("customer/lib/pages/caregiver_detail_page.dart", "w", encoding="utf-8", newline="\n") as f:
    f.write(text)

print("caregiver_detail_page.dart updated successfully!")

