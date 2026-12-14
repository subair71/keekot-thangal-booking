import 'package:intl/intl.dart';

import '../../notifications/domain/home_notice.dart';
import '../../../core/utils/visit_clock.dart';

class BookingConfiguration {
  const BookingConfiguration({
    required this.openingTime,
    required this.closingTime,
    required this.slotDurationMinutes,
    required this.bookingWindowDays,
    required this.allowSameDayBooking,
    required this.maxVisitorsPerBooking,
    required this.defaultSlotCapacity,
    required this.bookingEnabled,
    required this.reminderEnabled,
    required this.reminderMinutes,
    this.arrivalMinutes = 10,
    this.locationUrl = '',
    this.contactPhone = '',
    this.environment = 'production',
    this.dateHours = const {},
    this.homeNotice,
  });
  final Map<String, dynamic> dateHours;
  final HomeNotice? homeNotice;
  final String openingTime, closingTime, locationUrl, contactPhone, environment;
  final int slotDurationMinutes,
      bookingWindowDays,
      maxVisitorsPerBooking,
      defaultSlotCapacity,
      reminderMinutes,
      arrivalMinutes;
  final bool allowSameDayBooking, bookingEnabled, reminderEnabled;
  factory BookingConfiguration.fromMap(Map<String, dynamic> m) =>
      BookingConfiguration(
        dateHours: Map<String, dynamic>.from(m['dateHours'] as Map? ?? {}),
        homeNotice: HomeNotice.fromMap(m['homeNotice']),
        openingTime: m['openingTime'] as String,
        closingTime: m['closingTime'] as String,
        slotDurationMinutes: (m['slotDurationMinutes'] as num).toInt(),
        bookingWindowDays: (m['bookingWindowDays'] as num).toInt(),
        allowSameDayBooking: m['allowSameDayBooking'] == true,
        maxVisitorsPerBooking: (m['maxVisitorsPerBooking'] as num).toInt(),
        defaultSlotCapacity: (m['defaultSlotCapacity'] as num).toInt(),
        bookingEnabled: m['bookingEnabled'] == true,
        reminderEnabled: m['reminderEnabled'] == true,
        reminderMinutes: (m['reminderMinutes'] as num).toInt(),
        arrivalMinutes: (m['arrivalMinutes'] as num?)?.toInt() ?? 10,
        locationUrl: m['locationUrl'] as String? ?? '',
        contactPhone: m['contactPhone'] as String? ?? '',
        environment: m['environment'] as String? ?? 'production',
      );
  Map<String, dynamic> toMap() => {
    'timezone': 'Asia/Kolkata',
    'openingTime': openingTime,
    'closingTime': closingTime,
    'slotDurationMinutes': slotDurationMinutes,
    'bookingWindowDays': bookingWindowDays,
    'allowSameDayBooking': allowSameDayBooking,
    'maxVisitorsPerBooking': maxVisitorsPerBooking,
    'defaultSlotCapacity': defaultSlotCapacity,
    'bookingEnabled': bookingEnabled,
    'reminderEnabled': reminderEnabled,
    'reminderMinutes': reminderMinutes,
    'arrivalMinutes': arrivalMinutes,
    'locationUrl': locationUrl,
    'contactPhone': contactPhone,
  };
  static final _windows =
      Expando<({DateTime day, String locale, List<String> dates})>();

  List<String> dates([DateTime? clock]) {
    final n = clock ?? VisitClock.now();
    final today = DateTime.utc(n.year, n.month, n.day);
    final locale = Intl.getCurrentLocale();
    final cached = _windows[this];
    if (cached != null && cached.day == today && cached.locale == locale) {
      return List.of(cached.dates);
    }
    final dates = [
      for (var i = allowSameDayBooking ? 0 : 1; i < bookingWindowDays; i++)
        VisitClock.dayKey(today.add(Duration(days: i))),
    ];
    _windows[this] = (day: today, locale: locale, dates: dates);
    // Callers own their copy. Slot availability and closures stay live.
    return List.of(dates);
  }

  String hoursForDate(String day) {
    final custom = dateHours[day] as Map?;
    return custom == null
        ? hours
        : '${VisitClock.timeLabel(custom["openingTime"] as String)} – ${VisitClock.timeLabel(custom["closingTime"] as String)}';
  }

  String get hours =>
      '${VisitClock.timeLabel(openingTime)} – ${VisitClock.timeLabel(closingTime)}';
}

enum SlotStatus { available, full, blocked, past }

class VisitSlot {
  const VisitSlot({
    required this.id,
    required this.visitDate,
    required this.startTime,
    required this.endTime,
    required this.startAt,
    required this.endAt,
    required this.remaining,
    required this.capacity,
    required this.status,
    this.reason = '',
  });
  final String id, visitDate, startTime, endTime, reason;
  final int startAt, endAt, remaining, capacity;
  final SlotStatus status;
  factory VisitSlot.fromMap(Map<String, dynamic> m) => VisitSlot(
    id: m['slotId'] as String,
    visitDate: m['visitDate'] as String,
    startTime: m['startTime'] as String,
    endTime: m['endTime'] as String,
    startAt: (m['startAt'] as num).toInt(),
    endAt: (m['endAt'] as num).toInt(),
    remaining: (m['remaining'] as num).toInt(),
    capacity: (m['capacity'] as num).toInt(),
    status: SlotStatus.values.byName(m['status'] as String),
    reason: m['blockReason'] as String? ?? '',
  );
  String get label =>
      '${VisitClock.timeLabel(startTime)} – ${VisitClock.timeLabel(endTime)}';
  bool accepts(int count) =>
      status == SlotStatus.available && count > 0 && count <= remaining;
}

class Availability {
  const Availability(
    this.slots,
    this.serverNow, {
    this.closed = false,
    this.reason = '',
  });
  final List<VisitSlot> slots;
  final int serverNow;
  final bool closed;
  final String reason;
  factory Availability.fromMap(Map<String, dynamic> m) => Availability(
    (m['slots'] as List)
        .map((x) => VisitSlot.fromMap(Map<String, dynamic>.from(x as Map)))
        .toList(),
    (m['serverNow'] as num).toInt(),
    closed: m['closed'] == true,
    reason: m['reason'] as String? ?? '',
  );
}

class SlotHold {
  const SlotHold({
    required this.id,
    required this.slotId,
    required this.visitDate,
    required this.startTime,
    required this.endTime,
    required this.visitors,
    required this.expiresAt,
    required this.serverNow,
  });
  final String id, slotId, visitDate, startTime, endTime;
  final int visitors, expiresAt, serverNow;
  factory SlotHold.fromMap(Map<String, dynamic> m) => SlotHold(
    id: m['holdId'] as String,
    slotId: m['slotId'] as String,
    visitDate: m['visitDate'] as String,
    startTime: m['startTime'] as String,
    endTime: m['endTime'] as String,
    visitors: (m['visitorCount'] as num).toInt(),
    expiresAt: (m['expiresAt'] as num).toInt(),
    serverNow: (m['serverNow'] as num).toInt(),
  );
  String get label =>
      '${VisitClock.timeLabel(startTime)} – ${VisitClock.timeLabel(endTime)}';
}

class VisitBooking {
  const VisitBooking({
    required this.id,
    required this.reference,
    required this.visitorName,
    this.visitorAddress = '',
    this.visitorPhone = '',
    this.visitorPhoneVerified = false,
    this.bookedByUid = '',
    this.bookedByRole = '',
    this.bookedByName = '',
    this.bookingSource = 'self',
    this.khadimName,
    this.serviceStatus = 'unassigned',
    this.tokenStart,
    this.tokenEnd,
    this.passViewToken,
    required this.phoneMasked,
    required this.visitDate,
    required this.startTime,
    required this.endTime,
    required this.startAt,
    required this.endAt,
    required this.visitors,
    required this.status,
    required this.qrToken,
  });
  final String id,
      reference,
      visitorName,
      visitorAddress,
      phoneMasked,
      visitDate,
      startTime,
      endTime,
      status,
      qrToken;
  final String? khadimName, passViewToken;
  final String visitorPhone,
      bookedByUid,
      bookedByRole,
      bookedByName,
      bookingSource;
  final bool visitorPhoneVerified;
  // Legacy account masks may belong to staff. Never present them as a visitor number.
  String get visitorPhoneDisplay =>
      visitorPhone.isEmpty ? 'Not recorded' : visitorPhone;
  String get bookedByLabel {
    final role = switch (bookedByRole) {
      'admin' => 'Administrator',
      'khadim' => 'Khadim',
      _ => '',
    };
    if (role.isEmpty) return '';
    return bookedByName.isEmpty ? role : '$bookedByName ($role)';
  }

  /// Full display label for 'Booked by' in reports, passes, and admin overview.
  String get bookedByDisplay {
    if (bookedByLabel.isNotEmpty) return bookedByLabel;
    if (bookedByName.isNotEmpty) return '$bookedByName (Visitor)';
    return 'Visitor (Self)';
  }

  final String serviceStatus;
  final int startAt, endAt, visitors;
  final int? tokenStart, tokenEnd;
  String get tokenLabel => tokenStart == null || tokenEnd == null
      ? 'Not assigned yet'
      : tokenStart == tokenEnd
      ? '$tokenStart'
      : '$tokenStart–$tokenEnd';
  factory VisitBooking.fromMap(Map<String, dynamic> m) => VisitBooking(
    id: m['bookingId'] as String,
    reference: m['bookingReference'] as String,
    visitorName: m['visitorName'] as String,
    visitorAddress: m['visitorAddress'] as String? ?? '',
    visitorPhone: m['visitorPhone'] as String? ?? '',
    visitorPhoneVerified: m['visitorPhoneVerified'] == true,
    bookedByUid: m['bookedByUid'] as String? ?? '',
    bookedByRole: m['bookedByRole'] as String? ?? '',
    bookedByName: m['bookedByName'] as String? ?? '',
    bookingSource:
        m['bookingSource'] as String? ??
        (m['bookedByRole'] == 'admin' || m['bookedByRole'] == 'khadim'
            ? 'staff'
            : 'self'),
    khadimName: (m['assignment'] as Map?)?['displayName'] as String?,
    serviceStatus:
        (m['assignment'] as Map?)?['status'] as String? ?? 'unassigned',
    tokenStart: (m['tokenStart'] as num?)?.toInt(),
    tokenEnd: (m['tokenEnd'] as num?)?.toInt(),
    passViewToken: m['passViewToken'] as String?,
    phoneMasked: m['phoneNumberMasked'] as String? ?? '',
    visitDate: m['visitDate'] as String,
    startTime: m['startTime'] as String,
    endTime: m['endTime'] as String,
    startAt: (m['startAt'] as num).toInt(),
    endAt: (m['endAt'] as num).toInt(),
    visitors: (m['visitorCount'] as num).toInt(),
    status: m['status'] as String,
    qrToken: m['qrToken'] as String,
  );

  /// The inverse of [VisitBooking.fromMap], used for passes saved on the
  /// device for offline display.
  Map<String, dynamic> toCacheMap() => {
    'bookingId': id,
    'bookingReference': reference,
    'visitorName': visitorName,
    'visitorAddress': visitorAddress,
    'visitorPhone': visitorPhone,
    'visitorPhoneVerified': visitorPhoneVerified,
    'bookedByUid': bookedByUid,
    'bookedByRole': bookedByRole,
    'bookedByName': bookedByName,
    'bookingSource': bookingSource,
    if (khadimName != null || serviceStatus != 'unassigned')
      'assignment': {'displayName': khadimName, 'status': serviceStatus},
    'tokenStart': tokenStart,
    'tokenEnd': tokenEnd,
    'passViewToken': passViewToken,
    'phoneNumberMasked': phoneMasked,
    'visitDate': visitDate,
    'startTime': startTime,
    'endTime': endTime,
    'startAt': startAt,
    'endAt': endAt,
    'visitorCount': visitors,
    'status': status,
    'qrToken': qrToken,
  };
  String get timeLabel =>
      '${VisitClock.timeLabel(startTime)} – ${VisitClock.timeLabel(endTime)}';
  bool get upcoming =>
      status == 'confirmed' && endAt > DateTime.now().millisecondsSinceEpoch;
  bool get staffCreated => bookingSource == 'staff' || bookedByLabel.isNotEmpty;

  List<(String, String)> get printableFields => [
    ('Reference', reference),
    ('Visitor', visitorName),
    ('Visitor phone', visitorPhoneDisplay),
    ('Visit date', VisitClock.dayLabel(visitDate)),
    ('Visit time', '$timeLabel IST'),
    ('Visitors / tokens', '$visitors / $tokenLabel'),
    if (staffCreated || bookedByName.isNotEmpty) ('Booked by', bookedByDisplay),
  ];

  bool get canCancel =>
      status == 'confirmed' && startAt > DateTime.now().millisecondsSinceEpoch;
}

/// Generates complete half-hour (or configured duration) periods in India time.
class SlotGenerator {
  const SlotGenerator();
  List<VisitSlot> generate(String day, BookingConfiguration c) {
    int mins(String t) {
      final p = t.split(':').map(int.parse).toList();
      return p[0] * 60 + p[1];
    }

    String time(int m) =>
        '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
    final out = <VisitSlot>[];
    if (c.slotDurationMinutes <= 0) {
      throw ArgumentError('Slot duration must be positive.');
    }
    for (
      var m = mins(
        c.dateHours[day]?['openingTime'] as String? ?? c.openingTime,
      );
      m + c.slotDurationMinutes <=
          mins(c.dateHours[day]?['closingTime'] as String? ?? c.closingTime);
      m += c.slotDurationMinutes
    ) {
      final start = time(m), end = time(m + c.slotDurationMinutes);
      out.add(
        VisitSlot(
          id: '${day}_${start.replaceAll(':', '')}',
          visitDate: day,
          startTime: start,
          endTime: end,
          startAt: VisitClock.epoch(day, start),
          endAt: VisitClock.epoch(day, end),
          remaining: c.defaultSlotCapacity,
          capacity: c.defaultSlotCapacity,
          status: SlotStatus.available,
        ),
      );
    }
    return out;
  }
}
