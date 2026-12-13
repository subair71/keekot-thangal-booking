import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/app_brand.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/core/widgets/app_shell.dart';
import 'package:keekot_thangal/features/home/presentation/home_welcome_hero.dart';

import 'fixtures.dart';

class _DelayedBrandBundle extends CachingAssetBundle {
  final pending = Completer<void>();
  bool requestedHero = false;

  @override
  Future<ByteData> load(String key) async {
    if (key == AppBrand.mobileHeroImage) {
      requestedHero = true;
      await pending.future;
    }
    return rootBundle.load(key);
  }
}

void main() {
  testWidgets('home can paint while its photo is loading', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final bundle = _DelayedBrandBundle();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuth(user: null)),
          bookingRepositoryProvider.overrideWithValue(FakeBookings()),
        ],
        child: MaterialApp(
          home: DefaultAssetBundle(
            bundle: bundle,
            child: AppShell(
              uri: Uri.parse('/'),
              child: const HomeWelcomeHero(mobile: true),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(bundle.requestedHero, isTrue);
    expect(tester.binding.sendFramesToEngine, isTrue);
    expect(find.byKey(const ValueKey('home-hero-booking')), findsOneWidget);
    bundle.pending.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
