import 'dart:async';

import '../../core/utils/visit_clock.dart';
import '../admin/domain/admin_repository.dart';
import '../admin/domain/visitor_history_entry.dart';
import '../authentication/domain/auth_repository.dart';
import '../booking/domain/booking_models.dart';
import '../booking/domain/booking_repository.dart';
import '../notifications/domain/home_notice.dart';
import '../notifications/domain/notification_repository.dart';
import '../assignments/assignment_repository.dart' as assignments;

typedef Row = Map<String, dynamic>;

/// All records and mutations belong to this session on this device.
class DemoStore
    implements BookingRepository, AdminRepository, NotificationRepository {
  DemoStore() {
    final today = VisitClock.today();
    final tomorrow = VisitClock.dayKey(
      VisitClock.now().add(const Duration(days: 1)),
    );
    for (final day in [today, tomorrow]) {
      final slot = const SlotGenerator().generate(day, config).first;
      addBooking(slot, 2, 'Sample visitor', 'Sample address', '+12025550134');
    }
    rows.first['assignment'] = {
      'khadimId': 'sample-khadim',
      'displayName': 'Sample khadim',
      'status': 'assigned',
      'revision': 1,
    };
  }
  final changes = StreamController<void>.broadcast();
  final rows = <Row>[];
  final staff = <Row>[
    {
      'uid': 'sample-khadim',
      'id': 'sample-khadim',
      'name': 'Sample khadim',
      'phone': '+12025550135',
      'enabled': true,
      'permissions': ['bookings', 'gate', 'slots', 'settings'],
    },
  ];
  final schedules = <Row>[];
  final closures = <String>{};
  final blocks = <String, Map<String, String>>{};
  final settings = <String, dynamic>{
    'openingTime': '07:00',
    'closingTime': '19:00',
    'slotDurationMinutes': 30,
    'bookingWindowDays': 14,
    'allowSameDayBooking': true,
    'maxVisitorsPerBooking': 6,
    'defaultSlotCapacity': 12,
    'bookingEnabled': true,
    'reminderEnabled': true,
    'reminderMinutes': 60,
    'dateHours': <String, dynamic>{},
  };
  String passcode = 'DEMO1234';
  String role = 'Visitor';
  int sequence = 0;
  bool notificationsEnabled = false;
  final read = <String>{};
  VisitSlot? heldSlot;
  SlotHold? hold;
  AppUser get user => AppUser(
    'sample-${role.toLowerCase()}',
    role == 'Visitor' ? '+12025550134' : '+12025550135',
    admin: role == 'Administrator',
    khadim: role == 'Khadim',
    permissions: role == 'Khadim'
        ? const ['bookings', 'gate', 'slots', 'settings']
        : const [],
  );
  BookingConfiguration get config => BookingConfiguration.fromMap(settings);
  List<VisitBooking> get visits => rows.map(VisitBooking.fromMap).toList();
  void changed() {
    if (!changes.isClosed) changes.add(null);
  }

  Stream<T> watch<T>(T Function() value) async* {
    yield value();
    yield* changes.stream.map((_) => value());
  }

  @override
  void dispose() {
    changes.close();
  }

  @override
  Stream<BookingConfiguration> watchConfiguration() => watch(() => config);
  @override
  Stream<Set<String>> watchClosedDays() => watch(() => Set.of(closures));
  @override
  Future<Availability> availability(String day) async {
    final slots = const SlotGenerator().generate(day, config).map((slot) {
      final used = rows
          .where((r) => r['slotId'] == slot.id && r['status'] != 'cancelled')
          .fold<int>(0, (n, r) => n + (r['visitorCount'] as int));
      final remaining = (slot.capacity - used).clamp(0, slot.capacity).toInt();
      final blocked =
          closures.contains(day) || blocks[day]?.containsKey(slot.id) == true;
      return VisitSlot(
        id: slot.id,
        visitDate: day,
        startTime: slot.startTime,
        endTime: slot.endTime,
        startAt: slot.startAt,
        endAt: slot.endAt,
        capacity: slot.capacity,
        remaining: remaining,
        status: blocked
            ? SlotStatus.blocked
            : remaining == 0
            ? SlotStatus.full
            : slot.status,
      );
    }).toList();
    return Availability(
      slots,
      DateTime.now().millisecondsSinceEpoch,
      closed: closures.contains(day),
    );
  }

  @override
  Future<BookingGrant> verifyPasscode(String code) async {
    if (code.trim().toLowerCase() != passcode.toLowerCase()) {
      throw StateError(
        'Use the sample booking passcode shown in the demo menu.',
      );
    }
    return (token: 'sample-grant', validFor: const Duration(hours: 1));
  }

  @override
  Future<SlotHold?> activeHold() async => hold;
  @override
  Future<SlotHold> createHold(
    VisitSlot slot,
    int visitors,
    String requestId, {
    String? bookingToken,
  }) async {
    final current = (await availability(
      slot.visitDate,
    )).slots.firstWhere((s) => s.id == slot.id);
    if (!current.accepts(visitors)) {
      throw StateError('Select an available slot.');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    heldSlot = slot;
    return hold = SlotHold(
      id: requestId,
      slotId: slot.id,
      visitDate: slot.visitDate,
      startTime: slot.startTime,
      endTime: slot.endTime,
      visitors: visitors,
      expiresAt: now + 300000,
      serverNow: now,
    );
  }

  @override
  Future<void> releaseHold(String id) async {
    if (hold?.id == id) {
      hold = null;
      heldSlot = null;
    }
  }

  String addBooking(
    VisitSlot slot,
    int count,
    String name,
    String address,
    String phone,
  ) {
    final id = 'sample-${++sequence}';
    rows.add({
      'id': id,
      'bookingId': id,
      'bookingReference': 'DEMO-$sequence',
      'visitorName': name,
      'visitorAddress': address,
      'visitorPhone': phone,
      'userId': 'sample-visitor',
      'visitDate': slot.visitDate,
      'slotId': slot.id,
      'startTime': slot.startTime,
      'endTime': slot.endTime,
      'startAt': slot.startAt,
      'endAt': slot.endAt,
      'visitorCount': count,
      'tokenStart': 1,
      'tokenEnd': count,
      'status': 'confirmed',
      'passViewToken': id,
      'qrToken': 'local-demo-pass-$sequence',
    });
    changed();
    return id;
  }

  @override
  Future<String> confirm(
    String holdId,
    String name,
    String address, {
    String? visitorPhone,
    String? bookingToken,
  }) async {
    final h = hold;
    final s = heldSlot;
    if (h == null ||
        s == null ||
        h.id != holdId ||
        h.expiresAt <= DateTime.now().millisecondsSinceEpoch) {
      throw StateError('Select a new slot.');
    }
    final id = addBooking(
      s,
      h.visitors,
      name,
      address,
      visitorPhone ?? user.phone,
    );
    await releaseHold(holdId);
    return id;
  }

  @override
  Stream<List<VisitBooking>> bookings(String uid) => watch(() => visits);
  @override
  Stream<VisitBooking?> booking(String id) => watch(
    () => visits.where((b) => b.id == id || b.qrToken == id).firstOrNull,
  );
  @override
  Future<void> cancel(String id, String reason) =>
      setBookingStatus(id, 'cancelled');
  @override
  Future<Map<String, int>> dashboard() async => {
    'bookingsToday': visits
        .where((b) => b.visitDate == VisitClock.today())
        .length,
    'visitorsToday': visits
        .where((b) => b.visitDate == VisitClock.today())
        .fold<int>(0, (n, b) => n + b.visitors),
    'upcoming': visits.where((b) => b.upcoming).length,
    'availableSlots': (await availability(
      VisitClock.today(),
    )).slots.where((s) => s.accepts(1)).length,
    'fullSlots': 0,
    'cancelled': visits.where((b) => b.status == 'cancelled').length,
  };
  @override
  Stream<List<VisitBooking>> bookingsForDate(String date) =>
      watch(() => visits.where((b) => b.visitDate == date).toList());
  @override
  Future<List<VisitBooking>> exportBookingsForDate(String date) =>
      bookingsForDate(date).first;
  @override
  Future<List<VisitorHistoryEntry>> visitorHistory(String phone) async => rows
      .where((r) => r['visitorPhone'] == phone)
      .map((r) => VisitorHistoryEntry.fromBooking(r['id'], r))
      .toList();
  @override
  Future<void> updateSlots(Row change) async {
    final day = change['visitDate'] as String;
    final blocked = change['blocked'] == true;
    if (change['wholeDay'] == true) {
      if (blocked) {
        closures.add(day);
      } else {
        closures.remove(day);
      }
    } else {
      final slots = blocks.putIfAbsent(day, () => {});
      final id =
          change['slotId'] as String? ??
          '${day}_${change['startTime'].toString().replaceAll(':', '')}';
      if (blocked) {
        slots[id] = change['reason']?.toString() ?? '';
      } else {
        slots.remove(id);
      }
    }
    changed();
  }

  @override
  Future<void> setDateHours(Row change) async {
    final hours = settings['dateHours'] as Row;
    final day = change['visitDate'] as String;
    if (change['reset'] == true || change['openingTime'] == null) {
      hours.remove(day);
    } else {
      hours[day] = Map.of(change);
    }
    changed();
  }

  @override
  Future<void> updateSettings(Row values) async {
    settings.addAll(values);
    changed();
  }

  @override
  Future<SavedBookingPasscode?> getDailyPasscode() async =>
      (passcode: passcode, validFor: const Duration(hours: 1));
  @override
  Future<void> setDailyPasscode(String code) async {
    passcode = code;
    changed();
  }

  @override
  Future<void> publishHomeNotice(HomeNotice notice) async {
    settings['homeNotice'] = {
      'reason': notice.reason,
      'visitDate': notice.visitDate,
      'active': true,
    };
    changed();
  }

  @override
  Future<void> hideHomeNotice() async {
    settings.remove('homeNotice');
    changed();
  }

  @override
  Future<void> setBookingStatus(String id, String status) async {
    rows.firstWhere((r) => r['id'] == id)['status'] = status;
    changed();
  }

  @override
  Future<Row> validatePass(String token, bool checkIn) async {
    final row = rows.where((r) => r['qrToken'] == token).firstOrNull;
    if (row == null || row['status'] != 'confirmed') {
      return {'valid': false, 'reason': 'invalid_pass'};
    }
    if (checkIn) await setBookingStatus(row['id'], 'completed');
    return {...row, 'valid': true, 'booking': Map.of(row)};
  }

  @override
  Stream<List<VisitNotice>> notices(String uid) => watch(
    () => rows
        .map(
          (r) => VisitNotice(
            r['id'],
            'Sample visit',
            r['bookingReference'],
            r['id'],
            read.contains(r['id']),
          ),
        )
        .toList(),
  );
  @override
  Stream<String> get foregroundMessages => const Stream.empty();
  @override
  Future<bool> enable() async => notificationsEnabled = true;
  @override
  Future<void> disable() async {
    notificationsEnabled = false;
  }

  @override
  Future<void> markRead(String id) async {
    read.add(id);
    changed();
  }

  Future<Row> action(String name, Row data) async {
    switch (name) {
      case 'submitContact':
        return {'sent': true};
      case 'adminSaveKhadim':
        final uid = data['uid'] ?? 'sample-staff-${staff.length + 1}';
        staff.removeWhere((r) => r['uid'] == uid);
        staff.add({
          'uid': uid,
          'id': uid,
          'name': data['name'],
          'phone': data['phone'],
          'permissions': data['permissions'],
          'enabled': data['enabled'],
        });
        break;
      case 'adminDeleteKhadim':
        staff.removeWhere((r) => r['uid'] == data['uid']);
        break;
      case 'assignmentCandidates':
      case 'adminGetAssignmentCandidates':
        return {
          'candidates': [
            for (final s in staff)
              {
                ...s,
                'eligible': s['enabled'] == true,
                'state': 'Available',
                'workload': 0,
                'capacity': 1,
              },
          ],
        };
      case 'adminAssignKhadim':
        final row = rows.firstWhere((r) => r['id'] == data['bookingId']);
        final uid = data['khadimId'];
        if (uid == null) {
          row.remove('assignment');
        } else {
          row['assignment'] = {
            'khadimId': uid,
            'displayName': staff.firstWhere((s) => s['uid'] == uid)['name'],
            'status': 'assigned',
            'revision': 1,
          };
        }
        break;
      case 'khadimVisitStatus':
        final row = rows.firstWhere((r) => r['id'] == data['bookingId']);
        (row['assignment'] as Row)['status'] = data['status'];
        break;
      case 'khadimSetAvailability':
      case 'adminSaveKhadimSchedule':
        schedules.removeWhere(
          (r) =>
              r['khadimId'] == data['khadimId'] &&
              r['visitDate'] == data['visitDate'],
        );
        schedules.add(Map.of(data));
        break;
      default:
        throw StateError('This operation is unavailable in the local demo.');
    }
    changed();
    return {'conflicts': <Object>[]};
  }
}

class DemoAssignments implements assignments.AssignmentRepository {
  DemoAssignments(this.store);
  final DemoStore store;
  @override
  Stream<List<Row>> bookings(String? uid) => store.watch(
    () => store.rows
        .where((r) => uid == null || r['assignment']?['khadimId'] == uid)
        .toList(),
  );
  @override
  Stream<List<Row>> staff() => store.watch(() => List.of(store.staff));
  @override
  Stream<List<Row>> schedules(String? uid) => store.watch(
    () => store.schedules
        .where((r) => uid == null || r['khadimId'] == uid)
        .toList(),
  );
  @override
  Future<Row> call(String name, Row data) => store.action(name, data);
}

class DemoAuth implements AuthRepository {
  DemoAuth(this.store, this.exit);
  final DemoStore store;
  final void Function() exit;
  @override
  Stream<AppUser?> get userChanges => Stream.value(store.user);
  @override
  Future<void> preparePhoneVerification() async {}
  @override
  Future<void> sendCode(String phone) =>
      throw StateError('Select a sample role in the demo menu.');
  @override
  Future<void> verifyCode(String code) =>
      throw StateError('Select a sample role in the demo menu.');
  @override
  Future<void> signOut() async {
    exit();
  }
}
