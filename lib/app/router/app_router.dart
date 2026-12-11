import '../../features/booking/presentation/booking_passcode_gate.dart';
import '../../features/nikah/application/nikah_launch.dart';
import '../../features/nikah/presentation/nikah_coming_soon.dart';
import '../../features/nikah/presentation/nikah_pages.dart' deferred as nikah;
import '../../features/nikah/presentation/nikah_editor_page.dart'
    deferred as nikah_editor;
import '../../features/nikah/presentation/nikah_admin_page.dart'
    deferred as nikah_admin;
import '../../core/localization/app_language.dart';
import '../../features/assignments/assignment_pages.dart'
    deferred as assignments;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../bootstrap/providers.dart';
import '../theme/app_theme.dart';
import 'deferred_page.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/components.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/home/presentation/media/video_gallery.dart';
import '../../features/contact/presentation/contact_page.dart'
    deferred as contact;
import '../../features/authentication/presentation/auth_page.dart'
    deferred as auth;
import '../../features/booking/presentation/booking_page.dart'
    deferred as booking;
import '../../features/booking/presentation/confirmation_page.dart'
    deferred as confirmation;
import '../../features/my_bookings/presentation/my_bookings_page.dart'
    deferred as bookings;
import '../../features/notifications/presentation/notifications_page.dart'
    deferred as notifications;
import '../../features/visitor_information/presentation/faq_page.dart'
    deferred as faq;
import '../../features/visitor_information/presentation/information_page.dart';
import '../../features/admin/presentation/admin_page.dart' deferred as admin;
import '../../features/admin/presentation/visitor_history_page.dart'
    deferred as history;
import '../../features/admin/presentation/khadim_page.dart' deferred as khadim;

/// Widget tests run library I/O before entering their simulated frame clocks.
@visibleForTesting
Future<void> loadDeferredRouteLibraries() => Future.wait([
  contact.loadLibrary(),
  faq.loadLibrary(),
  notifications.loadLibrary(),
  auth.loadLibrary(),
  booking.loadLibrary(),
  confirmation.loadLibrary(),
  bookings.loadLibrary(),
  admin.loadLibrary(),
  history.loadLibrary(),
  khadim.loadLibrary(),
  assignments.loadLibrary(),
  nikah_admin.loadLibrary(),
  nikah_editor.loadLibrary(),
  nikah.loadLibrary(),
]);

class _AuthRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

String safeNext(String? next) {
  if (next == null ||
      !next.startsWith('/') ||
      next.startsWith('//') ||
      next.contains('://') ||
      next.startsWith('/auth') ||
      next.split('?').first.endsWith('/login') ||
      next.startsWith('/khadim-login')) {
    return '/my-bookings';
  }
  return next;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref.listen(authProvider, (_, _) => refresh.refresh());
  ref.listen(nikahLaunchedProvider, (_, _) => refresh.refresh());
  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      final user = ref.read(authProvider).asData?.value, path = state.uri.path;
      const offlinePreview = bool.fromEnvironment('KEEKKOTT_OFFLINE_PREVIEW');
      if (offlinePreview &&
          (path.startsWith('/admin') || path.startsWith('/khadim') ||
              (path == '/contact' && state.uri.queryParameters['view'] == 'enquiry'))) {
        return '/preview-unavailable';
      }
      final nikahLaunched = ref.read(nikahLaunchedProvider);
      if (path == '/nikah/coming-soon') return nikahLaunched ? '/nikah' : null;
      if (!nikahLaunched && (path == '/nikah' || path.startsWith('/nikah/'))) {
        return '/nikah/coming-soon';
      }
      final login = ['/login', '/admin/login', '/khadim/login'].contains(path);
      if (path == '/auth') {
        return '/login${state.uri.hasQuery ? '?${state.uri.query}' : ''}';
      }
      if (path == '/khadim-login') {
        return '/khadim/login${state.uri.hasQuery ? '?${state.uri.query}' : ''}';
      }
      if (login) {
        if (user == null) return null;
        if (path == '/admin/login' && !user.admin) return '/access-denied';
        if (path == '/khadim/login' && !user.khadim) return '/access-denied';
        final next = state.uri.queryParameters['next'];
        return next == null
            ? (user.admin
                  ? '/admin'
                  : user.khadim
                  ? '/khadim'
                  : '/my-bookings')
            : safeNext(next);
      }
      final protected =
          path.startsWith('/admin') ||
          path.startsWith('/khadim') ||
          path == '/book/confirmation' ||
          path.startsWith('/book/success/') ||
          path == '/my-bookings' ||
          path.startsWith('/booking/') ||
          path == '/notifications' ||
          path == '/nikah' ||
          path.startsWith('/nikah/');
      if (protected && user == null) {
        final entry = path.startsWith('/admin')
            ? '/admin/login'
            : path.startsWith('/khadim')
            ? '/khadim/login'
            : '/login';
        return '$entry?next=${Uri.encodeComponent(state.uri.toString())}';
      }
      if (path.startsWith('/khadim') && user?.khadim != true) {
        return '/access-denied';
      }
      if (path == '/book/confirmation' &&
          user != null &&
          user.khadim &&
          !user.canBookForVisitor) {
        return '/access-denied';
      }
      if (path.startsWith('/admin/nikah')) {
        return user?.admin == true ? null : '/access-denied';
      }
      if (path.startsWith('/admin') && user != null) {
        final section = path == '/admin' ? 'dashboard' : path.split('/').last;
        if ([
              'khadims',
              'assignments',
              'availability',
              'bookings',
              'dashboard',
              'visitor-history',
              'notices',
            ].contains(section) &&
            !user.admin) {
          return '/access-denied';
        }
        if (!['khadims', 'assignments', 'availability'].contains(section) &&
            !user.can(section)) {
          return '/access-denied';
        }
      }
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(uri: state.uri, child: child),
        routes: [
          if (const bool.fromEnvironment('KEEKKOTT_OFFLINE_PREVIEW'))
            GoRoute(
              path: '/preview-unavailable',
              builder: (context, _) => PageContainer(
                width: 500,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PageHeading('Offline design preview'),
                    const EmptyState(
                      title: 'Connected service unavailable',
                      detail: 'This APK uses sample visitor data only. Staff login and sending enquiries require an Android-enabled Firebase staging project.',
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go('/'),
                      child: const AppText('Home'),
                    ),
                  ],
                ),
              ),
            ),
          GoRoute(
            path: '/',
            redirect: (_, state) =>
                state.uri.queryParameters['section'] == 'questions'
                ? '/faq'
                : null,
            builder: (_, state) =>
                HomePage(section: state.uri.queryParameters['section']),
          ),
          GoRoute(path: '/videos', builder: (_, _) => const VideoGalleryPage()),
          GoRoute(
            path: '/faq',
            builder: (_, _) =>
                DeferredPage(faq.loadLibrary, () => faq.FaqPage()),
          ),
          GoRoute(
            path: '/khadim/login',
            builder: (_, _) => DeferredPage(
              khadim.loadLibrary,
              () => khadim.KhadimLoginPage(),
            ),
          ),
          GoRoute(
            path: '/admin/khadims',
            builder: (_, _) => DeferredPage(
              khadim.loadLibrary,
              () => khadim.KhadimManagementPage(),
            ),
          ),
          GoRoute(
            path: '/auth',
            redirect: (_, s) =>
                '/login${s.uri.hasQuery ? '?${s.uri.query}' : ''}',
          ),
          GoRoute(path: '/khadim-login', redirect: (_, _) => '/khadim/login'),
          GoRoute(
            path: '/admin/login',
            builder: (_, s) => DeferredPage(
              auth.loadLibrary,
              () => auth.AuthPage(
                admin: true,
                next: safeNext(s.uri.queryParameters['next'] ?? '/admin'),
              ),
            ),
          ),
          GoRoute(
            path: '/admin/assignments',
            builder: (_, _) => DeferredPage(
              assignments.loadLibrary,
              () => assignments.AssignmentPage(),
            ),
          ),
          GoRoute(
            path: '/admin/availability',
            builder: (_, _) => DeferredPage(
              assignments.loadLibrary,
              () => assignments.AvailabilityPage(),
            ),
          ),
          GoRoute(
            path: '/khadim',
            builder: (_, _) => DeferredPage(
              assignments.loadLibrary,
              () => assignments.AssignmentPage(staff: true),
            ),
          ),
          GoRoute(
            path: '/khadim/visits/:id',
            builder: (_, state) => DeferredPage(
              assignments.loadLibrary,
              () => assignments.AssignmentPage(
                staff: true,
                bookingId: state.pathParameters['id'],
              ),
            ),
          ),
          GoRoute(
            path: '/khadim/availability',
            builder: (_, _) => DeferredPage(
              assignments.loadLibrary,
              () => assignments.AvailabilityPage(staff: true),
            ),
          ),
          GoRoute(
            path: '/contact',
            builder: (_, state) => DeferredPage(
              contact.loadLibrary,
              () => contact.ContactPage(
                enquiry: state.uri.queryParameters['view'] == 'enquiry',
              ),
            ),
          ),
          GoRoute(
            path: '/login',
            builder: (_, s) => DeferredPage(
              auth.loadLibrary,
              () =>
                  auth.AuthPage(next: safeNext(s.uri.queryParameters['next'])),
            ),
          ),
          GoRoute(
            path: '/book',
            builder: (_, state) => BookingPasscodeGate(
              child: DeferredPage(
                booking.loadLibrary,
                () => booking.BookingPage(
                  calendar: state.uri.queryParameters['view'] == 'calendar',
                ),
              ),
            ),
          ),
          GoRoute(path: '/book/select-slot', redirect: (_, _) => '/book'),
          GoRoute(
            path: '/book/confirmation',
            builder: (_, _) => BookingPasscodeGate(
              child: DeferredPage(
                confirmation.loadLibrary,
                () => confirmation.ConfirmationPage(),
              ),
            ),
          ),
          GoRoute(
            path: '/book/success/:id',
            builder: (_, s) => DeferredPage(
              bookings.loadLibrary,
              () =>
                  bookings.PassPage(id: s.pathParameters['id']!, success: true),
            ),
          ),
          GoRoute(
            path: '/my-bookings',
            builder: (_, _) => DeferredPage(
              bookings.loadLibrary,
              () => bookings.MyBookingsPage(),
            ),
          ),
          GoRoute(
            path: '/booking/:id',
            builder: (_, s) => DeferredPage(
              bookings.loadLibrary,
              () => bookings.PassPage(id: s.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: '/pass/:id',
            builder: (_, s) => DeferredPage(
              bookings.loadLibrary,
              () => bookings.PassPage(id: s.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: '/information',
            builder: (_, _) => const InformationPage(),
          ),
          GoRoute(
            path: '/notifications',
            builder: (_, _) => DeferredPage(
              notifications.loadLibrary,
              () => notifications.NotificationsPage(),
            ),
          ),
          GoRoute(
            path: '/nikah/coming-soon',
            builder: (_, _) => const NikahComingSoonPage(),
          ),
          GoRoute(
            path: '/nikah',
            builder: (_, state) => DeferredPage(
              nikah.loadLibrary,
              () => nikah.NikahBrowsePage(
                filters: state.uri.queryParameters['view'] == 'filters',
              ),
            ),
          ),
          GoRoute(
            path: '/nikah/register',
            builder: (_, _) => DeferredPage(
              nikah_editor.loadLibrary,
              () => nikah_editor.NikahEditorPage(),
            ),
          ),
          GoRoute(
            path: '/nikah/my-profile',
            builder: (_, _) => DeferredPage(
              nikah.loadLibrary,
              () => nikah.NikahMyProfilePage(),
            ),
          ),
          GoRoute(
            path: '/nikah/matches',
            builder: (_, _) => DeferredPage(
              nikah.loadLibrary,
              () => nikah.NikahBrowsePage(matches: true),
            ),
          ),
          GoRoute(
            path: '/nikah/contacts',
            builder: (_, _) => DeferredPage(
              nikah.loadLibrary,
              () => nikah.NikahContactsPage(),
            ),
          ),
          GoRoute(
            path: '/nikah/profiles/:profileId',
            builder: (_, s) => DeferredPage(
              nikah.loadLibrary,
              () => nikah.NikahDetailPage(
                profileId: s.pathParameters['profileId']!,
              ),
            ),
          ),
          GoRoute(
            path: '/admin/nikah',
            builder: (_, _) => DeferredPage(
              nikah_admin.loadLibrary,
              () => nikah_admin.NikahAdminPage(),
            ),
          ),
          GoRoute(
            path: '/admin/nikah/new',
            builder: (_, _) => DeferredPage(
              nikah_editor.loadLibrary,
              () => nikah_editor.NikahEditorPage(adminCreate: true),
            ),
          ),
          GoRoute(
            path: '/admin/nikah/review/:profileId',
            builder: (_, s) => DeferredPage(
              nikah_admin.loadLibrary,
              () => nikah_admin.NikahReviewPage(
                profileId: s.pathParameters['profileId']!,
              ),
            ),
          ),
          GoRoute(
            path: '/admin/nikah/edit/:profileId',
            builder: (_, s) => DeferredPage(
              nikah_editor.loadLibrary,
              () => nikah_editor.NikahEditorPage(
                profileId: s.pathParameters['profileId']!,
              ),
            ),
          ),
          GoRoute(
            path: '/admin/visitor-history',
            builder: (_, state) => DeferredPage(
              history.loadLibrary,
              () => history.VisitorHistoryPage(
                reportPhone:
                    state.uri.queryParameters['view'] == 'report' &&
                        state.extra is String
                    ? state.extra as String
                    : null,
              ),
            ),
          ),
          GoRoute(
            path: '/admin',
            builder: (_, _) =>
                DeferredPage(admin.loadLibrary, () => admin.AdminPage()),
          ),
          for (final section in [
            'bookings',
            'slots',
            'notices',
            'settings',
            'gate',
          ])
            GoRoute(
              path: '/admin/$section',
              builder: (_, state) => DeferredPage(
                admin.loadLibrary,
                () => admin.AdminPage(
                  section: section,
                  dateHours: state.uri.queryParameters['view'] == 'hours',
                  export: state.uri.queryParameters['view'] == 'export',
                ),
              ),
            ),
          GoRoute(
            path: '/access-denied',
            builder: (context, _) => SanctuaryLayout.mobile(context)
                ? const _MobileRouteError(staff: true)
                : PageContainer(
                    child: EmptyState(
                      icon: Icons.shield_outlined,
                      action: FilledButton(
                        onPressed: () => context.go('/'),
                        child: const AppText('Return home'),
                      ),
                      title: 'Staff access is required',
                      detail: 'Use an authorized staff account to continue.',
                    ),
                  ),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => AppShell(
      missingPage: true,
      uri: state.uri,
      child: SanctuaryLayout.mobile(context)
          ? const _MobileRouteError(staff: false)
          : PageContainer(
              child: EmptyState(
                icon: Icons.wrong_location_outlined,
                title: 'Page not found',
                detail: 'This page could not be found',
                action: FilledButton(
                  onPressed: () => context.go('/'),
                  child: const AppText('Return home'),
                ),
              ),
            ),
    ),
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _MobileRouteError extends StatelessWidget {
  const _MobileRouteError({required this.staff});
  final bool staff;
  @override
  Widget build(BuildContext context) => PageContainer(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          staff ? 'Staff access required' : 'Page not found',
          eyebrow: staff ? 'Account access' : 'Navigation',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: const Color(0xffe6eee6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              staff ? Icons.shield_outlined : Icons.wrong_location_outlined,
              size: 38,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 14),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                staff
                    ? 'Use an authorised staff account'
                    : 'This link could not be found',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              AppText(
                staff
                    ? 'Your current account cannot open this staff workspace.'
                    : 'Return to the Maqam home screen to find visits, bookings or help.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.home_outlined),
          label: const AppText('Return home'),
        ),
      ],
    ),
  );
}
