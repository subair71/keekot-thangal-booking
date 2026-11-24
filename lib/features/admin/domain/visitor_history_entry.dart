/// Only the fields shown to the administrator or included in a history PDF.
class VisitorHistoryEntry {
  const VisitorHistoryEntry({
    required this.id,
    required this.date,
    required this.startTime,
    required this.visitorName,
    required this.role,
  });

  final String id, date, startTime, visitorName, role;

  factory VisitorHistoryEntry.fromBooking(
    String id,
    Map<String, dynamic> data,
  ) => VisitorHistoryEntry(
    id: id,
    date: data['visitDate'] as String,
    startTime: data['startTime'] as String,
    visitorName: data['visitorName'] as String,
    role:
        data['bookedByRole'] as String? ??
        (data['bookingSource'] == 'self' ? 'visitor' : ''),
  );

  String get bookedBy => switch (role) {
    'visitor' => 'Booked by visitor',
    'admin' => 'Booked by admin',
    'khadim' => 'Booked by khadim',
    _ => 'Booker not recorded',
  };

  static int newestFirst(VisitorHistoryEntry a, VisitorHistoryEntry b) {
    final date = b.date.compareTo(a.date);
    if (date != 0) return date;
    final time = b.startTime.compareTo(a.startTime);
    return time != 0 ? time : a.id.compareTo(b.id);
  }
}
