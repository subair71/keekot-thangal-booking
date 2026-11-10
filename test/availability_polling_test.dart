import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/features/booking/domain/booking_models.dart';

import 'fixtures.dart';

class CountingBookings extends FakeBookings {
  int calls = 0;
  bool fail = false;
  Completer<Availability>? pending;

  @override
  Future<Availability> availability(String day) {
    calls++;
    if (fail) return Future.error(StateError('Availability is offline'));
    return pending?.future ?? super.availability(day);
  }
}

Widget availabilityWatchers(CountingBookings repository) => ProviderScope(
  overrides: [bookingRepositoryProvider.overrideWithValue(repository)],
  child: Column(
    children: List.generate(
      2,
      (_) => Consumer(
        builder: (context, ref, _) {
          ref.watch(availabilityProvider('2030-01-10'));
          return const SizedBox();
        },
      ),
    ),
  ),
);

void main() {
  testWidgets('shares polling, pauses in background and refreshes on return', (
    tester,
  ) async {
    final repository = CountingBookings();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(availabilityWatchers(repository));
    await tester.pump();
    expect(repository.calls, 1);
    await tester.pump(const Duration(seconds: 20));
    expect(repository.calls, 2);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(minutes: 2));
    expect(repository.calls, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(repository.calls, 3);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(minutes: 1));
    expect(repository.calls, 3);
  });

  testWidgets(
    'reuses fresh availability across navigation and preserves its refresh deadline',
    (tester) async {
      final repository = CountingBookings();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final container = ProviderContainer(
        overrides: [bookingRepositoryProvider.overrideWithValue(repository)],
      );
      try {
        final first = container.listen(
          availabilityProvider('2030-01-10'),
          (_, _) {},
        );
        await tester.pump();
        expect(repository.calls, 1);
        first.close();
        await tester.pump();
        await tester.pump(const Duration(seconds: 5));
        final second = container.listen(
          availabilityProvider('2030-01-10'),
          (_, _) {},
        );
        await tester.pump();
        expect(repository.calls, 1);
        expect(second.read().hasValue, isTrue);
        await tester.pump(const Duration(seconds: 15));
        expect(repository.calls, 2);
        second.close();
        await tester.pump();
        await tester.pump(const Duration(seconds: 31));
        await tester.pump();
        expect(repository.calls, 2);
        expect(container.exists(availabilityProvider('2030-01-10')), isFalse);
        container.listen(availabilityProvider('2030-01-10'), (_, _) {});
        await tester.pump();
        expect(repository.calls, 3);
      } finally {
        container.dispose();
      }
    },
  );

  testWidgets('stale dates and explicit invalidation fetch immediately', (
    tester,
  ) async {
    final repository = CountingBookings();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final container = ProviderContainer(
      overrides: [bookingRepositoryProvider.overrideWithValue(repository)],
    );
    try {
      final first = container.listen(
        availabilityProvider('2030-01-10'),
        (_, _) {},
      );
      await tester.pump();
      first.close();
      await tester.pump();
      await tester.pump(const Duration(seconds: 21));
      expect(repository.calls, 1);
      container.listen(availabilityProvider('2030-01-10'), (_, _) {});
      await tester.pump();
      expect(repository.calls, 2);
      container.invalidate(availabilityProvider('2030-01-10'));
      container.read(availabilityProvider('2030-01-10'));
      await tester.pump();
      expect(repository.calls, 3);
      container.listen(availabilityProvider('2030-01-11'), (_, _) {});
      await tester.pump();
      expect(repository.calls, 4);
    } finally {
      container.dispose();
    }
  });

  testWidgets(
    'errors respect the polling interval and manual retry bypasses it',
    (tester) async {
      final repository = CountingBookings()..fail = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(availabilityWatchers(repository));
      await tester.pumpAndSettle();
      expect(repository.calls, 1);
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();
      expect(repository.calls, 2);
      repository.fail = false;
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Consumer).first),
      );
      container.invalidate(availabilityProvider('2030-01-10'));
      await tester.pumpAndSettle();
      expect(repository.calls, 3);
      expect(
        container.read(availabilityProvider('2030-01-10')).hasValue,
        isTrue,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('does not overlap slow requests or publish after disposal', (
    tester,
  ) async {
    final repository = CountingBookings()..pending = Completer<Availability>();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(availabilityWatchers(repository));
    await tester.pump(const Duration(seconds: 40));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(repository.calls, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    repository.pending!.complete(Availability(const [], 0));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
