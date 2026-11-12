import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bootstrap/providers.dart';
import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';
import 'components.dart';
import 'sanctuary_mobile_shell.dart';
import 'sanctuary_navigation_drawer.dart';
import 'staff_navigation.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});
  final Widget child;
  static const routes = ['/', '/book', '/my-bookings', '/information'];
  static const labels = [
    'Home',
    'Book Visit',
    'My Bookings',
    'Visitor Information',
  ];
  static const icons = [
    Icons.home_outlined,
    Icons.calendar_month_outlined,
    Icons.confirmation_number_outlined,
    Icons.info_outline,
  ];
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = GoRouterState.of(context).uri.path;
    final user = ref.watch(authProvider).asData?.value;
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 768;
    final wide =
        width >= 1180 && MediaQuery.textScalerOf(context).scale(1) <= 1.2;
    final staff =
        user?.staff == true &&
        !path.endsWith('/login') &&
        (path.startsWith('/admin') ||
            path.startsWith('/khadim') ||
            (path.startsWith('/book') && user!.canBookForVisitor));
    const drawer = SanctuaryNavigationDrawer();
    return Scaffold(
      backgroundColor: AppColors.ivory,
      drawer: mobile ? drawer : null,
      endDrawer: mobile ? null : drawer,
      drawerScrimColor: AppColors.forest.withValues(alpha: .46),
      appBar: mobile
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(84),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.ivory,
                  border: Border(bottom: BorderSide(color: AppColors.outline)),
                ),
                child: SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => context.go('/'),
                              child: Row(
                                children: [
                                  const Emblem(size: 46),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 350,
                                      ),
                                      child: const AppText(
                                        AppBrand.name,
                                        style: TextStyle(
                                          fontFamily: 'Playfair Display',
                                          fontSize: 16,
                                          height: 1.3,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.emerald,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (wide) ...[
                            for (final i in [0, 2, 3])
                              TextButton(
                                onPressed: () => context.go(routes[i]),
                                child: AppText(labels[i]),
                              ),
                            const SizedBox(width: 12),
                          ],
                          FilledButton(
                            onPressed: () => context.go('/book'),
                            child: const AppText('Book a Visit'),
                          ),
                          IconButton(
                            tooltip: tr(context, 'Notifications'),
                            onPressed: () => context.go('/notifications'),
                            icon: const Icon(Icons.notifications_outlined),
                          ),
                          const SanctuaryMenuButton(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
      body: Column(
        children: [
          if (mobile) const SanctuaryMobileHeader(),
          if (staff && !wide) const StaffRoleBar(),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (staff && wide) const StaffSidebar(),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: !wide && MediaQuery.viewInsetsOf(context).bottom == 0
          ? const SanctuaryMobileNavigation()
          : null,
    );
  }
}
