import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/router/deferred_page.dart';

void main() {
  testWidgets('a failed page download can be retried and reused', (
    tester,
  ) async {
    var attempts = 0;
    var download = Completer<void>();
    Future<void> load() {
      attempts++;
      return download.future;
    }

    Widget screen(String title) => ProviderScope(
      child: MaterialApp(
        home: Scaffold(body: DeferredPage(load, () => Text(title))),
      ),
    );

    await tester.pumpWidget(screen('First page'));
    expect(attempts, 1);
    expect(find.text('First page'), findsNothing);
    download.completeError(StateError('Offline'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);

    download = Completer<void>();
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(attempts, 2);
    download.complete();
    await tester.pumpAndSettle();
    expect(find.text('First page'), findsOneWidget);

    await tester.pumpWidget(screen('Second page'));
    expect(find.text('Second page'), findsOneWidget);
    expect(attempts, 2);
  });
}
