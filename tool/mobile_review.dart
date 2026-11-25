// Local visual QA entry point. Production builds use lib/main.dart.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/core/config/app_config.dart';
import 'package:keekot_thangal/features/notifications/domain/notification_repository.dart';
import '../test/fixtures.dart';

class _ReviewConfig extends AppConfig {
  @override
  String get environment => 'development';
  @override
  bool get configured => true;
}

class _LocalNotices implements NotificationRepository {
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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(_ReviewConfig()),
        authRepositoryProvider.overrideWithValue(FakeAuth()),
        bookingRepositoryProvider.overrideWithValue(
          FakeBookings(items: [sampleBooking(visitorName: 'Amina M.')]),
        ),
        notificationRepositoryProvider.overrideWithValue(_LocalNotices()),
      ],
      child: const KeekotApp(),
    ),
  );
}
