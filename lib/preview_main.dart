// Standalone Android design preview. No Firebase project, SMS, or real
// bookings are accessed. This target is restricted to explicit debug builds.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap/providers.dart';
import 'features/authentication/domain/auth_repository.dart';
import 'features/booking/domain/booking_models.dart';
import 'features/booking/domain/booking_repository.dart';
import 'features/nikah/application/nikah_launch.dart';
import 'features/notifications/domain/notification_repository.dart';

const _enabled = bool.fromEnvironment('KEEKKOTT_OFFLINE_PREVIEW');

void main() {
  if (!kDebugMode || !_enabled) {
    throw StateError('Offline preview requires an explicit debug build.');
  }
  WidgetsFlutterBinding.ensureInitialized();
  final auth = _PreviewAuth();
  final booking = _PreviewBooking();
  final notifications = _PreviewNotifications();
  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        bookingRepositoryProvider.overrideWithValue(booking),
        notificationRepositoryProvider.overrideWithValue(notifications),
        nikahLaunchedProvider.overrideWithValue(false),
        publicPassProvider.overrideWith((ref, token) => Stream.value(null)),
      ],
      child: const KeekotApp(),
    ),
  );
}

class _PreviewAuth implements AuthRepository {
  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? _user;
  bool _codeRequested = false;

  @override
  Stream<AppUser?> get userChanges async* {
    yield _user;
    yield* _changes.stream;
  }

  @override
  Future<void> preparePhoneVerification() async {}

  @override
  Future<void> sendCode(String phone) async {
    if (phone.replaceAll(RegExp(r'\D'), '') != '919999999999') {
      throw StateError('Preview: use the displayed sample number only.');
    }
    _codeRequested = true;
  }

  @override
  Future<void> verifyCode(String code) async {
    if (!_codeRequested || code.trim() != '000000') {
      throw StateError('Preview: enter the sample OTP 000000.');
    }
    _user = const AppUser('preview-visitor', '+919999999999');
    _codeRequested = false;
    _changes.add(_user);
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _codeRequested = false;
    _changes.add(null);
  }
}

class _PreviewBooking implements BookingRepository {
  static const configuration = BookingConfiguration(
    openingTime: '09:00',
    closingTime: '19:00',
    slotDurationMinutes: 10,
    bookingWindowDays: 7,
    allowSameDayBooking: true,
    maxVisitorsPerBooking: 4,
    defaultSlotCapacity: 12,
    bookingEnabled: true,
    reminderEnabled: false,
    reminderMinutes: 30,
    environment: 'preview',
  );
  final _changes = StreamController<void>.broadcast();
  final _bookings = <VisitBooking>[];
  SlotHold? _hold;
  int _next = 1;

  @override
  Future<BookingGrant> verifyPasscode(String passcode) async {
    if (passcode.trim() != '2468') {
      throw StateError('Preview passcode is 2468.');
    }
    return (token: 'offline-preview-only', validFor: const Duration(hours: 1));
  }

  @override
  Stream<BookingConfiguration> watchConfiguration() =>
      Stream.value(configuration);

  @override
  Stream<Set<String>> watchClosedDays() => Stream.value(<String>{});

  @override
  Future<Availability> availability(String day) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return Availability(
      const SlotGenerator()
          .generate(day, configuration)
          .where((slot) => slot.startAt > now)
          .toList(),
      now,
    );
  }

  @override
  Future<SlotHold?> activeHold() async {
    if ((_hold?.expiresAt ?? 0) <= DateTime.now().millisecondsSinceEpoch) {
      _hold = null;
    }
    return _hold;
  }

  @override
  Future<SlotHold> createHold(
    VisitSlot slot,
    int visitors,
    String requestId, {
    String? bookingToken,
  }) async {
    if (bookingToken != 'offline-preview-only' ||
        !slot.accepts(visitors) ||
        slot.startAt <= DateTime.now().millisecondsSinceEpoch) {
      throw StateError('Choose an available sample slot.');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    return _hold = SlotHold(
      id: 'demo-hold-${_next++}',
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
    if (_hold?.id == id) _hold = null;
  }

  @override
  Future<String> confirm(
    String holdId,
    String name,
    String address, {
    String? visitorPhone,
    String? bookingToken,
  }) async {
    final hold = await activeHold();
    if (bookingToken != 'offline-preview-only' ||
        hold == null ||
        hold.id != holdId) {
      throw StateError('Sample hold expired. Choose another slot.');
    }
    final slot = const SlotGenerator()
        .generate(hold.visitDate, configuration)
        .firstWhere((item) => item.id == hold.slotId);
    final id = 'DEMO-${_next++}';
    _bookings.add(VisitBooking(
      id: id,
      reference: id,
      visitorName: 'DEMO ONLY - NOT VALID FOR ENTRY',
      phoneMasked: 'Sample visitor',
      visitDate: hold.visitDate,
      startTime: hold.startTime,
      endTime: hold.endTime,
      startAt: slot.startAt,
      endAt: slot.endAt,
      visitors: hold.visitors,
      status: 'confirmed',
      qrToken: 'DEMO-NOT-VALID-FOR-ENTRY-$id',
      tokenStart: 1,
      tokenEnd: 1,
    ));
    _hold = null;
    _changes.add(null);
    return id;
  }

  @override
  Stream<List<VisitBooking>> bookings(String uid) async* {
    yield List.unmodifiable(_bookings);
    await for (final _ in _changes.stream) {
      yield List.unmodifiable(_bookings);
    }
  }

  VisitBooking? _find(String id) {
    for (final booking in _bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  @override
  Stream<VisitBooking?> booking(String id) async* {
    yield _find(id);
    await for (final _ in _changes.stream) {
      yield _find(id);
    }
  }

  @override
  Future<void> cancel(String id, String reason) async {
    final old = _find(id);
    if (old == null || !old.canCancel) return;
    final index = _bookings.indexOf(old);
    _bookings[index] = VisitBooking(
      id: old.id,
      reference: old.reference,
      visitorName: old.visitorName,
      phoneMasked: old.phoneMasked,
      visitDate: old.visitDate,
      startTime: old.startTime,
      endTime: old.endTime,
      startAt: old.startAt,
      endAt: old.endAt,
      visitors: old.visitors,
      status: 'cancelled',
      qrToken: old.qrToken,
      tokenStart: old.tokenStart,
      tokenEnd: old.tokenEnd,
    );
    _changes.add(null);
  }
}

class _PreviewNotifications implements NotificationRepository {
  @override
  Stream<List<VisitNotice>> notices(String uid) => Stream.value([]);
  @override
  Stream<String> get foregroundMessages => const Stream.empty();
  @override
  Future<bool> enable() async => false;
  @override
  Future<void> disable() async {}
  @override
  Future<void> markRead(String id) async {}
  @override
  void dispose() {}
}
