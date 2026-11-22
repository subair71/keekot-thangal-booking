import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/bootstrap/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../../features/booking/presentation/visit_notice_dialog.dart';
import '../localization/app_language.dart';
import 'components.dart';
import 'visitor_design.dart';

class SanctuaryMobileHeader extends StatelessWidget {
  const SanctuaryMobileHeader({super.key, this.keyboardOpen = false});
  final bool keyboardOpen;
  @override
  Widget build(BuildContext context) {
    final language = AppLanguage.of(context);
    Widget control(
      IconData icon,
      String label,
      VoidCallback onTap, {
      Key? key,
    }) => IconButton(
      key: key,
      tooltip: tr(context, label),
      onPressed: onTap,
      style: IconButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
      ),
      icon: DecoratedBox(
        decoration: VisitorInk.panel(radius: 24),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icon, size: 16, color: VisitorInk.green),
        ),
      ),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: VisitorInk.canvas,
        border: Border(bottom: BorderSide(color: VisitorInk.line)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          child: Row(
            children: [
              control(
                Icons.menu_rounded,
                'Menu',
                () => Scaffold.of(context).openDrawer(),
                key: const ValueKey('header-menu'),
              ),
              const Emblem(size: 36),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppText(
                      'MAQAM · CHAVAKKAD',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VisitorInk.eyebrow,
                    ),
                    AppText(
                      AppBrand.name,
                      maxLines: MediaQuery.textScalerOf(context).scale(14) > 20
                          ? 2
                          : 1,
                      overflow: TextOverflow.ellipsis,
                      style: VisitorInk.title(14),
                    ),
                  ],
                ),
              ),
              if (!keyboardOpen)
                control(
                  Icons.notifications_none_rounded,
                  'Notifications',
                  () => context.go('/notifications'),
                ),
              DecoratedBox(
                decoration: VisitorInk.panel(radius: 24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final entry in const [
                      ('en', 'EN', 'English'),
                      ('ml', 'MA', 'മലയാളം'),
                    ])
                      Semantics(
                        button: true,
                        selected: language == entry.$1,
                        label: entry.$3,
                        child: InkWell(
                          key: ValueKey('header-language-${entry.$1}'),
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => AppLanguage.select(context, entry.$1),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: AnimatedContainer(
                              duration: VisitorInk.motion(context, 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: language == entry.$1
                                    ? VisitorInk.green
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                entry.$2,
                                style: VisitorInk.body(
                                  10,
                                  language == entry.$1
                                      ? VisitorInk.lightGold
                                      : VisitorInk.muted,
                                  FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SanctuaryMobileNavigation extends ConsumerWidget {
  const SanctuaryMobileNavigation({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    final scanner =
        user != null && (user.admin || (user.khadim && user.can('gate')));
    final destinations = [
      ('/', 'Home', Icons.home_outlined),
      ('/book', 'Book Visit', Icons.event_available_outlined),
      if (scanner)
        ('/admin/gate', 'Scan visitor pass', Icons.qr_code_scanner)
      else
        ('/nikah', 'Nikah', Icons.favorite_outline),
      ('/?section=videos', 'Videos', Icons.play_circle_outline),
      ('/my-bookings', 'My Pass', Icons.confirmation_number_outlined),
    ];
    final uri = GoRouterState.of(context).uri;
    final path = uri.path == '/login'
        ? (uri.queryParameters['next'] ?? '/login').split('?').first
        : uri.path;
    final active = switch (path) {
      '/' =>
        uri.queryParameters['section'] == null
            ? '/'
            : '/?section=${uri.queryParameters['section']}',
      '/book' || '/book/confirmation' => '/book',
      _
          when path.startsWith('/book/success/') ||
              path.startsWith('/booking/') ||
              path.startsWith('/pass/') =>
        '/my-bookings',
      _ when path.startsWith('/nikah/') => '/nikah',
      _ => path,
    };
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: VisitorInk.canvas,
        border: Border(top: BorderSide(color: VisitorInk.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              for (final item in destinations)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: active == item.$1,
                    child: InkWell(
                      key: ValueKey('bottom-navigation-${item.$1}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => item.$1 == '/book'
                          ? startVisitorBooking(context)
                          : context.go(item.$1),
                      child: AnimatedContainer(
                        duration: VisitorInk.motion(context, 180),
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 1,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: active == item.$1
                              ? VisitorInk.green
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (item.$1 == '/nikah')
                              NikahRings(
                                size: 17,
                                color: active == item.$1
                                    ? VisitorInk.lightGold
                                    : VisitorInk.muted,
                              )
                            else
                              Icon(
                                item.$3,
                                size: 17,
                                color: active == item.$1
                                    ? VisitorInk.lightGold
                                    : VisitorInk.muted,
                              ),
                            AppText(
                              item.$2,
                              textAlign: TextAlign.center,
                              style: VisitorInk.body(
                                10,
                                active == item.$1
                                    ? VisitorInk.lightGold
                                    : VisitorInk.muted,
                                FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
