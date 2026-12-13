import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../bootstrap/providers.dart';
import '../theme/app_theme.dart';

const visitorTabs = ['/', '/my-bookings', '/remembrance'];
const adminTabs = ['/admin', '/admin/bookings', '/admin/gate'];
const khadimTabs = ['/khadim', '/khadim/availability'];

bool isTab(Uri uri) =>
    !uri.hasQuery &&
    (visitorTabs.contains(uri.path) ||
        adminTabs.contains(uri.path) ||
        khadimTabs.contains(uri.path));

String mobilePageTitle(Uri uri) {
  final path = uri.path;
  if (path.startsWith('/book/success/')) return 'Booking confirmed';
  if (path.startsWith('/booking/') || path.startsWith('/pass/')) {
    return 'Visit pass';
  }
  if (path.startsWith('/khadim/visits/')) return 'Visit details';
  if (path.startsWith('/admin/nikah')) return 'Nikah administration';
  if (path.startsWith('/nikah')) return 'Nikah';
  return switch (path) {
    '/book' =>
      uri.queryParameters['view'] == 'calendar'
          ? 'Choose a day'
          : 'Book a visit',
    '/book/quick' => 'Choose your visit',
    '/book/confirmation' => 'Confirm your visit',
    '/privacy' => 'Privacy',
    '/faq' => 'FAQ',
    '/login' => 'Visitor login',
    '/admin/login' => 'Admin login',
    '/khadim/login' => 'Khadim login',
    '/admin/assignments' => 'Assignments',
    '/admin/availability' => 'Khadim availability',
    '/admin/khadims' => 'Khadim accounts',
    '/admin/slots' => 'Slots & closures',
    '/admin/settings' => 'Booking settings',
    '/admin/notices' => 'Visit notice',
    '/admin/visitor-history' => 'Visitor history',
    '/admin/bookings' => 'Export bookings',
    '/contact' => 'Contact us',
    '/information' => 'Visitor information',
    '/videos' => 'Videos',
    '/notifications' => 'Notifications',
    '/access-denied' => 'Account access',
    '/' => 'Visiting guidelines',
    _ => 'Page not found',
  };
}

// Direct links have no pushed page underneath them.
String mobileParent(Uri uri) {
  final path = uri.path;
  if (path == '/book/confirmation' || (path == '/book' && uri.hasQuery)) {
    return '/book';
  }
  if (path.startsWith('/book/success/') || path.startsWith('/booking/')) {
    return '/my-bookings';
  }
  if (path.endsWith('/login')) return '/';
  if (path.startsWith('/admin/nikah/')) return '/admin/nikah';
  if (path.startsWith('/nikah/') && path != '/nikah/coming-soon') {
    return '/nikah';
  }
  if (path.startsWith('/admin/')) return uri.hasQuery ? path : '/admin';
  if (path.startsWith('/khadim/')) return '/khadim';
  return '/';
}

void backFromMobilePage(BuildContext context, Uri uri) {
  if (MediaQuery.viewInsetsOf(context).bottom > 0) {
    FocusManager.instance.primaryFocus?.unfocus();
  } else if (context.canPop()) {
    context.pop();
  } else {
    context.go(mobileParent(uri));
  }
}

void openDestination(BuildContext context, String destination) {
  if (SanctuaryLayout.mobile(context) && !isTab(Uri.parse(destination))) {
    if (GoRouter.of(context).state.uri.toString() == destination) return;
    context.push<void>(destination);
  } else {
    context.go(destination);
  }
}

final tabScrollProvider = Provider.autoDispose.family<ScrollController, String>(
  (ref, path) {
    final controller = ScrollController();
    ref.onDispose(controller.dispose);
    return controller;
  },
);

/// Keep protected tab contents scoped to the current signed-in account.
class TabContent extends ConsumerWidget {
  const TabContent({super.key, required this.path, required this.child});
  final String path;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    final allowed = switch (path) {
      '/my-bookings' => user != null,
      '/admin' || '/admin/bookings' => user?.admin == true,
      '/admin/gate' => user?.can('gate') == true,
      '/khadim' || '/khadim/availability' => user?.khadim == true,
      _ => true,
    };
    if (!allowed) return const SizedBox.shrink();
    return PrimaryScrollController(
      key: ValueKey(user?.id),
      controller: ref.watch(tabScrollProvider(path)),
      child: child,
    );
  }
}

class MobileDetailPage extends StatelessWidget {
  const MobileDetailPage({super.key, required this.uri, required this.child});
  final Uri uri;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (!SanctuaryLayout.mobile(context) || isTab(uri)) return child;
    return PopScope<Object?>(
      canPop: GoRouter.of(context).canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && context.mounted) backFromMobilePage(context, uri);
      },
      child: child,
    );
  }
}
