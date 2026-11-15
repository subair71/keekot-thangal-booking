import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bootstrap/providers.dart';
import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';
import 'components.dart';
import 'sanctuary_navigation_drawer.dart';
import '../../features/home/presentation/home_booking_sheet.dart';

class SanctuaryMobileHeader extends StatelessWidget {
  const SanctuaryMobileHeader({super.key, this.keyboardOpen = false});
  final bool keyboardOpen;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.ivory,
      border: Border(bottom: BorderSide(color: AppColors.outline)),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            InkWell(
              onTap: () => context.go('/'),
              child: const Emblem(size: 38),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: AppText(
                AppBrand.name,
                style: TextStyle(
                  fontFamily: 'Playfair Display',
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  height: 1.4,
                  color: AppColors.emerald,
                ),
              ),
            ),
            const SanctuaryMenuButton(),
          ],
        ),
      ),
    ),
  );
}

class SanctuaryMobileNavigation extends ConsumerWidget {
  const SanctuaryMobileNavigation({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = GoRouterState.of(context).uri.path;
    final user = ref.watch(authProvider).asData?.value;
    final staff =
        user?.staff == true &&
        !path.endsWith('/login') &&
        (path.startsWith('/admin') || path.startsWith('/khadim'));
    final items = <(String, String, IconData)>[
      if (staff) ...[
        (
          user!.khadim ? '/khadim' : '/admin',
          user.khadim ? 'My visits' : 'Dashboard',
          Icons.dashboard_outlined,
        ),
        if (user.khadim)
          ('/khadim/availability', 'Availability', Icons.event_note_outlined)
        else
          ('/admin/bookings', 'Bookings', Icons.calendar_month_outlined),
        if (user.can('gate'))
          ('/admin/gate', 'Scan Pass', Icons.qr_code_scanner)
        else if (user.canBookForVisitor)
          ('/book', 'Book Visit', Icons.add_circle_outline)
        else
          ('/', 'Home', Icons.home_outlined),
      ] else ...[
        ('/', 'Home', Icons.home_outlined),
        ('/book', 'Book Visit', Icons.calendar_month_outlined),
        ('/my-bookings', 'My Pass', Icons.confirmation_number_outlined),
      ],
      ('menu', 'Menu', Icons.menu),
    ];
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.ivory,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final item in items)
              Expanded(
                child: Builder(
                  builder: (c) {
                    final active =
                        path == item.$1 ||
                        (item.$1 == '/my-bookings' &&
                            (path.startsWith('/pass/') ||
                                path.startsWith('/booking/') ||
                                path.startsWith('/book/success/')));
                    return Semantics(
                      selected: active,
                      child: InkWell(
                        key: ValueKey('bottom-navigation-${item.$1}'),
                        onTap: () {
                          if (item.$1 != 'menu') {
                            if (path == '/' &&
                                item.$1 == '/book' &&
                                MediaQuery.sizeOf(context).width < 768) {
                              showHomeBookingSheet(context);
                              return;
                            }
                            context.go(item.$1);
                            return;
                          }
                          if (MediaQuery.sizeOf(c).width < 768) {
                            Scaffold.of(c).openDrawer();
                          } else {
                            Scaffold.of(c).openEndDrawer();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 2,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: active
                                    ? AppColors.gold
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.$3,
                                size: 22,
                                color: active
                                    ? AppColors.emerald
                                    : AppColors.muted,
                              ),
                              const SizedBox(height: 5),
                              AppText(
                                item.$2,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active
                                      ? AppColors.emerald
                                      : AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
