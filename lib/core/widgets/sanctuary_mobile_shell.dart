import '../../app/router/mobile_destinations.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/bootstrap/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../features/authentication/domain/auth_repository.dart';
import '../../features/booking/presentation/visit_notice_dialog.dart';
import '../../features/home/presentation/home_booking_sheet.dart';
import '../localization/app_language.dart';
import 'components.dart';
import 'home_language_button.dart';
import 'sanctuary_navigation_drawer.dart';

enum MobileWorkspace {
  visitor(Color(0xff1b5948), Color(0xffdfebe1), 'Chavakkad · Kerala'),
  khadim(Color(0xff164f58), Color(0xffdfedef), 'Khadim workspace'),
  admin(Color(0xff273c50), Color(0xffe2e8ee), 'Maqam administration'),
  nikah(Color(0xff714754), Color(0xfff1e4e5), 'Chavakkad · Kerala');

  const MobileWorkspace(this.ink, this.tint, this.subtitle);
  final Color ink, tint;
  final String subtitle;

  static MobileWorkspace forPage(String path, AppUser? user) {
    if (path.startsWith('/nikah') || path.startsWith('/admin/nikah')) {
      return nikah;
    }
    if (path.startsWith('/khadim') ||
        (user?.khadim == true &&
            (path.startsWith('/admin/') || path.startsWith('/book')))) {
      return khadim;
    }
    if (path.startsWith('/admin') ||
        (user?.admin == true &&
            (path == '/book' || path.startsWith('/book/')))) {
      return admin;
    }
    return visitor;
  }
}

class SanctuaryAppBar extends StatelessWidget {
  const SanctuaryAppBar({
    super.key,
    this.home = false,
    this.workspace = MobileWorkspace.visitor,
    this.nikahAdmin = false,
    this.onMenu,
    this.detailUri,
  });
  final Uri? detailUri;
  final bool home, nikahAdmin;
  final VoidCallback? onMenu;
  final MobileWorkspace workspace;
  @override
  Widget build(BuildContext context) {
    final detail = detailUri;
    if (detail != null) {
      return Material(
        color: const Color(0xfffbfbf9),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: kToolbarHeight,
            child: Row(
              children: [
                BackButton(
                  onPressed: () => backFromMobilePage(context, detail),
                ),
                Expanded(
                  child: AppText(
                    mobilePageTitle(detail),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const HomeLanguageButton(),
                const SanctuaryMenuButton(),
              ],
            ),
          ),
        ),
      );
    }
    final name = AppText(
      AppBrand.name,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: home ? 14 : 13,
        height: 1.36,
        color: workspace.ink,
      ),
    );
    final subtitle = AppText(
      nikahAdmin ? 'Nikah administration' : workspace.subtitle,
      uppercase: true,
      style: const TextStyle(
        fontSize: 9,
        height: 1.35,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.45,
        color: AppColors.muted,
      ),
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const HomeLanguageButton(),
        if (onMenu == null)
          const SanctuaryMenuButton()
        else
          MobileHeaderButton(
            key: const ValueKey('header-menu'),
            label: tr(context, 'Menu'),
            icon: Icons.menu,
            onPressed: onMenu!,
          ),
      ],
    );
    final largeText = MediaQuery.textScalerOf(context).scale(13) > 19;
    return ColoredBox(
      color: home ? HomeColors.ivory : const Color(0xfffbfbf9),
      child: SafeArea(
        bottom: false,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xffdce2d9))),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kToolbarHeight),
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, home ? 6 : 3, 8, home ? 6 : 3),
              child: largeText
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        name,
                        Row(
                          children: [
                            const Emblem(size: 32),
                            const SizedBox(width: 10),
                            if (home)
                              const Spacer()
                            else
                              Expanded(child: subtitle),
                            controls,
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        const Emblem(size: 32),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [name, if (!home) subtitle],
                          ),
                        ),
                        controls,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class SanctuaryMobileNavigation extends ConsumerWidget {
  const SanctuaryMobileNavigation({
    super.key,
    required this.uri,
    this.menuOpen = false,
    this.onDestination,
  });
  final Uri uri;
  final bool menuOpen;
  final ValueChanged<String>? onDestination;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    final path = uri.path;
    final role = MobileWorkspace.forPage(path, user);
    final inAdmin =
        role == MobileWorkspace.admin || path.startsWith('/admin/nikah');
    final entries = <(String, String, IconData)>[
      if (inAdmin) ...[
        if (user?.admin == true)
          ('/admin', 'Overview', Icons.dashboard_outlined),
        if (user?.admin == true)
          ('/admin/bookings', 'Bookings', Icons.calendar_today_outlined),
        if (user?.can('gate') == true)
          ('/admin/gate', 'Gate', Icons.qr_code_scanner),
      ] else if (role == MobileWorkspace.khadim) ...[
        ('/khadim', 'My visits', Icons.checklist),
        (
          '/khadim/availability',
          'Availability',
          Icons.event_available_outlined,
        ),
      ] else ...[
        // Redesign: Sanctuary · Book · My pass · Remembrance · More.
        // Nikah stays on the home card and in More.
        ('/', 'Sanctuary', Icons.home_outlined),
        ('/book', 'Book', Icons.calendar_month_outlined),
        ('/my-bookings', 'My pass', Icons.qr_code_2),
        ('/?section=remembrance', 'Remembrance', Icons.nightlight_outlined),
      ],
      (
        'menu',
        inAdmin || role == MobileWorkspace.khadim ? 'Menu' : 'More',
        Icons.menu,
      ),
    ];
    String active = path;
    if (path.startsWith('/khadim/visits/')) active = '/khadim';
    if (path.startsWith('/nikah')) active = '/nikah';
    if (path.startsWith('/book/') ||
        path.startsWith('/booking/') ||
        path.startsWith('/pass/')) {
      active = path == '/book/confirmation' ? '/book' : '/my-bookings';
    }
    if (role == MobileWorkspace.khadim && path.startsWith('/book')) {
      active = '/khadim';
    }
    if (role == MobileWorkspace.admin) {
      if (path.startsWith('/book')) active = '/admin/bookings';
      if (['/admin/visitor-history', '/admin/assignments'].contains(path)) {
        active = '/admin';
      }
    }
    if (path == '/remembrance' ||
        uri.queryParameters['section'] == 'remembrance') {
      active = '/?section=remembrance';
    }
    if (!entries.any((e) => e.$1 == active) ||
        (uri.queryParameters['section'] != null &&
            active != '/?section=remembrance')) {
      active = 'menu';
    }
    if (menuOpen) active = 'menu';
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xffd9e1d7))),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (route, label, icon) in entries)
                Expanded(
                  child: Semantics(
                    selected: active == route,
                    button: true,
                    child: InkWell(
                      key: ValueKey('bottom-navigation-$route'),
                      onTap: () {
                        if (onDestination != null) {
                          onDestination!(route);
                          return;
                        }
                        final host = Scaffold.of(context);
                        final navigationContext = menuOpen
                            ? host.context
                            : context;
                        if (menuOpen) Navigator.of(context).pop();
                        if (route == 'menu') {
                          if (menuOpen) return;
                          Scaffold.of(context).openDrawer();
                          return;
                        }
                        if (route == '/book') {
                          if (uri.path == '/') {
                            showHomeBookingSheet(navigationContext);
                          } else {
                            startVisitorBooking(navigationContext);
                          }
                          return;
                        }
                        final target = route == '/?section=remembrance'
                            ? '/remembrance'
                            : route;
                        if (uri.toString() == target) {
                          final scroll = ref.read(tabScrollProvider(target));
                          if (scroll.hasClients) {
                            if (MediaQuery.disableAnimationsOf(
                              navigationContext,
                            )) {
                              scroll.jumpTo(0);
                            } else {
                              scroll.animateTo(
                                0,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                              );
                            }
                          }
                          return;
                        }
                        navigationContext.go(target);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 62),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 1,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 52,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: active == route ? role.tint : null,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: route == '/nikah'
                                    ? SvgPicture.asset(
                                        'assets/brand/nikah-bands.svg',
                                        width: 17,
                                        height: 17,
                                      )
                                    : Icon(
                                        icon,
                                        size: 20,
                                        color: active == route
                                            ? role.ink
                                            : AppColors.muted,
                                      ),
                              ),
                              const SizedBox(height: 2),
                              AppText(
                                label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.3,
                                  fontWeight: active == route
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active == route
                                      ? role.ink
                                      : AppColors.muted,
                                ),
                              ),
                            ],
                          ),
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
