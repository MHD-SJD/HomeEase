import 'customer_order.dart';

class JobSchedule {
  final DateTime start;
  final DateTime end;
  const JobSchedule(this.start, this.end);
  bool overlaps(JobSchedule other) =>
      start.isBefore(other.end) && end.isAfter(other.start);

  static JobSchedule? fromOrder(CustomerOrder order) {
    final matches = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)',
      caseSensitive: false,
    ).allMatches(order.time).toList();
    if (matches.isEmpty) return null;
    final date = order.scheduledDate;
    DateTime at(RegExpMatch m) {
      var hour = int.parse(m[1]!);
      final minute = int.parse(m[2]!);
      if (hour < 1 || hour > 12 || minute > 59) {
        throw const FormatException('Invalid job time');
      }
      hour = hour % 12 + (m[3]!.toUpperCase() == 'PM' ? 12 : 0);
      return DateTime(date.year, date.month, date.day, hour, minute);
    }

    try {
      final start = at(matches.first);
      var end = matches.length > 1
          ? at(matches[1])
          : start.add(const Duration(hours: 2));
      if (!end.isAfter(start)) end = end.add(const Duration(days: 1));
      return JobSchedule(start, end);
    } on FormatException {
      return null;
    }
  }

  static String format(DateTime start, DateTime end) {
    String clock(DateTime d) =>
        '${(d.hour % 12 == 0 ? 12 : d.hour % 12).toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
    return '${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}, ${clock(start)} - ${clock(end)}';
  }
}
