// Run only for local design review: flutter run -d chrome -t tool/design_preview.dart
// No Firebase initialization; no requests to production services.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/app/theme/mobile_text_scaler.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/features/admin/data/slot_closures.dart';
import 'package:keekot_thangal/features/admin/presentation/khadim_page.dart';
import 'package:keekot_thangal/features/assignments/assignment_repository.dart';
import 'preview/fixtures.dart';

final previewStore = PreviewStore();
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final role = Uri.base.queryParameters['role'] ?? 'guest';
  previewStore.auth.role(
    ['guest', 'visitor', 'admin', 'khadim'].contains(role) ? role : 'guest',
  );
  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(previewStore.auth),
        bookingRepositoryProvider.overrideWithValue(
          PreviewBookings(previewStore),
        ),
        firebaseBookingProvider.overrideWithValue(PreviewGateway(previewStore)),
        adminRepositoryProvider.overrideWithValue(PreviewAdmin(previewStore)),
        notificationRepositoryProvider.overrideWithValue(
          PreviewNotifications(previewStore),
        ),
        assignmentsRepositoryProvider.overrideWithValue(
          PreviewAssignments(previewStore),
        ),
        adminSlotBlocksProvider.overrideWith(
          (ref, day) =>
              previewStore.watch(() => previewStore.blocks[day] ?? {}),
        ),
        publicPassProvider.overrideWith(
          (ref, id) => PreviewBookings(previewStore).booking(id),
        ),
        khadimAccountsProvider.overrideWith(
          (ref) => previewStore.watch(() => previewStore.staff),
        ),
        staffSignInProvider.overrideWithValue((method, data) async {
          if (data['password'] != '123456') {
            throw StateError('Preview password is 123456.');
          }
          previewStore.auth.role(method == 'adminLogin' ? 'admin' : 'khadim');
        }),
        contactSenderProvider.overrideWithValue((message) async {
          previewStore.contacts.add(message);
          return true;
        }),
      ],
      child: const PreviewApp(),
    ),
  );
}

class PreviewApp extends ConsumerWidget {
  const PreviewApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => LanguageRoot(
    child: Builder(
      builder: (context) {
        final ml = AppLanguage.of(context) == 'ml';
        final theme = buildTheme();
        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: 'Keekkott · Local design review',
          locale: Locale(ml ? 'ml' : 'en'),
          supportedLocales: const [Locale('en'), Locale('ml')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ml
              ? theme.copyWith(
                  textTheme: theme.textTheme.apply(
                    fontFamily: 'Noto Sans Malayalam',
                  ),
                )
              : theme,
          routerConfig: ref.watch(routerProvider),
          builder: (context, child) => MediaQuery(
            data: mobileEnglishTypography(
              MediaQuery.of(context),
              ml ? 'ml' : 'en',
            ),
            child: FocusTraversalGroup(
              policy: WidgetOrderTraversalPolicy(),
              child: Column(
                children: [
                  Material(
                    color: AppColors.mintStrong,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'LOCAL PREVIEW · Test data only · Code/password: 123456',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                            Consumer(
                              builder: (context, ref, _) {
                                final user = ref
                                    .watch(authProvider)
                                    .asData
                                    ?.value;
                                final role = user == null
                                    ? 'guest'
                                    : user.admin
                                    ? 'admin'
                                    : user.khadim
                                    ? 'khadim'
                                    : 'visitor';
                                return DropdownButton<String>(
                                  value: role,
                                  underline: const SizedBox(),
                                  isDense: true,
                                  items: [
                                    for (final r in [
                                      'guest',
                                      'visitor',
                                      'admin',
                                      'khadim',
                                    ])
                                      DropdownMenuItem(
                                        value: r,
                                        child: Text(
                                          r,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                  ],
                                  onChanged: (r) {
                                    if (r == null) return;
                                    previewStore.auth.role(r);
                                    ref
                                        .read(routerProvider)
                                        .go(
                                          r == 'admin'
                                              ? '/admin'
                                              : r == 'khadim'
                                              ? '/khadim'
                                              : '/',
                                        );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: MediaQuery.sizeOf(context).width < 768
                        ? Theme(
                            data: mobileSanctuaryTheme(Theme.of(context)),
                            child: child!,
                          )
                        : child!,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
