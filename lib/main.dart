import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

import 'features/demo/demo_app.dart';
import 'app/theme/app_theme.dart';
import 'core/config/app_config.dart';
import 'core/startup/splash_handoff.dart';
import 'core/widgets/components.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) usePathUrlStrategy();
  const config = AppConfig();
  // Error metadata contains no names, numbers, tokens, or booking payloads.
  FlutterError.onError = (details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    } else {
      debugPrint('Flutter error: ${details.exception.runtimeType}');
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled app error: ${error.runtimeType}');
    return true;
  };
  try {
    // A failed SDK module download can leave initialization pending on web.
    await _initializeServices(config).timeout(const Duration(seconds: 30));
    // Persistent Firestore disk caching is deliberately not enabled for shared visitor devices.
    runApp(const AppSessionHost());
  } catch (e) {
    debugPrint('Startup failed: ${e.runtimeType}');
    runApp(
      AppSessionHost(
        unavailable: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          builder: (context, child) => AppTextScaler.wrap(context, child!),
          home: Builder(
            builder: (context) {
              revealStartupSurface();
              return const Scaffold(
                body: PageContainer(
                  width: 620,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EmptyState(
                        title: 'Visit booking will be available soon',
                        detail:
                            'The service is being prepared. Please check again later.',
                      ),
                      DemoEntry(),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

Future<void> _initializeServices(AppConfig config) async {
  if (!config.configured) throw StateError('Missing project configuration');
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: config.apiKey,
      appId: config.appId,
      messagingSenderId: config.senderId,
      projectId: config.projectId,
      authDomain: config.authDomain,
      storageBucket: config.storageBucket,
    ),
  );
  if (config.emulators) {
    if (config.environment == 'production' ||
        !config.projectId.startsWith('demo-')) {
      throw StateError('Emulators require a demo project');
    }
    await FirebaseAuth.instance.useAuthEmulator(config.host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(config.host, 8080);
    FirebaseFunctions.instanceFor(
      region: config.region,
    ).useFunctionsEmulator(config.host, 5001);
  } else {
    if (kIsWeb && config.appCheckKey.isEmpty) {
      throw StateError('App Check configuration is required');
    }
    // App Check and analytics setup are independent once Firebase Core is
    // ready. Start both together, but complete both before exposing the app.
    final analytics = FirebaseAnalytics.instance;
    await Future.wait<void>([
      _initializeAppCheck(config),
      analytics.setAnalyticsCollectionEnabled(config.analytics),
    ]);
    if (config.analytics) {
      unawaited(analytics.logAppOpen().catchError((Object _) {}));
    }
  }
}

Future<void> _initializeAppCheck(AppConfig config) async {
  final appCheck = FirebaseAppCheck.instance;
  await appCheck.activate(
    providerWeb: ReCaptchaEnterpriseProvider(config.appCheckKey),
  );
  await appCheck.setTokenAutoRefreshEnabled(true);
}
