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
import 'premium.dart';
import 'sanctuary_navigation_drawer.dart';

enum MobileWorkspace {
  visitor(
    SanctuaryPalette.primaryAlt,
    SanctuaryPalette.selected,
    'Chavakkad · Kerala',
  ),
  khadim(
    SanctuaryPalette.khadim,
    SanctuaryPalette.khadimTint,
    'Khadim workspace',
  ),
  admin(
    SanctuaryPalette.admin,
    SanctuaryPalette.adminTint,
    'Maqam administration',
  ),
  nikah(
    SanctuaryPalette.nikah,
    SanctuaryPalette.nikahTint,
    'Chavakkad · Kerala',
  );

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
  });
  final bool home, nikahAdmin;
  final VoidCallback? onMenu;
  final MobileWorkspace workspace;
  @override
  Widget build(BuildContext context) {
    // Premium redesign: the header sits on the workspace's deep colour
    // with ivory type and gold-ringed controls.
    final deep = premiumHeaderColor(workspace.ink);
    final name = AppText(
      AppBrand.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontFamily: AppFonts.serif,
        fontWeight: FontWeight.w500,
        fontSize: 13.5,
        height: 1.2,
        color: SanctuaryPalette.ivory,
      ),
    );
    final subtitle = AppText(
      nikahAdmin ? 'Nikah administration' : workspace.subtitle,
      style: const TextStyle(
        fontSize: 11,
        height: 1.35,
        fontWeight: FontWeight.w500,
        color: SanctuaryDecor.premiumMist,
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
    final emblem = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: SanctuaryPalette.accentTint.withValues(alpha: .7),
          width: 1.5,
        ),
      ),
      child: const Emblem(size: 32),
    );
    final largeText = MediaQuery.textScalerOf(context).scale(13) > 19;
    return PremiumOnDark(
      child: ColoredBox(
        color: deep,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, home ? 8 : 5, 8, home ? 8 : 5),
            child: largeText
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      name,
                      Row(
                        children: [
                          emblem,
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
                      emblem,
                      const SizedBox(width: 12),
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
    if (uri.queryParameters['section'] == 'remembrance') {
      active = '/?section=remembrance';
    }
    if (!entries.any((e) => e.$1 == active) ||
        (uri.queryParameters['section'] != null &&
            active != '/?section=remembrance')) {
      active = 'menu';
    }
    if (menuOpen) active = 'menu';
    // Premium redesign: a floating capsule in the workspace's deep colour
    // with a gold pill behind the active destination.
    final deep = premiumHeaderColor(role.ink);
    return Material(
      color: SanctuaryPalette.ivory,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 4, 14, 0),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: deep,
            borderRadius: BorderRadius.circular(36),
            boxShadow: const [
              BoxShadow(
                color: SanctuaryDecor.premiumHeaderShadow,
                blurRadius: 32,
                spreadRadius: -12,
                offset: Offset(0, 16),
              ),
            ],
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
                      borderRadius: BorderRadius.circular(30),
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
                                width: 52,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: active == route
                                      ? SanctuaryPalette.accentTint
                                      : null,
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
                                            ? deep
                                            : SanctuaryDecor.premiumMist,
                                      ),
                              ),
                              const SizedBox(height: 2),
                              _NavigationLabel(
                                label,
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.3,
                                  fontWeight: active == route
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active == route
                                      ? SanctuaryPalette.accentTint
                                      : SanctuaryDecor.premiumMist,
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

/// A single word such as "Remembrance" shrinks to fit instead of breaking
/// mid-word; labels with spaces may still wrap onto two lines.
class _NavigationLabel extends StatelessWidget {
  const _NavigationLabel(this.label, {required this.style});
  final String label;
  final TextStyle style;
  @override
  Widget build(BuildContext context) {
    final text = AppText(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: style,
    );
    if (tr(context, label).trim().contains(' ')) return text;
    return FittedBox(fit: BoxFit.scaleDown, child: text);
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
      color: SanctuaryPalette.ivory,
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
