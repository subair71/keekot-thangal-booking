import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import '../../features/booking/presentation/visit_notice_dialog.dart';
import '../../features/home/presentation/home_booking_sheet.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/bootstrap/providers.dart';
import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';
import '../offline/pass_cache.dart';
import 'components.dart';
import 'mobile_reference.dart';
import 'home_language_button.dart';
import 'sanctuary_mobile_shell.dart';
import 'premium.dart';

/// Full-screen navigation, using the shell's animated drawer lifecycle.
/// Closing removes only the menu and preserves the mounted page beneath it.
class SanctuaryNavigationDrawer extends ConsumerWidget {
  const SanctuaryNavigationDrawer({super.key, required this.uri});
  final Uri uri;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mobile = SanctuaryLayout.mobile(context);
    final user = ref.watch(authProvider).asData?.value;
    final bookings = ref.watch(myBookingsProvider).asData?.value;
    final notices = ref.watch(noticesProvider).asData?.value;
    final activePass = bookings?.any((booking) => booking.upcoming) ?? false;
    final unread = notices?.where((notice) => !notice.read).length ?? 0;

    bool selected(String route) => switch (route) {
      '/book' => uri.path == '/book' || uri.path.startsWith('/book/'),
      '/my-bookings' =>
        uri.path == '/my-bookings' ||
            uri.path.startsWith('/booking/') ||
            uri.path.startsWith('/pass/'),
      '/admin' =>
        uri.path == '/admin' ||
            (uri.path.startsWith('/admin/') &&
                uri.path != '/admin/notices' &&
                uri.path != '/admin/gate'),
      '/admin/notices' => uri.path == '/admin/notices',
      '/auth' => uri.path == '/auth' || uri.path == '/login',
      _ => uri.toString() == route,
    };

    Widget link(String label, Widget icon, String route, {Widget? badge}) =>
        _NavigationItem(
          key: ValueKey('navigation-route-$route'),
          label: label,
          icon: icon,
          primary: !mobile && route == '/book',
          selected: selected(route),
          badge: badge,
          onTap: () {
            final bookingContext = Scaffold.of(context).context;
            Navigator.of(context).pop();
            if (mobile && route == '/book' && !uri.path.startsWith('/book')) {
              showHomeBookingSheet(bookingContext);
            } else if (route == '/book') {
              startVisitorBooking(bookingContext);
            } else {
              context.go(route);
            }
          },
        );

    Widget loginLink(String label, IconData icon, String route) =>
        link(label, Icon(icon), uri.path == route ? uri.toString() : route);

    final signOut = _NavigationItem(
      label: 'Sign out',
      icon: const Icon(Icons.logout),
      onTap: () async {
        // Capture dependencies before closing the sheet disposes its ref.
        final auth = ref.read(authRepositoryProvider);
        final draft = ref.read(draftProvider.notifier);
        final router = GoRouter.of(context);
        final shellContext = Scaffold.of(context).context;
        final notificationCleanup = () async {
          try {
            await ref.read(notificationRepositoryProvider).disable();
          } catch (_) {
            // Notification failure must not prevent local sign-out.
          }
        }();
        Navigator.of(context).pop();
        try {
          await notificationCleanup;
          await auth.signOut();
          PassCache.clear();
          draft.clear();
          router.go('/');
        } catch (error) {
          if (shellContext.mounted) {
            showError(shellContext, failureMessage(error));
          }
        }
      },
    );
    final entries = <Widget>[
      _NavigationCard(
        children: [
          link(
            'Book a visit',
            const Icon(Icons.edit_calendar_outlined),
            '/book',
          ),
          link('Nikah', const _WeddingRingIcon(), '/nikah'),
          link(
            'Remembrance',
            const Icon(Icons.auto_stories_outlined),
            '/?section=remembrance',
          ),
          link(
            'Visitor guide',
            const Icon(Icons.menu_book_outlined),
            mobile ? '/information' : '/?section=guide',
          ),
          link(
            'Videos',
            const Icon(Icons.play_circle_outline),
            mobile ? '/videos' : '/?section=videos',
          ),
          link('FAQ', const Icon(Icons.help_outline), '/faq'),
          link('Contact us', const Icon(Icons.mail_outline), '/contact'),
        ],
      ),
      const _NavigationSection('My Bookings'),
      _NavigationCard(
        children: [
          link(
            'My Pass',
            const Icon(Icons.confirmation_number_outlined),
            '/my-bookings',
            badge: activePass ? const _NavigationBadge('Active pass') : null,
          ),
          link(
            'Notifications',
            const Icon(Icons.notifications_none),
            '/notifications',
            badge: unread > 0 ? _NavigationBadge('$unread', dark: true) : null,
          ),
          if (user == null) ...[
            loginLink('Visitor login', Icons.login, '/login'),
            // Staff login links belong only to their dedicated entry pages.
            // Public and signed-in visitor navigation never lists staff logins.
            if (uri.path == '/admin/login')
              loginLink(
                'Admin login',
                Icons.admin_panel_settings_outlined,
                '/admin/login',
              ),
            if (uri.path == '/khadim/login')
              loginLink('Khadim login', Icons.badge_outlined, '/khadim/login'),
          ],
        ],
      ),
      if (user?.staff == true || (user?.gate == true && user?.admin != true))
        _NavigationSection(
          user?.khadim == true ? 'Khadim dashboard' : 'Administration',
        ),
      if (user?.staff == true)
        link(
          user!.admin
              ? 'Dashboard'
              : user.khadim
              ? 'Khadim dashboard'
              : 'Administration',
          Icon(
            user.admin
                ? Icons.dashboard_outlined
                : Icons.verified_user_outlined,
          ),
          user.staffHome,
        ),
      if (user?.gate == true && user?.admin != true)
        link(
          'Validate visitor pass',
          const Icon(Icons.qr_code_scanner),
          '/admin/gate',
        ),
      if (user != null) ...[
        const _NavigationSection('Your account'),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SanctuaryNavigationColors.container,
            borderRadius: BorderRadius.circular(SanctuaryRadius.md),
            border: Border.all(color: SanctuaryNavigationColors.border),
          ),
          child: InfoLine(
            Icons.account_circle_outlined,
            user.admin
                ? 'Administrator'
                : user.khadim
                ? 'Khadim'
                : 'Your account',
            user.maskedPhone,
          ),
        ),
        const SizedBox(height: 6),
        signOut,
      ],
    ];

    if (mobile) {
      final isAdmin = user?.admin == true;
      final isKhadim = user?.khadim == true && !isAdmin;
      final staff = isAdmin || isKhadim;
      Widget group(List<Widget> links) => SurfaceCard(
        padding: 5,
        child: Column(
          children: [
            for (final (i, item) in links.indexed) ...[
              if (i > 0) const Divider(height: 1),
              item,
            ],
          ],
        ),
      );
      Widget grid(List<(String, String, IconData)> links) => LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth >= MediaQuery.textScalerOf(context).scale(235)
              ? 2
              : 1;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in links)
                SizedBox(
                  width: (c.maxWidth - (cols - 1) * 8) / cols,
                  child: link(item.$1, Icon(item.$3), item.$2),
                ),
            ],
          );
        },
      );
      final body = <Widget>[
        PageHeading(
          isAdmin
              ? 'Admin tools'
              : isKhadim
              ? 'My tools'
              : 'Menu',
          eyebrow: isAdmin
              ? 'Administration'
              : isKhadim
              ? 'Khadim workspace'
              : 'Navigation',
        ),
        if (!staff) ...[
          MaqamSegments<String>(
            value: AppLanguage.of(context),
            onChanged: (v) => AppLanguage.select(context, v),
            children: const {
              'en': Text('English', key: ValueKey('navigation-language-en')),
              'ml': Text('മലയാളം', key: ValueKey('navigation-language-ml')),
            },
          ),
          const SizedBox(height: 12),
          group([
            link(
              'Book a visit',
              const Icon(Icons.calendar_month_outlined),
              '/book',
            ),
            link('Nikah', const _WeddingRingIcon(), '/nikah'),
            link(
              'Visitor guide',
              const Icon(Icons.menu_book_outlined),
              '/information',
            ),
            link('Videos', const Icon(Icons.play_circle_outline), '/videos'),
            link(
              'Frequently asked questions',
              const Icon(Icons.help_outline),
              '/faq',
            ),
            link('Contact us', const Icon(Icons.mail_outline), '/contact'),
          ]),
          const SizedBox(height: 12),
          group([
            link(
              'My pass',
              const Icon(Icons.confirmation_number_outlined),
              '/my-bookings',
            ),
            link(
              'Notifications',
              const Icon(Icons.notifications_none),
              '/notifications',
            ),
            if (user == null) loginLink('Visitor login', Icons.login, '/login'),
            if (user == null && uri.path == '/admin/login')
              loginLink(
                'Admin login',
                Icons.admin_panel_settings_outlined,
                '/admin/login',
              ),
            if (user == null && uri.path == '/khadim/login')
              loginLink('Khadim login', Icons.badge_outlined, '/khadim/login'),
            if (user?.gate == true)
              link(
                'Validate visitor pass',
                const Icon(Icons.qr_code_scanner),
                '/admin/gate',
              ),
            if (user != null &&
                user.staff &&
                !(user.gate && user.staffHome == '/admin/gate'))
              link(
                'Administration',
                const Icon(Icons.admin_panel_settings_outlined),
                user.staffHome,
              ),
            if (user != null) signOut,
          ]),
        ] else if (isKhadim) ...[
          group([
            link('My assigned visits', const Icon(Icons.checklist), '/khadim'),
            link(
              'My availability',
              const Icon(Icons.event_available),
              '/khadim/availability',
            ),
          ]),
          if (user!.canBookForVisitor ||
              user.can('gate') ||
              user.can('slots') ||
              user.can('settings')) ...[
            const _NavigationSection('Additional permissions'),
            group([
              if (user.canBookForVisitor)
                link(
                  'Book for a visitor',
                  const Icon(Icons.calendar_today_outlined),
                  '/book',
                ),
              if (user.can('gate'))
                link(
                  'Gate verification',
                  const Icon(Icons.qr_code_scanner),
                  '/admin/gate',
                ),
              if (user.can('slots'))
                link(
                  'Slots & closures',
                  const Icon(Icons.event_busy),
                  '/admin/slots',
                ),
              if (user.can('settings'))
                link(
                  'Booking settings',
                  const Icon(Icons.settings),
                  '/admin/settings',
                ),
            ]),
          ],
          const SizedBox(height: 12),
          MobileCallout(
            user.maskedPhone,
            'Access is set by the Maqam administrator.',
            icon: Icons.account_circle_outlined,
          ),
          signOut,
        ] else ...[
          const _NavigationSection('Visitor operations'),
          grid([
            ('Dashboard', '/admin', Icons.dashboard_outlined),
            ('Bookings', '/admin/bookings', Icons.calendar_month),
            ('Visitor history', '/admin/visitor-history', Icons.history),
            ('Gate entry', '/admin/gate', Icons.qr_code_scanner),
          ]),
          const _NavigationSection('Schedule & staff'),
          grid([
            ('Slots & closures', '/admin/slots', Icons.event_busy),
            ('Assignments', '/admin/assignments', Icons.people_outline),
            ('Khadim accounts', '/admin/khadims', Icons.badge_outlined),
            (
              'Staff availability',
              '/admin/availability',
              Icons.event_available,
            ),
          ]),
          const _NavigationSection('Maqam services'),
          grid([
            ('Booking settings', '/admin/settings', Icons.settings),
            ('Visit notice', '/admin/notices', Icons.campaign_outlined),
            ('Nikah dashboard', '/admin/nikah', Icons.groups_outlined),
            ('Book a visit', '/book', Icons.calendar_today_outlined),
          ]),
          const SizedBox(height: 12),
          signOut,
        ],
      ];
      return Drawer(
        width: MediaQuery.sizeOf(context).width,
        backgroundColor: SanctuaryPalette.ivory,
        shape: const RoundedRectangleBorder(),
        child: SafeArea(
          child: Column(
            children: [
              // Premium redesign: the drawer opens under the same deep
              // header as the app bar.
              PremiumOnDark(
                child: ColoredBox(
                  color: premiumHeaderColor(
                    Theme.of(context).colorScheme.primary,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 3,
                    ),
                    child: Row(
                      children: [
                        const Emblem(size: 31),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppText(
                            AppBrand.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppFonts.serif,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: SanctuaryPalette.ivory,
                            ),
                          ),
                        ),
                        if (staff) const HomeLanguageButton(),
                        IconButton(
                          key: const ValueKey('close-navigation'),
                          tooltip: tr(context, 'Close'),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: SanctuaryPalette.accentTint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  key: const ValueKey('navigation-links'),
                  padding: const EdgeInsets.fromLTRB(19, 16, 19, 12),
                  children: body,
                ),
              ),
              SanctuaryMobileNavigation(uri: uri, menuOpen: true),
            ],
          ),
        ),
      );
    }
    return Drawer(
      width: MediaQuery.sizeOf(context).width,
      backgroundColor: AppColors.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // On short screens / with larger text the footer scrolls with links.
                final pinFooter =
                    constraints.maxHeight >= 640 &&
                    MediaQuery.textScalerOf(context).scale(1) <= 1.4;
                return Column(
                  children: [
                    if (mobile)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            const Emblem(size: 32),
                            const SizedBox(width: 8),
                            Expanded(
                              child: AppText(
                                AppBrand.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              key: const ValueKey('close-navigation'),
                              tooltip: tr(context, 'Close'),
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      )
                    else
                      const _NavigationHeader(),
                    Expanded(
                      child: ListView(
                        key: const ValueKey('navigation-links'),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: [
                          ...entries,
                          if (!pinFooter) const _NavigationFooter(),
                        ],
                      ),
                    ),
                    if (pinFooter) const _NavigationFooter(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows staff entry points only within their dedicated login routes.
class SanctuaryLoginButton extends ConsumerWidget {
  const SanctuaryLoginButton({super.key, required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider).asData?.value != null) {
      return const SizedBox.shrink();
    }
    final route = path == '/admin/login' || path == '/khadim/login'
        ? path
        : '/login';
    final label = route == '/admin/login'
        ? 'Admin login'
        : route == '/khadim/login'
        ? 'Khadim login'
        : 'Visitor login';
    final maxWidth = MediaQuery.sizeOf(context).width / 3;
    return TextButton(
      key: const ValueKey('navigation-login'),
      onPressed: () {
        if (path != route) context.go(route);
      },
      style: TextButton.styleFrom(
        minimumSize: SanctuaryLayout.mobile(context)
            ? const Size(48, 48)
            : const Size(44, 44),
        maximumSize: Size(maxWidth, double.infinity),
        foregroundColor: AppColors.emerald,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: AppText(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}

class SanctuaryMenuButton extends StatelessWidget {
  const SanctuaryMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (SanctuaryLayout.mobile(context)) {
      return MobileHeaderButton(
        key: const ValueKey('header-menu'),
        label: tr(context, 'Menu'),
        icon: Icons.menu,
        onPressed: () {
          FocusManager.instance.primaryFocus?.unfocus();
          Scaffold.of(context).openDrawer();
        },
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: IconButton.filledTonal(
        key: const ValueKey('header-menu'),
        tooltip: tr(context, 'Menu'),
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: SanctuaryNavigationColors.container,
          foregroundColor: AppColors.emerald,
          side: BorderSide(color: SanctuaryNavigationColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SanctuaryRadius.md),
          ),
        ),
        onPressed: () {
          FocusManager.instance.primaryFocus?.unfocus();
          final scaffold = Scaffold.of(context);
          if (SanctuaryLayout.mobile(context)) {
            scaffold.openDrawer();
          } else {
            scaffold.openEndDrawer();
          }
        },
        icon: const Icon(Icons.menu, size: 20),
      ),
    );
  }
}

class _NavigationHeader extends StatelessWidget {
  const _NavigationHeader();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [SanctuaryNavigationColors.container, AppColors.canvas],
      ),
      border: Border(
        bottom: BorderSide(color: SanctuaryNavigationColors.border),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: SanctuaryNavigationColors.gold.withValues(alpha: .5),
            ),
          ),
          child: const Emblem(size: 36),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: AppText(
            AppBrand.name,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 18,
              height: 1.45,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              letterSpacing: .4,
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton.filledTonal(
          key: const ValueKey('close-navigation'),
          tooltip: tr(context, 'Close navigation'),
          style: IconButton.styleFrom(
            minimumSize: const Size(44, 44),
            shape: const CircleBorder(),
            backgroundColor: SanctuaryNavigationColors.container,
            foregroundColor: AppColors.emerald,
            side: const BorderSide(color: SanctuaryNavigationColors.border),
          ),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close, size: 18),
        ),
      ],
    ),
  );
}

class _WeddingRingIcon extends StatelessWidget {
  const _WeddingRingIcon();

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return Center(
      child: SvgPicture.string(
        '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"
          fill="none" stroke="currentColor" stroke-width="1.8"
          stroke-linejoin="round">
          <circle cx="12" cy="15" r="7.5"/>
          <path d="M12 7.5 8.5 3.8 10 1.8h4l1.5 2z"/>
          <path d="M8.5 3.8h7" stroke-width="1"/>
        </svg>''',
        width: theme.size,
        height: theme.size,
        theme: SvgTheme(currentColor: theme.color ?? AppColors.emerald),
        excludeFromSemantics: true,
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
    this.selected = false,
    this.badge,
  });
  final String label;
  final Widget icon;
  final VoidCallback onTap;
  final bool primary, selected;
  final Widget? badge;

  @override
  Widget build(BuildContext context) => SanctuaryLayout.mobile(context)
      ? Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(SanctuaryRadius.sm),
          child: ListTile(
            onTap: onTap,
            selected: selected,
            minTileHeight: 48,
            minLeadingWidth: 26,
            horizontalTitleGap: 8,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: Container(
              width: 27,
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: .075),
                borderRadius: BorderRadius.circular(SanctuaryRadius.sm),
              ),
              child: IconTheme(
                data: IconThemeData(
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
                child: icon,
              ),
            ),
            title: AppText(
              label,
              style: const TextStyle(
                fontSize: 13,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: const Icon(Icons.chevron_right, size: 14),
          ),
        )
      : Padding(
          padding: EdgeInsets.zero,
          child: Semantics(
            selected: selected,
            child: Container(
              decoration: primary
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.emerald.withValues(alpha: .16),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    )
                  : null,
              child: Material(
                color: primary
                    ? AppColors.emerald
                    : selected
                    ? SanctuaryNavigationColors.container
                    : AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(primary ? 16 : 12),
                  side: BorderSide(
                    color: selected && !primary
                        ? SanctuaryNavigationColors.border
                        : Colors.transparent,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: primary ? 4 : 0,
                  ),
                  minTileHeight: 44,
                  minLeadingWidth: 24,
                  horizontalTitleGap: 12,
                  leading: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: primary
                          ? AppColors.white.withValues(alpha: .08)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(SanctuaryRadius.md),
                    ),
                    child: IconTheme.merge(
                      data: IconThemeData(
                        size: 22,
                        color: primary
                            ? SanctuaryNavigationColors.goldLight
                            : AppColors.emerald,
                      ),
                      child: icon,
                    ),
                  ),
                  title: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppText(
                        label,
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.4,
                          fontWeight: primary
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: primary ? AppColors.ivory : AppColors.primary,
                        ),
                      ),
                      if (primary)
                        const _NavigationBadge('Free Pass', gold: true),
                      ?badge,
                    ],
                  ),
                  trailing: Container(
                    width: primary ? 24 : 18,
                    height: primary ? 24 : 18,
                    decoration: primary
                        ? BoxDecoration(
                            color: AppColors.white.withValues(alpha: .1),
                            shape: BoxShape.circle,
                          )
                        : null,
                    child: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: primary ? AppColors.ivory : AppColors.muted,
                    ),
                  ),
                  onTap: onTap,
                ),
              ),
            ),
          ),
        );
}

class _NavigationBadge extends StatelessWidget {
  const _NavigationBadge(this.label, {this.gold = false, this.dark = false});
  final String label;
  final bool gold, dark;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: gold
          ? SanctuaryNavigationColors.gold.withValues(alpha: .16)
          : dark
          ? AppColors.emerald
          : SanctuaryNavigationColors.container,
      borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
      border: gold
          ? Border.all(
              color: SanctuaryNavigationColors.gold.withValues(alpha: .35),
            )
          : null,
    ),
    child: AppText(
      label,
      style: TextStyle(
        fontSize: 11,
        height: 1.4,
        fontWeight: FontWeight.w700,
        color: gold
            ? SanctuaryNavigationColors.goldLight
            : dark
            ? AppColors.ivory
            : AppColors.emerald,
      ),
    ),
  );
}

class _NavigationSection extends StatelessWidget {
  const _NavigationSection(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
    child: AppText(
      label,
      style: const TextStyle(
        fontSize: 17,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: AppColors.muted,
      ),
    ),
  );
}

class _NavigationCard extends StatelessWidget {
  const _NavigationCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(SanctuaryRadius.md),
    clipBehavior: Clip.antiAlias,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0 && children[i] is! SizedBox && children[i - 1] is! SizedBox)
            Padding(
              padding: const EdgeInsets.only(left: 52),
              child: Divider(
                height: 1,
                color: SanctuaryNavigationColors.border.withValues(alpha: .4),
              ),
            ),
          children[i],
        ],
      ],
    ),
  );
}

class _NavigationFooter extends StatelessWidget {
  const _NavigationFooter();

  @override
  Widget build(BuildContext context) {
    final language = AppLanguage.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: SanctuaryNavigationColors.container,
        border: Border(
          top: BorderSide(color: SanctuaryNavigationColors.border),
        ),
      ),
      child: Semantics(
        label: tr(context, 'Choose language'),
        child: MaqamSegments<String>(
          value: language,
          onChanged: (value) => AppLanguage.select(context, value),
          children: {
            for (final entry in const [('en', 'EN'), ('ml', 'MA')])
              entry.$1: Text(
                entry.$2,
                key: ValueKey('navigation-language-${entry.$1}'),
              ),
          },
        ),
      ),
    );
  }
}
