import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/core/startup/splash_handoff.dart';

class _DelayedBrandBundle extends CachingAssetBundle {
  final pending = Completer<void>();
  final requested = <String>{};

  @override
  Future<ByteData> load(String key) async {
    if (key == AppBrand.mobileHeroImage || key == AppBrand.officialLogoImage) {
      requested.add(key);
      await pending.future;
    }
    return rootBundle.load(key);
  }
}

void main() {
  testWidgets('cold home waits for the original hero photo and official logo', (
    tester,
  ) async {
    final bundle = _DelayedBrandBundle();
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: bundle,
        child: Builder(
          builder: (context) {
            revealStartupSurface(photoHome: context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    expect(bundle.requested, {
      AppBrand.mobileHeroImage,
      AppBrand.officialLogoImage,
    });
    expect(tester.binding.sendFramesToEngine, isFalse);

    // Navigation to another route must still work while the image is pending.
    revealStartupSurface();
    expect(tester.binding.sendFramesToEngine, isTrue);
    bundle.pending.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
