/// Only the fields shown to the administrator or included in a history PDF.
class VisitorHistoryEntry {
  const VisitorHistoryEntry({
    required this.id,
    required this.date,
    required this.startTime,
    required this.visitorName,
    required this.status,
    this.reference = '',
    this.visitors,
  });

  final String id, date, startTime, visitorName, status, reference;
  final int? visitors;

  factory VisitorHistoryEntry.fromBooking(
    String id,
    Map<String, dynamic> data,
  ) => VisitorHistoryEntry(
    id: id,
    date: data['visitDate'] as String,
    startTime: data['startTime'] as String,
    visitorName: data['visitorName'] as String,
    status: data['status'] as String? ?? '',
    reference: data['reference'] as String? ?? '',
    visitors: (data['visitors'] as num?)?.toInt(),
  );

  String get statusLabel => switch (status) {
    'booked' => 'Booked',
    'confirmed' => 'Confirmed',
    'cancelled' => 'Cancelled',
    'completed' || 'visited' => 'Visited',
    'noShow' => 'No-show',
    'expired' => 'Expired',
    '' => 'Status unavailable',
    _ => status,
  };

  static int newestFirst(VisitorHistoryEntry a, VisitorHistoryEntry b) {
    final date = b.date.compareTo(a.date);
    if (date != 0) return date;
    final time = b.startTime.compareTo(a.startTime);
    return time != 0 ? time : a.id.compareTo(b.id);
  }
}
