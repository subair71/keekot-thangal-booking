import '../core/localization/app_language.dart';

import '../core/localization/maqam_localizations.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import 'router/app_router.dart';
import 'bootstrap/providers.dart';
import 'theme/app_theme.dart';
import 'theme/presentation_platform.dart';

final _baseTheme = Provider.family<ThemeData, TargetPlatform>(
  (ref, platform) => buildTheme(),
);
final _localizedTheme = Provider.family<ThemeData, (TargetPlatform, String)>((
  ref,
  key,
) {
  final theme = ref.watch(_baseTheme(key.$1));
  return key.$2 == 'ml'
      ? theme.copyWith(
          textTheme: theme.textTheme.apply(fontFamily: 'Noto Sans Malayalam'),
        )
      : theme;
});

class KeekotApp extends ConsumerWidget {
  const KeekotApp({super.key});
  static final _messenger = GlobalKey<ScaffoldMessengerState>();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final router = ref.watch(routerProvider);
    if (config.configured) {
      ref.listen(foregroundMessagesProvider, (_, next) {
        final message = next.asData?.value;
        if (message != null) {
          _messenger.currentState?.showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
      });
    }
    return LanguageRoot(
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          locale: Locale(AppLanguage.of(context)),
          supportedLocales: const [Locale('en'), Locale('ml')],
          localizationsDelegates: maqamLocalizationDelegates,
          scaffoldMessengerKey: _messenger,
          title: AppBrand.title,
          debugShowCheckedModeBanner: false,
          theme: ref.watch(
            _localizedTheme((presentationPlatform, AppLanguage.of(context))),
          ),
          routerConfig: router,
          builder: (context, child) {
            final content = SanctuaryLayout.mobile(context)
                ? Theme(
                    data: mobileSanctuaryTheme(
                      Theme.of(context),
                      language: AppLanguage.of(context),
                    ),
                    child: child!,
                  )
                : child!;
            final surface = AppTextScaler.wrap(
              context,
              config.environment == 'production'
                  ? content
                  : Column(
                      children: [
                        Material(
                          color: AppColors.gold,
                          child: SafeArea(
                            bottom: false,
                            child: SizedBox(
                              width: double.infinity,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 6,
                                ),
                                child: Text(
                                  config.environment == 'preview'
                                      ? 'DEMO ONLY · No real bookings\nTest: 9999999999 · OTP 000000 · Passcode 2468'
                                      : '${config.environment.toUpperCase()} · Test bookings only',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 10,
                                    height: 1.25,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: MediaQuery.removePadding(
                            context: context,
                            removeTop: true,
                            child: content,
                          ),
                        ),
                      ],
                    ),
            );
            if (kIsWeb) return surface;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.dark,
                statusBarBrightness: Brightness.light,
                systemNavigationBarColor: SanctuaryPremiumColors.surface,
                systemNavigationBarIconBrightness: Brightness.dark,
                systemNavigationBarDividerColor: Colors.transparent,
              ),
              child: surface,
            );
          },
        ),
      ),
    );
  }
}
