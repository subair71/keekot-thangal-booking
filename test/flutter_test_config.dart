import 'dart:async';

import 'package:keekot_thangal/app/router/app_router.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await loadDeferredRouteLibraries();
  await testMain();
}
