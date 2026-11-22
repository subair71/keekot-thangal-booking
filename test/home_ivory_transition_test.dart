import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/features/home/presentation/home_ivory_transition.dart';

void main() {
  testWidgets('hero and ivory content meet through a painted gradient', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(children: [HomeIvoryTransition()]),
        ),
      ),
    );

    final transition = find.byKey(const ValueKey('home-ivory-blend'));
    expect(transition, findsOneWidget);
    expect(tester.getSize(transition), const Size(390, 84));
    expect(
      find.descendant(of: transition, matching: find.byType(CustomPaint)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
