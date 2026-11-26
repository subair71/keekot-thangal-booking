import 'dart:async';

import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/features/home/presentation/home_booking_sheet.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await Future.wait([loadDeferredRouteLibraries(), loadQuickBookingCard()]);
  await testMain();
}
