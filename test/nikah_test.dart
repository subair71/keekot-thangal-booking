import 'package:keekot_thangal/features/nikah/application/nikah_launch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/app/app.dart';
import 'package:keekot_thangal/app/bootstrap/providers.dart';
import 'package:keekot_thangal/app/router/app_router.dart';
import 'package:keekot_thangal/app/theme/app_theme.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:keekot_thangal/features/authentication/domain/auth_repository.dart';
import 'package:keekot_thangal/features/nikah/application/nikah_providers.dart';
import 'package:keekot_thangal/features/nikah/data/nikah_repository.dart';
import 'package:keekot_thangal/features/nikah/domain/nikah_models.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_admin_page.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_dashboard.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_editor_page.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_pages.dart';
import 'package:keekot_thangal/features/nikah/presentation/nikah_widgets.dart';

import 'fixtures.dart';
import 'widget_test.dart' show captureKey, capturePage;

final sampleNikah = <String, dynamic>{
  'profileId': 'NK-DEMO01',
  'revision': 1,
  'ownerId': 'visitor',
  'creatorId': 'visitor',
  'status': 'pending',
  'active': true,
  'publicData': {
    'displayName': 'Demo profile',
    'gender': 'Man',
    'partnerType': 'Woman',
    'country': 'India',
    'state': 'Kerala',
    'district': 'Thrissur',
    'town': 'Chavakkad',
    'maritalStatus': 'Never married',
    'education': 'Graduate',
    'occupation': 'Designer',
    'introduction': 'Fictional profile for interface testing.',
  },
  'privateData': {
    'fullName': 'Fictional name',
    'dob': '1995-01-01',
    'phone': '+919999900001',
    'consent': true,
  },
  'preferences': {},
};

class FakeNikah implements NikahRepository {
  final calls = <String>[];
  final browseRequests = <NikahMap>[];
  NikahMap? profile = sampleNikah;
  bool failSave = false, revoked = false, failCounts = false;
  bool failLoad = false;
  int pending = 3;
  @override
  Future<NikahMap> call(String operation, [NikahMap values = const {}]) async {
    calls.add(operation);
    if (operation == 'dashboard') {
      if (failCounts) throw Exception('offline');
      return {
        'counts': {
          'pending': pending,
          'approved': 24,
          'draft': 5,
          'rejected': 2,
          'suspended': 1,
        },
      };
    }
    if (operation == 'queue') {
      return {
        'items': [
          {'profileId': 'NK-DEMO01', 'displayName': values['status']},
        ],
        'nextCursor': values['cursor'] == null ? 'NK-DEMO01' : null,
      };
    }
    if (operation == 'mine' || operation == 'review') {
      if (failLoad) throw Exception('offline');
      return {'profile': profile};
    }
    if (operation == 'moderate' && values['action'] == 'approve') {
      if (values['expectedRevision'] != profile?['revision']) {
        throw StateError('Unexpected review revision');
      }
      profile = {...profile!, 'status': 'approved'};
      return {'status': 'approved'};
    }
    if (operation == 'save') {
      if (failSave) throw Exception('offline');
      final status = profile?['status'] == 'suspended'
          ? 'suspended'
          : values['submit'] == true
          ? 'pending'
          : 'draft';
      profile = {
        ...values,
        'profileId': 'NK-DEMO01',
        'revision': 2,
        'status': status,
      };
      return {'profileId': 'NK-DEMO01', 'revision': 2, 'status': status};
    }
    if (operation == 'browse') {
      browseRequests.add(values);
      return {
        'items': [
          for (final item in [
            ('NK-DEMO11', 'Amina', 'Kozhikode', 'Architect'),
            ('NK-DEMO12', 'Fathima', 'Thrissur', 'Teacher'),
            ('NK-DEMO13', 'Mariam', 'Malappuram', 'Designer'),
          ])
            {
              'profileId': item.$1,
              'displayName': item.$2,
              'age': 27,
              'district': item.$3,
              'education': 'Graduate',
              'occupation': item.$4,
              'hasPhoto': false,
              'reasons': [
                'Within your preferred age range',
                'Preferred district',
              ],
            },
        ],
        'nextCursor': null,
      };
    }
    if (operation == 'detail') {
      if (revoked) throw Exception('Profile unavailable');
      return {
        'profile': {
          ...nikahMap(sampleNikah['publicData']),
          'profileId': 'NK-DEMO11',
          'age': 27,
        },
      };
    }
    if (operation == 'contactRead') {
      return {
        'details': {'phone': '+919999900001'},
      };
    }
    return {'items': [], 'nextCursor': null};
  }
}

/// Numbers as a Wasm web build receives them, decoded by the repository.
class WasmNikah extends FakeNikah {
  @override
  Future<NikahMap> call(String operation, [NikahMap values = const {}]) async =>
      nikahMap(
        nikahWholeNumbers({
          'counts': {
            'pending': 3.0,
            'approved': 24.0,
            'draft': 5.0,
            'rejected': 2.0,
            'suspended': 1.0,
          },
        }),
      );
}

void main() {
  setUpAll(() async {
    for (final font in {
      'Plus Jakarta Sans': 'PlusJakartaSans.ttf',
      'Noto Sans Malayalam': 'NotoSansMalayalam.ttf',
    }.entries) {
      await (FontLoader(
        font.key,
      )..addFont(rootBundle.load('assets/fonts/${font.value}'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  Future<ProviderContainer> mount(
    WidgetTester tester,
    Widget page,
    FakeNikah repo, {
    Size size = const Size(390, 1000),
    String language = 'en',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuth()),
            nikahRepositoryProvider.overrideWithValue(repo),
          ],
          child: LanguageRoot(
            child: Builder(
              builder: (context) => MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppLanguage.of(context) == 'ml'
                    ? buildTheme().copyWith(
                        textTheme: buildTheme().textTheme.apply(
                          fontFamily: 'Noto Sans Malayalam',
                        ),
                      )
                    : buildTheme(),
                home: Scaffold(body: page),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    AppLanguage.select(tester.element(find.byType(Scaffold)), language);
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
  }

  test('whole numbers from Wasm responses become int at any depth', () {
    final data = nikahWholeNumbers({
      'revision': 2.0,
      'score': 0.5,
      'items': [
        {'age': 27.0, 'displayName': 'Amina', 'photo': null},
      ],
    });
    expect(data['revision'], isA<int>());
    expect(data['score'], 0.5);
    expect('${data['items'][0]['age']}', '27');
    expect(data['items'][0]['displayName'], 'Amina');
  });

  testWidgets('mobile dashboard renders counts from a Wasm web build', (
    tester,
  ) async {
    await mount(
      tester,
      const SingleChildScrollView(child: NikahDashboard()),
      WasmNikah(),
      size: const Size(393, 852),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('3 pending reviews'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
  });

  testWidgets('dashboard counts, queues, pagination and review return path', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeNikah();
    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: ProviderScope(
          overrides: [
            nikahLaunchedProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(
              FakeAuth(user: const AppUser('admin', '', admin: true)),
            ),
            bookingRepositoryProvider.overrideWithValue(FakeBookings()),
            nikahRepositoryProvider.overrideWithValue(repo),
          ],
          child: const KeekotApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(KeekotApp)),
    );
    final router = container.read(routerProvider);
    Future<void> openDashboard() async {
      router.go('/admin/nikah');
      await tester.pumpAndSettle();
    }

    Future<void> tap(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await openDashboard();
    expect(find.text('24'), findsOneWidget);
    expect(repo.calls, isNot(contains('queue')));
    await capturePage(tester, 'nikah_dashboard_393');
    for (final (label, queue) in [
      (
        SanctuaryLayout.mobile(tester.element(find.byType(NikahDashboard)))
            ? 'Open pending reviews'
            : 'Review',
        'pending',
      ),
      ('Draft', 'draft'),
      ('Approved', 'approved'),
      ('Rejected', 'rejected'),
      ('Suspended', 'suspended'),
      ('Reports', 'reports'),
    ]) {
      await tap(label);
      expect(router.routeInformationProvider.value.uri.queryParameters, {
        'queue': queue,
      });
      if (queue == 'approved') {
        await tap('Next page');
        await tap('Review profile');
        await tap('Back to queue');
        expect(router.routeInformationProvider.value.uri.queryParameters, {
          'queue': 'approved',
          'cursor': 'NK-DEMO01',
        });
        await tap('First page');
        expect(router.routeInformationProvider.value.uri.queryParameters, {
          'queue': 'approved',
        });
      }
      await openDashboard();
    }
    await tap(
      SanctuaryLayout.mobile(tester.element(find.byType(NikahDashboard)))
          ? 'Open pending reviews'
          : 'Review',
    );
    await tap('Review profile');
    await tap('Approve');
    await tap('Confirm');
    expect(repo.profile?['status'], 'approved');
    expect(find.text('Approve'), findsNothing);
    await openDashboard();
    for (final (label, path) in [
      ('Create a profile for a visitor', '/admin/nikah/new'),
      if (!SanctuaryLayout.mobile(tester.element(find.byType(NikahDashboard))))
        for (final shortcut in nikahProfileShortcuts)
          (shortcut.$1, shortcut.$2),
    ]) {
      await tap(label);
      expect(router.routeInformationProvider.value.uri.path, path);
      await openDashboard();
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
    'mobile admin can read and select values in each review section',
    (tester) async {
      await mount(
        tester,
        const NikahReviewPage(profileId: 'NK-DEMO01'),
        FakeNikah(),
        size: const Size(393, 852),
      );
      for (final (section, expected) in [
        ('Discovery information', 'Demo profile'),
        ('Private information', 'Fictional name'),
        ('Consent', 'true'),
      ]) {
        final tile = find.byKey(PageStorageKey('NK-DEMO01_$section'));
        final header = find
            .descendant(of: tile, matching: find.text(section))
            .first;
        await tester.ensureVisible(header);
        await tester.tap(header);
        await tester.pumpAndSettle();
        final value = find.descendant(of: tile, matching: find.text(expected));
        expect(value, findsOneWidget);
        await tester.ensureVisible(value);
        expect(value.hitTestable(), findsOneWidget);
        expect(
          find.ancestor(of: value, matching: find.byType(SelectionArea)),
          findsOneWidget,
        );
        expect(tester.getSize(value).height, lessThan(80));
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(header);
        await tester.tap(header);
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'zero and unavailable dashboard counts stay distinct in Malayalam',
    (tester) async {
      final repo = FakeNikah()..pending = 0;
      final container = await mount(
        tester,
        const NikahDashboard(),
        repo,
        size: const Size(320, 700),
        language: 'ml',
      );
      expect(
        find.text(translateMalayalam('No profiles awaiting review')),
        findsOneWidget,
      );
      expect(find.text(translateMalayalam('Review')), findsNothing);
      repo.failCounts = true;
      container.invalidate(nikahQueryProvider(nikahQuery('dashboard')));
      await tester.pumpAndSettle();
      expect(
        find.text(translateMalayalam('Profile counts unavailable')),
        findsOneWidget,
      );
      expect(
        find.text(translateMalayalam('No profiles awaiting review')),
        findsNothing,
      );
      repo.failCounts = false;
      await tester.tap(find.text(translateMalayalam('Retry')));
      await tester.pumpAndSettle();
      expect(
        find.text(translateMalayalam('No profiles awaiting review')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  test('adult and field validation rejects invalid birthdays and contacts', () {
    expect(nikahAge('2008-11-16', DateTime.utc(2026, 11, 16)), 18);
    expect(nikahAge('2008-11-17', DateTime.utc(2026, 11, 16)), 17);
    expect(nikahAge('2000-02-30'), -1);
    expect(validateNikahField('phone', '999'), isNotNull);
    expect(validateNikahField('guardianName', ''), isNull);
    expect(translateMalayalam('Register Profile'), 'പ്രൊഫൈൽ രജിസ്റ്റർ ചെയ്യുക');
  });
  for (final size in [const Size(390, 1000), const Size(1440, 1000)]) {
    testWidgets('Nikah matching layout ${size.width}', (tester) async {
      await mount(
        tester,
        const NikahBrowsePage(matches: true),
        FakeNikah(),
        size: size,
      );
      expect(find.text('Amina'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capturePage(tester, 'nikah_matches_${size.width.toInt()}');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
  testWidgets(
    'Malayalam registration fits narrow screens and keeps form data on failure',
    (tester) async {
      final repo = FakeNikah()..failSave = true;
      final container = await mount(
        tester,
        const NikahEditorPage(),
        repo,
        language: 'ml',
      );
      expect(find.text('നിങ്ങളെക്കുറിച്ച്'), findsOneWidget);
      final editor = container.read(nikahEditorProvider.notifier);
      editor.field('displayName', 'Retained draft');
      expect(await editor.save(), false);
      expect(
        container.read(nikahEditorProvider).field('displayName'),
        'Retained draft',
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capturePage(tester, 'nikah_registration_ml_390');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
  testWidgets(
    'failed initial read blocks writes until retry restores the profile',
    (tester) async {
      final repo = FakeNikah()..failLoad = true;
      final container = await mount(tester, const NikahEditorPage(), repo);
      expect(find.text('Save Draft'), findsNothing);
      expect(await container.read(nikahEditorProvider.notifier).save(), false);
      expect(repo.calls, isNot(contains('save')));
      repo.failLoad = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(container.read(nikahEditorProvider).profile['revision'], 1);
      expect(find.text('Save Draft'), findsOneWidget);
    },
  );
  for (final profile in [
    null,
    {...sampleNikah, 'status': 'draft'},
  ]) {
    testWidgets(
      'matches guide a visitor with ${profile?['status'] ?? 'no profile'} to registration',
      (tester) async {
        final repo = FakeNikah()..profile = profile;
        await mount(tester, const NikahBrowsePage(matches: true), repo);
        expect(
          find.text('Submit your profile and preferences to see matches.'),
          findsOneWidget,
        );
        expect(repo.calls, isNot(contains('browse')));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  }
  testWidgets('browse filters and pagination do not narrow matching results', (
    tester,
  ) async {
    final repo = FakeNikah();
    final container = await mount(
      tester,
      const NikahBrowsePage(matches: true),
      repo,
    );
    final browse = container.listen(nikahFiltersProvider('browse'), (_, _) {});
    addTearDown(browse.close);
    final filters = container.read(nikahFiltersProvider('browse').notifier);
    filters.set('district', 'Thrissur');
    filters.cursor('NK-DEMO11');
    container.invalidate(nikahQueryProvider);
    await tester.pumpAndSettle();
    final request = repo.browseRequests.last;
    expect(request['matches'], true);
    expect(request['filters'], isEmpty);
    expect(request['cursor'], isNull);
  });

  for (final status in ['draft', 'suspended']) {
    testWidgets('registration shows the saved outcome for a $status profile', (
      tester,
    ) async {
      final repo = FakeNikah()..profile = {...sampleNikah, 'status': status};
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuth()),
            bookingRepositoryProvider.overrideWithValue(FakeBookings()),
            nikahRepositoryProvider.overrideWithValue(repo),
          ],
          child: const KeekotApp(),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(KeekotApp)),
      );
      final router = container.read(routerProvider);
      router.go('/nikah/register');
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      for (var step = 0; step < 4; step++) {
        await tap('Continue');
      }
      await tap(status == 'suspended' ? 'Save changes' : 'Submit for approval');
      expect(
        repo.calls.where((operation) => operation == 'save'),
        hasLength(1),
      );
      expect(
        router.routeInformationProvider.value.uri.path,
        status == 'suspended' ? '/nikah/my-profile' : '/nikah/matches',
      );
      expect(
        repo.profile?['status'],
        status == 'suspended' ? 'suspended' : 'pending',
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets('required fields and consent prevent incomplete submission', (
    tester,
  ) async {
    final repo = FakeNikah()..profile = null;
    final container = await mount(tester, const NikahEditorPage(), repo);
    expect(
      await container.read(nikahEditorProvider.notifier).save(submit: true),
      false,
    );
    expect(repo.calls.where((c) => c == 'save'), isEmpty);
    expect(
      container.read(nikahEditorProvider).errors.containsKey('consent'),
      true,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
  testWidgets('revoked profiles replace loaded content with an error', (
    tester,
  ) async {
    final repo = FakeNikah();
    final container = await mount(
      tester,
      const NikahDetailPage(profileId: 'NK-DEMO11'),
      repo,
    );
    expect(find.text('Demo profile'), findsOneWidget);
    repo.revoked = true;
    container.invalidate(nikahQueryProvider);
    await tester.pumpAndSettle();
    expect(find.text('Demo profile'), findsNothing);
    expect(find.text('Unable to load this information'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
  testWidgets(
    'contact consent starts unchecked and cancel does not perform an action',
    (tester) async {
      final repo = FakeNikah();
      await mount(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => nikahDecision(
              context,
              title: 'Share selected contact details?',
              share: true,
            ),
            child: const Text('Open'),
          ),
        ),
        repo,
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repo.calls, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
  testWidgets(
    'protected Nikah deep links use visitor login and admin routes reject visitors',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nikahLaunchedProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(FakeAuth(user: null)),
            bookingRepositoryProvider.overrideWithValue(FakeBookings()),
            nikahRepositoryProvider.overrideWithValue(FakeNikah()),
          ],
          child: const KeekotApp(),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
            tester.element(find.byType(KeekotApp)),
          ),
          router = container.read(routerProvider);
      router.go('/nikah/profiles/NK-DEMO11');
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/login');
      expect(
        router.routeInformationProvider.value.uri.queryParameters['next'],
        '/nikah/profiles/NK-DEMO11',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              FakeAuth(user: const AppUser('visitor', '+919999900001')),
            ),
            bookingRepositoryProvider.overrideWithValue(FakeBookings()),
            nikahRepositoryProvider.overrideWithValue(FakeNikah()),
          ],
          child: const KeekotApp(),
        ),
      );
      await tester.pumpAndSettle();
      final next = ProviderScope.containerOf(
        tester.element(find.byType(KeekotApp)),
      ).read(routerProvider);
      next.go('/admin/nikah/review/NK-DEMO11');
      await tester.pumpAndSettle();
      expect(next.routeInformationProvider.value.uri.path, '/access-denied');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
