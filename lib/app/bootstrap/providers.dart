import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/offline/pass_cache.dart';
import '../../features/authentication/data/firebase_auth_repository.dart';
import '../../features/authentication/domain/auth_repository.dart';
import '../../features/booking/data/firebase_booking_repository.dart';
import '../../features/booking/domain/booking_models.dart';
import '../../features/booking/domain/booking_repository.dart';
import '../../features/admin/data/firebase_admin_repository.dart';
import '../../features/admin/domain/admin_repository.dart';
import '../../features/notifications/data/firebase_notification_repository.dart';
import '../../features/notifications/domain/notification_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(FirebaseAuth.instance),
);
final firebaseBookingProvider = Provider(
  (ref) => FirebaseBookingRepository(
    FirebaseFirestore.instance,
    FirebaseFunctions.instanceFor(region: ref.watch(appConfigProvider).region),
  ),
);
final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => ref.watch(firebaseBookingProvider),
);
final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => FirebaseAdminRepository(ref.watch(firebaseBookingProvider)),
);
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final repo = FirebaseNotificationRepository(
    ref.watch(firebaseBookingProvider),
    FirebaseAuth.instance,
    ref.watch(appConfigProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});
final authProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).userChanges,
);
final configurationProvider = StreamProvider<BookingConfiguration>(
  (ref) => ref.watch(bookingRepositoryProvider).watchConfiguration(),
);
final closedDaysProvider = StreamProvider<Set<String>>(
  (ref) => ref.watch(bookingRepositoryProvider).watchClosedDays(),
);
final availabilityProvider = StreamProvider.autoDispose
    .family<Availability, String>((ref, day) {
      final repository = ref.watch(bookingRepositoryProvider);
      final controller = StreamController<Availability>();
      // Reuse a recent result across quick route/day changes without keeping
      // Cloud Function polling alive when no screen is watching this date.
      final cache = ref.keepAlive();
      Timer? refreshTimer, expiryTimer;
      var disposed = false,
          refreshing = false,
          observed = true,
          recentResult = false;
      bool isActive() {
        final state = WidgetsBinding.instance.lifecycleState;
        return state == null || state == AppLifecycleState.resumed;
      }

      Future<void> refresh() async {
        if (disposed || refreshing || !observed || !isActive()) return;
        refreshing = true;
        refreshTimer?.cancel();
        try {
          final availability = await repository.availability(day);
          if (!disposed) {
            recentResult = true;
            controller.add(availability);
          }
        } catch (error, stack) {
          // Riverpod can detach and reattach a dependency during a rebuild.
          // Keep the retry interval after failures too, rather than retrying
          // once per rebuild. Explicit invalidation still retries immediately.
          recentResult = true;
          if (!disposed) controller.addError(error, stack);
        } finally {
          refreshing = false;
          if (!disposed) {
            refreshTimer = Timer(const Duration(seconds: 20), () {
              recentResult = false;
              unawaited(refresh());
            });
          }
        }
      }

      ref.onCancel(() {
        if (disposed) return;
        observed = false;
        expiryTimer?.cancel();
        expiryTimer = Timer(const Duration(seconds: 30), cache.close);
      });
      ref.onResume(() {
        observed = true;
        expiryTimer?.cancel();
        if (!recentResult) unawaited(refresh());
      });
      // Browser visibility changes and mobile backgrounding should not keep
      // issuing requests. Refresh immediately on return if still observed.
      final lifecycle = AppLifecycleListener(
        onResume: () => unawaited(refresh()),
      );
      ref.onDispose(() {
        disposed = true;
        lifecycle.dispose();
        expiryTimer?.cancel();
        refreshTimer?.cancel();
        unawaited(controller.close());
      });
      unawaited(refresh());
      return controller.stream;
    });
final myBookingsProvider = StreamProvider.autoDispose<List<VisitBooking>>((
  ref,
) {
  // These own-account queries depend on identity, not refreshed token claims.
  // Keep the listener when the UID is unchanged; sign-out or an account switch
  // still replaces it immediately.
  final uid = ref.watch(
    authProvider.select((value) => value.asData?.value?.id),
  );
  return uid == null
      ? Stream.value([])
      : ref
            .watch(bookingRepositoryProvider)
            .bookings(uid)
            .map((bookings) {
              PassCache.saveAll(bookings);
              return bookings;
            });
});
final bookingProvider = StreamProvider.autoDispose
    .family<VisitBooking?, String>((ref, id) {
      final user = ref.watch(authProvider).asData?.value;
      return user == null
          ? Stream.value(null)
          : ref.watch(bookingRepositoryProvider).booking(id).map(_remember);
    });
VisitBooking? _remember(VisitBooking? booking) {
  if (booking != null) PassCache.save(booking);
  return booking;
}

final publicPassProvider = StreamProvider.autoDispose
    .family<VisitBooking?, String>((ref, token) {
      if (token.isEmpty) return Stream.value(null);
      return FirebaseFirestore.instance
          .doc('publicPasses/$token')
          .snapshots()
          .map((doc) => doc.exists ? VisitBooking.fromMap(doc.data()!) : null)
          .map(_remember);
    });
final noticesProvider = StreamProvider.autoDispose<List<VisitNotice>>((ref) {
  final uid = ref.watch(
    authProvider.select((value) => value.asData?.value?.id),
  );
  return uid == null
      ? Stream.value([])
      : ref.watch(notificationRepositoryProvider).notices(uid);
});
final adminDashboardProvider = FutureProvider.autoDispose<Map<String, int>>(
  (ref) => ref.watch(adminRepositoryProvider).dashboard(),
);
final adminBookingsProvider = StreamProvider.autoDispose
    .family<List<VisitBooking>, String>(
      (ref, day) => ref.watch(adminRepositoryProvider).bookingsForDate(day),
    );

class BookingDraft {
  const BookingDraft({this.slot, this.visitors = 1, this.requestId = ''});
  final VisitSlot? slot;
  final int visitors;
  final String requestId;
}

class DraftController extends Notifier<BookingDraft> {
  @override
  BookingDraft build() => const BookingDraft();
  void select(VisitSlot slot, int visitors) {
    final random = Random.secure();
    state = BookingDraft(
      slot: slot,
      visitors: visitors,
      requestId: List.generate(
        24,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join(),
    );
  }

  void clear() => state = const BookingDraft();
}

final draftProvider = NotifierProvider<DraftController, BookingDraft>(
  DraftController.new,
);

final foregroundMessagesProvider = StreamProvider<String>(
  (ref) => ref.watch(notificationRepositoryProvider).foregroundMessages,
);
