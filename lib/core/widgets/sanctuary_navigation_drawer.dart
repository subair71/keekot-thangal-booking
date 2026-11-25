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
import '../utils/visit_clock.dart';
import 'components.dart';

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
          primary: route == '/book',
          selected: selected(route),
          badge: badge,
          onTap: () {
            final bookingContext = Scaffold.of(context).context;
            Navigator.of(context).pop();
            if (mobile && uri.path == '/' && route == '/book') {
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

    final entries = <Widget>[
      if (mobile)
        PageHeading(
          user?.admin == true
              ? 'All admin tools'
              : user?.khadim == true
              ? 'Staff tools'
              : 'Menu',
          eyebrow: 'Navigation',
        ),
      if (mobile)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MaqamSegments<String>(
            value: AppLanguage.of(context),
            onChanged: (v) => AppLanguage.select(context, v),
            children: const {'en': Text('English'), 'ml': Text('മലയാളം')},
          ),
        ),
      if (mobile && user?.staff == true)
        _NavigationCard(
          children: [
            if (user!.admin) ...[
              for (final item in [
                ('Dashboard', '/admin', Icons.dashboard_outlined),
                ('Bookings', '/admin/bookings', Icons.calendar_month),
                ('Visitor history', '/admin/visitor-history', Icons.history),
                (
                  'Khadim Assignments',
                  '/admin/assignments',
                  Icons.people_outline,
                ),
                (
                  'Khadim availability',
                  '/admin/availability',
                  Icons.event_available,
                ),
                ('Khadim accounts', '/admin/khadims', Icons.badge_outlined),
                (
                  'Important visit notice',
                  '/admin/notices',
                  Icons.campaign_outlined,
                ),
                ('Nikah dashboard', '/admin/nikah', Icons.favorite_border),
              ])
                link(item.$1, Icon(item.$3), item.$2),
            ] else if (user.khadim) ...[
              link('My visits', const Icon(Icons.checklist), '/khadim'),
              link(
                'My availability',
                const Icon(Icons.event_available),
                '/khadim/availability',
              ),
            ],
            if (user.can('gate'))
              link(
                'Scan visitor pass',
                const Icon(Icons.qr_code_scanner),
                '/admin/gate',
              ),
            if (user.can('slots'))
              link(
                'Slots & closures',
                const Icon(Icons.calendar_month_outlined),
                '/admin/slots',
              ),
            if (user.can('settings'))
              link(
                'Booking settings',
                const Icon(Icons.settings_outlined),
                '/admin/settings',
              ),
          ],
        ),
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
      if (mobile) const _SanctuaryGateStatus(),
      if (user != null) ...[
        const _NavigationSection('Your account'),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SanctuaryNavigationColors.container,
            borderRadius: BorderRadius.circular(12),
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
        _NavigationItem(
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
              draft.clear();
              router.go('/');
            } catch (error) {
              if (shellContext.mounted) {
                showMessage(shellContext, failureMessage(error));
              }
            }
          },
        ),
      ],
    ];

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
                                user?.admin == true
                                    ? 'Maqam administration'
                                    : user?.khadim == true
                                    ? 'Khadim workspace'
                                    : 'Keekkott Maqam',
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

class _SanctuaryGateStatus extends ConsumerWidget {
  const _SanctuaryGateStatus();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(configurationProvider);
    final day = VisitClock.today();
    final availability = ref.watch(availabilityProvider(day));
    final c = config.asData?.value;
    final a = availability.asData?.value;
    String label = 'Checking visiting hours…';
    if (config.hasError || availability.hasError) {
      label = 'Visiting hours unavailable';
    } else if (c != null && a != null) {
      // Use server time to avoid an incorrect gate status from the device clock.
      final custom = c.dateHours[day] as Map?;
      final open = VisitClock.epoch(
        day,
        custom?['openingTime'] as String? ?? c.openingTime,
      );
      final close = VisitClock.epoch(
        day,
        custom?['closingTime'] as String? ?? c.closingTime,
      );
      final inHours = !a.closed && a.serverNow >= open && a.serverNow < close;
      label =
          '${tr(context, a.closed
              ? 'No visits today'
              : inHours
              ? 'Within visiting hours'
              : 'Outside visiting hours')} · ${c.hoursForDate(day)}';
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: const BoxDecoration(
        color: AppColors.ivory,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        runSpacing: 2,
        children: [
          AppText(
            label,
            style: const TextStyle(
              fontSize: 10,
              height: 1.4,
              color: AppColors.muted,
            ),
          ),
          const AppText(
            'Free entry',
            style: TextStyle(
              fontSize: 9,
              height: 1.6,
              color: AppColors.secondary,
            ),
          ),
        ],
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
  const SanctuaryMenuButton({super.key, this.overlay = false});
  final bool overlay;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: IconButton.filledTonal(
      key: const ValueKey('header-menu'),
      tooltip: tr(context, 'Menu'),
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: overlay
            ? HomeColors.ivory
            : SanctuaryNavigationColors.container,
        foregroundColor: AppColors.emerald,
        side: BorderSide(
          color: overlay ? HomeColors.gold : SanctuaryNavigationColors.border,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
      icon: Icon(Icons.menu, size: overlay ? 24 : 20),
    ),
  );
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
            'KEEKKOTT SAYYID ATTAKKOYA THANGAL MAQAM',
            style: TextStyle(
              fontFamily: 'Playfair Display',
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
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.zero,
    child: Semantics(
      selected: selected,
      child: Container(
        decoration: primary
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(16),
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
                borderRadius: BorderRadius.circular(12),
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
                    fontWeight: primary ? FontWeight.w600 : FontWeight.w400,
                    color: primary ? AppColors.ivory : AppColors.primary,
                  ),
                ),
                if (primary) const _NavigationBadge('Free Pass', gold: true),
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
      borderRadius: BorderRadius.circular(20),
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
    borderRadius: BorderRadius.circular(12),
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
