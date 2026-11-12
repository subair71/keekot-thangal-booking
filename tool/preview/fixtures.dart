// Isolated in-memory UI review data. This file is never imported by lib/main.dart.
import 'dart:async';
import 'package:keekot_thangal/core/utils/visit_clock.dart';
import 'package:keekot_thangal/features/authentication/domain/auth_repository.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';
import 'package:keekot_thangal/features/booking/domain/booking_repository.dart';
import 'package:keekot_thangal/features/booking/data/firebase_booking_repository.dart';
import 'package:keekot_thangal/features/admin/domain/admin_repository.dart';
import 'package:keekot_thangal/features/assignments/assignment_repository.dart';
import 'package:keekot_thangal/features/notifications/domain/home_notice.dart';
import 'package:keekot_thangal/features/notifications/domain/notification_repository.dart';

class PreviewStore {
  final changes = StreamController<void>.broadcast();
  final auth = PreviewAuth();
  final closed = <String>{};
  final blocks = <String, Map<String, String>>{};
  final contacts = <Record>[];
  final notices = <VisitNotice>[];
  SlotHold? hold;
  Record settings = {
    'openingTime': '07:00',
    'closingTime': '19:00',
    'slotDurationMinutes': 30,
    'bookingWindowDays': 7,
    'allowSameDayBooking': true,
    'maxVisitorsPerBooking': 6,
    'defaultSlotCapacity': 12,
    'bookingEnabled': true,
    'reminderEnabled': true,
    'reminderMinutes': 60,
    'arrivalMinutes': 10,
    'environment': 'preview',
    'dateHours': <String, dynamic>{},
  };
  final staff = <Record>[
    {
      'id': 'preview-khadim',
      'uid': 'preview-khadim',
      'name': 'Preview · Abdullah',
      'phone': '+910000000001',
      'enabled': true,
      'permissions': ['bookings', 'slots', 'settings', 'gate'],
    },
    {
      'id': 'preview-other',
      'uid': 'preview-other',
      'name': 'Preview · Ibrahim',
      'phone': '+910000000002',
      'enabled': true,
      'permissions': ['bookings'],
    },
  ];
  final schedules = <Record>[];
  final records = <Record>[];
  PreviewStore() {
    for (var i = 0; i < 5; i++) {
      final day = i < 4
          ? VisitClock.today()
          : VisitClock.dayKey(VisitClock.now().add(const Duration(days: 1)));
      records.add({
        'id': 'preview-$i',
        'bookingId': 'preview-$i',
        'bookingReference': 'PREVIEW-${i + 1}',
        'visitorName': [
          'Preview · Ameen',
          'Preview · Haneef',
          'Preview · Yusuf',
          'Preview · Faris',
          'Preview · Visitor',
        ][i],
        'visitorAddress': 'Preview address, Chavakkad',
        'visitorPhone': '+910000000000',
        'phoneNumberMasked': '+91 ••••• 0000',
        'userId': 'preview-visitor',
        'visitDate': day,
        'startTime': '10:00',
        'endTime': '10:30',
        'startAt': VisitClock.epoch(day, '10:00'),
        'endAt': VisitClock.epoch(day, '10:30'),
        'visitorCount': 2,
        'tokenStart': i * 2 + 1,
        'tokenEnd': i * 2 + 2,
        'status': i == 3 ? 'cancelled' : 'confirmed',
        'qrToken': 'preview_${i.toString().padLeft(35, '0')}',
        'passViewToken': 'preview-$i',
        if (i > 0)
          'assignment': {
            'khadimId': 'preview-khadim',
            'displayName': 'Preview · Abdullah',
            'status': i == 2 ? 'inProgress' : 'assigned',
            'revision': 1,
          },
      });
    }
    for (final person in staff) {
      schedules.add({
        'id': 'schedule-${person['id']}',
        'khadimId': person['id'],
        'visitDate': VisitClock.today(),
        'hours': [
          {'start': '07:00', 'end': '19:00'},
        ],
        'breaks': [
          {'start': '12:30', 'end': '13:00'},
        ],
        'unavailable': <Record>[],
        'available': true,
        'capacity': 2,
      });
    }
    notices.add(
      const VisitNotice(
        'notice-1',
        'Your visit is confirmed',
        'Your preview pass is ready.',
        'preview-4',
        false,
      ),
    );
  }
  BookingConfiguration get config => BookingConfiguration.fromMap(settings);
  void notify() => changes.add(null);
  Stream<T> watch<T>(T Function() read) async* {
    yield read();
    yield* changes.stream.map((_) => read());
  }

  Record row(String id) => records.firstWhere((r) => r['id'] == id);
  List<VisitBooking> get bookings => records.map(VisitBooking.fromMap).toList();
}

class PreviewAuth implements AuthRepository {
  AppUser? user;
  String number = '+910000000000';
  final changes = StreamController<AppUser?>.broadcast();
  void role(String role) {
    user = role == 'guest'
        ? null
        : AppUser(
            'preview-$role',
            number,
            admin: role == 'admin',
            khadim: role == 'khadim',
            permissions: role == 'khadim'
                ? const ['bookings', 'slots', 'settings', 'gate']
                : const [],
          );
    changes.add(user);
  }

  @override
  Stream<AppUser?> get userChanges async* {
    yield user;
    yield* changes.stream;
  }

  @override
  Future<void> sendCode(String phone) async {
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      throw StateError('Enter a valid phone number.');
    }
    number = phone;
  }

  @override
  Future<void> verifyCode(String code) async {
    if (code != '123456') throw StateError('Preview code is 123456.');
    role('visitor');
  }

  @override
  Future<void> signOut() async => role('guest');
}

class PreviewBookings implements BookingRepository {
  PreviewBookings(this.s);
  final PreviewStore s;
  @override
  Stream<BookingConfiguration> watchConfiguration() => s.watch(() => s.config);
  @override
  Stream<Set<String>> watchClosedDays() => s.watch(() => Set.of(s.closed));
  @override
  Future<Availability> availability(String day) async => Availability(
    const SlotGenerator()
        .generate(day, s.config)
        .map(
          (slot) => VisitSlot(
            id: slot.id,
            visitDate: slot.visitDate,
            startTime: slot.startTime,
            endTime: slot.endTime,
            startAt: slot.startAt,
            endAt: slot.endAt,
            capacity: slot.capacity,
            remaining: slot.remaining,
            status: slot.startAt <= DateTime.now().millisecondsSinceEpoch
                ? SlotStatus.past
                : s.blocks[day]?.containsKey(slot.startTime) == true
                ? SlotStatus.blocked
                : slot.status,
            reason: s.blocks[day]?[slot.startTime] ?? '',
          ),
        )
        .toList(),
    DateTime.now().millisecondsSinceEpoch,
    closed: s.closed.contains(day),
    reason: s.closed.contains(day) ? 'Preview closure' : '',
  );
  @override
  Future<SlotHold?> activeHold() async => s.hold;
  @override
  Future<SlotHold> createHold(
    VisitSlot slot,
    int visitors,
    String requestId,
  ) async {
    if (!slot.accepts(visitors)) throw StateError('This slot is unavailable.');
    final now = DateTime.now().millisecondsSinceEpoch;
    return s.hold = SlotHold(
      id: 'preview-hold',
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
    s.hold = null;
  }

  @override
  Future<String> confirm(
    String holdId,
    String name,
    String address, {
    String? visitorPhone,
  }) async {
    final h = s.hold;
    if (h == null || h.expiresAt < DateTime.now().millisecondsSinceEpoch) {
      throw StateError('Hold expired');
    }
    final phone = visitorPhone ?? s.auth.user!.phone;
    if (s.auth.user?.admin != true &&
        s.records
                .where(
                  (r) =>
                      r['visitDate'] == h.visitDate &&
                      r['visitorPhone'] == phone &&
                      r['status'] == 'confirmed',
                )
                .length >=
            2) {
      throw StateError('This phone already has two bookings for this date.');
    }
    final id = 'preview-${s.records.length}';
    s.records.add({
      'id': id,
      'bookingId': id,
      'bookingReference': id.toUpperCase(),
      'visitorName': name,
      'visitorAddress': address,
      'visitorPhone': phone,
      'visitDate': h.visitDate,
      'startTime': h.startTime,
      'endTime': h.endTime,
      'startAt': VisitClock.epoch(h.visitDate, h.startTime),
      'endAt': VisitClock.epoch(h.visitDate, h.endTime),
      'visitorCount': h.visitors,
      'tokenStart': s.records.length * 2 + 1,
      'tokenEnd': s.records.length * 2 + h.visitors,
      'status': 'confirmed',
      'qrToken': id.padRight(43, '0'),
      'bookedByUid': s.auth.user!.id,
      'bookedByRole': s.auth.user!.admin
          ? 'admin'
          : s.auth.user!.khadim
          ? 'khadim'
          : 'visitor',
      'bookingSource': visitorPhone == null ? 'self' : 'staff',
    });
    s.hold = null;
    s.notify();
    return id;
  }

  @override
  Stream<List<VisitBooking>> bookings(String uid) => s.watch(() => s.bookings);
  @override
  Stream<VisitBooking?> booking(String id) =>
      s.watch(() => s.bookings.where((b) => b.id == id).firstOrNull);
  @override
  Future<void> cancel(String id, String reason) async {
    s.row(id)['status'] = 'cancelled';
    s.notify();
  }
}

class PreviewAdmin implements AdminRepository {
  PreviewAdmin(this.s);
  final PreviewStore s;
  @override
  Future<Map<String, int>> dashboard() async => {
    'bookingsToday': s.records
        .where((r) => r['visitDate'] == VisitClock.today())
        .length,
    'visitorsToday': s.records
        .where((r) => r['visitDate'] == VisitClock.today())
        .fold(0, (n, r) => n + (r['visitorCount'] as int)),
    'upcoming': s.bookings.where((b) => b.upcoming).length,
    'availableSlots': 24,
    'fullSlots': 0,
    'cancelled': s.records.where((r) => r['status'] == 'cancelled').length,
  };
  @override
  Stream<List<VisitBooking>> bookingsForDate(String date) =>
      s.watch(() => s.bookings.where((b) => b.visitDate == date).toList());
  @override
  Future<List<VisitBooking>> exportBookingsForDate(String date) async =>
      s.bookings.where((b) => b.visitDate == date).toList();
  @override
  Future<void> updateSettings(Record settings) async {
    s.settings.addAll(settings);
    s.notify();
  }

  @override
  Future<void> setDateHours(Record change) async {
    final hours = s.settings['dateHours'] as Map;
    final day = change['visitDate'];
    if (change['reset'] == true) {
      hours.remove(day);
    } else {
      hours[day] = {
        'openingTime': change['openingTime'],
        'closingTime': change['closingTime'],
      };
    }
    s.notify();
  }

  @override
  Future<void> updateSlots(Record change) async {
    final day = change['visitDate'] as String;
    if (change['wholeDay'] == true) {
      if (change['blocked'] == true) {
        s.closed.add(day);
      } else {
        s.closed.remove(day);
      }
    } else {
      final block = s.blocks.putIfAbsent(day, () => {});
      if (change['blocked'] == true) {
        block['${change['startTime']}'] =
            '${change['reason'] ?? 'Unavailable'}';
      } else {
        block.remove(change['startTime']);
      }
    }
    s.notify();
  }

  @override
  Future<void> publishHomeNotice(HomeNotice notice) async {
    s.settings['homeNotice'] = {
      'visitDate': notice.visitDate,
      'reason': notice.reason,
      'active': true,
    };
    s.notify();
  }

  @override
  Future<void> hideHomeNotice() async {
    s.settings.remove('homeNotice');
    s.notify();
  }

  @override
  Future<void> setBookingStatus(String id, String status) async {
    s.row(id)['status'] = status;
    s.notify();
  }

  @override
  Future<Record> validatePass(String token, bool checkIn) async {
    final row = s.records.where((r) => r['qrToken'] == token).firstOrNull;
    if (row == null) return {'valid': false, 'reason': 'not_found'};
    if (row['status'] != 'confirmed') {
      return {
        'valid': false,
        'status': row['status'],
        'reason': row['status'] == 'completed' ? 'already_used' : row['status'],
      };
    }
    if (checkIn) {
      row['status'] = 'completed';
      s.notify();
    }
    return {
      'valid': true,
      'status': row['status'],
      'bookingReference': row['bookingReference'],
      'visitDate': row['visitDate'],
      'timeSlot': '${row['startTime']} – ${row['endTime']}',
      'visitorCount': row['visitorCount'],
    };
  }
}

class PreviewAssignments implements AssignmentRepository {
  PreviewAssignments(this.s);
  final PreviewStore s;
  @override
  Stream<List<Record>> bookings(String? uid) => s.watch(
    () => s.records
        .where(
          (r) => uid == null || (r['assignment'] as Map?)?['khadimId'] == uid,
        )
        .toList(),
  );
  @override
  Stream<List<Record>> schedules(String? uid) => s.watch(
    () =>
        s.schedules.where((r) => uid == null || r['khadimId'] == uid).toList(),
  );
  @override
  Stream<List<Record>> staff() => s.watch(() => s.staff);
  @override
  Future<Record> call(String name, Record data) async {
    if (name == 'assignmentCandidates') {
      return {
        'candidates': [
          for (final p in s.staff)
            {
              'uid': p['id'],
              'name': p['name'],
              'eligible': p['enabled'] == true,
              'state': 'Available',
              'workload': 0,
              'capacity': 2,
              'reason': '',
            },
        ],
      };
    }
    if (name == 'adminAssignKhadim') {
      final b = s.row(data['bookingId']);
      final p = s.staff.where((r) => r['id'] == data['khadimId']).firstOrNull;
      b['assignment'] = p == null
          ? null
          : {
              'khadimId': p['id'],
              'displayName': p['name'],
              'status': 'assigned',
              'revision': (data['revision'] as int) + 1,
            };
    } else if (name == 'khadimVisitStatus') {
      (s.row(data['bookingId'])['assignment'] as Map)['status'] =
          data['status'];
    } else if (name == 'adminSaveKhadimSchedule' ||
        name == 'khadimSetAvailability') {
      final found = s.schedules
          .where(
            (r) =>
                r['khadimId'] == data['khadimId'] &&
                r['visitDate'] == data['visitDate'],
          )
          .firstOrNull;
      if (found == null && name == 'khadimSetAvailability') {
        throw StateError('No assigned working schedule for this date.');
      }
      if (found == null) {
        s.schedules.add({'id': 'schedule-${s.schedules.length}', ...data});
      } else {
        found.addAll(data);
      }
    } else {
      throw UnsupportedError('Unknown preview operation: $name');
    }
    s.notify();
    return {'conflicts': <Record>[]};
  }
}

class PreviewGateway implements FirebaseBookingRepository {
  PreviewGateway(this.s);
  final PreviewStore s;
  @override
  Future<Record> call(String method, Record data) async {
    if (method == 'adminDeleteKhadim') {
      s.staff.removeWhere((r) => r['id'] == data['uid']);
    } else if (method == 'adminSaveKhadim') {
      final uid = data['uid'] ?? 'preview-staff-${s.staff.length}';
      s.staff.removeWhere((r) => r['id'] == uid);
      s.staff.add({...data, 'id': uid, 'uid': uid}..remove('password'));
    } else {
      throw UnsupportedError('Unknown preview operation: $method');
    }
    s.notify();
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class PreviewNotifications implements NotificationRepository {
  PreviewNotifications(this.s);
  final PreviewStore s;
  @override
  Stream<List<VisitNotice>> notices(String uid) => s.watch(() => s.notices);
  @override
  Stream<String> get foregroundMessages => const Stream.empty();
  @override
  Future<bool> enable() async => false;
  @override
  Future<void> disable() async {}
  @override
  Future<void> markRead(String id) async {
    final i = s.notices.indexWhere((n) => n.id == id);
    if (i >= 0) {
      final n = s.notices[i];
      s.notices[i] = VisitNotice(n.id, n.title, n.body, n.bookingId, true);
      s.notify();
    }
  }

  @override
  void dispose() {}
}
