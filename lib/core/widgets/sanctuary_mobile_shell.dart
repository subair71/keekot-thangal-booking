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
  visitor(Color(0xff1b5948), Color(0xffdfebe1), 'Keekkott Maqam'),
  khadim(Color(0xff164f58), Color(0xffdfedef), 'Khadim workspace'),
  admin(Color(0xff273c50), Color(0xffe2e8ee), 'Maqam administration'),
  nikah(Color(0xff714754), Color(0xfff1e4e5), 'Keekkott Maqam');

  const MobileWorkspace(this.ink, this.tint, this.title);
  final Color ink, tint;
  final String title;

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
    this.compact = true,
    this.workspace = MobileWorkspace.visitor,
    this.nikahAdmin = false,
    this.onMenu,
  });
  final bool compact, nikahAdmin;
  final VoidCallback? onMenu;
  final MobileWorkspace workspace;
  @override
  Widget build(BuildContext context) => compact
      ? ColoredBox(
          color: const Color(0xfffbfbf9),
          child: SafeArea(
            bottom: false,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xffdce2d9))),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 3, 8, 3),
                child: Row(
                  children: [
                    const Emblem(size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            nikahAdmin
                                ? 'Nikah administration'
                                : workspace.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              height: 1.36,
                              color: workspace.ink,
                            ),
                          ),
                          AppText(
                            nikahAdmin ||
                                    workspace == MobileWorkspace.khadim ||
                                    workspace == MobileWorkspace.admin
                                ? 'Staff access'
                                : 'Chavakkad · Kerala',
                            uppercase: true,
                            style: const TextStyle(
                              fontSize: 9,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.45,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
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
                ),
              ),
            ),
          ),
        )
      : const _HomeHeroHeader();
}

class _HomeHeroHeader extends StatelessWidget {
  const _HomeHeroHeader();

  @override
  Widget build(BuildContext context) {
    final english = AppLanguage.of(context) == 'en';
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    final identity = Row(
      children: [
        Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: HomeColors.ivory,
            border: Border.all(color: HomeColors.gold),
          ),
          child: const ClipOval(child: Emblem(size: 42)),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Tooltip(
                message: tr(context, AppBrand.name),
                child: AppText(
                  AppBrand.name,
                  maxLines: largeText ? null : 2,
                  overflow: largeText ? null : TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: HomeColors.ivory,
                    fontSize: english ? 15.4 : 14,
                    letterSpacing: 0,
                    height: 1.2,
                  ),
                ),
              ),
              AppText(
                english ? 'Chavakkad Maqam' : 'Chavakkad, Kerala',
                style: TextStyle(
                  fontSize: english ? 12.1 : 11,
                  height: 1.3,
                  color: HomeColors.sand,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    const controls = Wrap(
      spacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        HomeLanguageButton(overlay: true),
        SanctuaryMenuButton(overlay: true),
      ],
    );
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 305 || largeText) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [identity, const SizedBox(height: 6), controls],
              );
            }
            return Row(
              children: [
                Expanded(child: identity),
                const SizedBox(width: 4),
                controls,
              ],
            );
          },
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
        ('/', 'Home', Icons.home_outlined),
        ('/book', 'Book', Icons.calendar_month_outlined),
        ('/my-bookings', 'My pass', Icons.confirmation_number_outlined),
        ('/nikah', 'Nikah', Icons.favorite_border),
      ],
      ('menu', 'Menu', Icons.menu),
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
    if (!entries.any((e) => e.$1 == active) ||
        uri.queryParameters['section'] != null) {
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
                        context.go(route);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 54),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 1,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 43,
                                height: 22,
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
                                        size: 17,
                                        color: active == route
                                            ? role.ink
                                            : AppColors.muted,
                                      ),
                              ),
                              const SizedBox(height: 2),
                              AppText(
                                label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 9,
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

/// The booking overlays retain real device insets and the visitor navigation.
class MobileBookingFrame extends StatelessWidget {
  const MobileBookingFrame({
    super.key,
    required this.child,
    required this.onDestination,
  });
  final Widget child;
  final ValueChanged<String> onDestination;
  @override
  Widget build(BuildContext context) => Theme(
    data: mobileSanctuaryTheme(
      Theme.of(context),
      language: AppLanguage.of(context),
    ),
    child: Material(
      color: const Color(0xfffbfbf7),
      child: Column(
        children: [
          SanctuaryAppBar(onMenu: () => onDestination('menu')),
          Expanded(child: child),
          SanctuaryMobileNavigation(
            uri: Uri(path: '/book'),
            onDestination: (path) {
              if (path != '/book') onDestination(path);
            },
          ),
        ],
      ),
    ),
  );
}
