import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';

/// The existing admin destinations, collected on the existing /admin route.
class AdminDashboardNavigation extends ConsumerWidget {
  const AdminDashboardNavigation({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    // /admin is administrator-only. Keep that rule even when embedded directly.
    if (user == null || !user.admin) return const SizedBox.shrink();
    final mobile = SanctuaryLayout.mobile(context);
    const settings = ('settings', 'Settings', Icons.settings_outlined);
    final items = [
      ('nikah', 'Nikah management', Icons.favorite_border),
      ('bookings', 'Bookings', Icons.calendar_month_outlined),
      ('slots', 'Slots & closures', Icons.event_busy_outlined),
      ('gate', 'Scan visitor pass', Icons.qr_code_scanner),
      ('notices', 'Important visit notice', Icons.campaign_outlined),
      ('khadims', 'Khadim accounts', Icons.group_outlined),
      if (mobile) settings,
      ('assignments', 'Khadim Assignments', Icons.assignment_ind_outlined),
      ('availability', 'Khadim availability', Icons.event_available_outlined),
      if (!mobile) settings,
    ].where((item) => user.can(item.$1)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          'Quick access',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
            final columns =
                constraints.maxWidth < 280 ||
                    largeText ||
                    AppLanguage.of(context) == 'ml'
                ? 1
                : constraints.maxWidth >= 760
                ? 4
                : 2;
            return Wrap(
              key: const ValueKey('admin-dashboard-navigation'),
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final item in items)
                  if (mobile)
                    SizedBox(
                      width: item.$1 == 'nikah'
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 10 * (columns - 1)) /
                                columns,
                      child: _MobileShortcut(
                        key: ValueKey('admin-destination-${item.$1}'),
                        item: item,
                      ),
                    )
                  else
                    SizedBox(
                      width:
                          (constraints.maxWidth - 10 * (columns - 1)) / columns,
                      child: OutlinedButton(
                        key: ValueKey('admin-destination-${item.$1}'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(44, 88),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 16,
                          ),
                          backgroundColor: AppColors.white,
                          foregroundColor: AppColors.emerald,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () => context.go('/admin/${item.$1}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(item.$3, size: 24),
                                const Spacer(),
                                const Icon(
                                  Icons.chevron_right,
                                  size: 17,
                                  color: AppColors.muted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            AppText(
                              item.$2,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MobileShortcut extends StatelessWidget {
  const _MobileShortcut({super.key, required this.item});
  final (String, String, IconData) item;

  @override
  Widget build(BuildContext context) {
    final (route, label, icon) = item;
    final nikah = route == 'nikah';
    return OutlinedButton(
      onPressed: () => context.go('/admin/$route'),
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.symmetric(vertical: nikah ? 9 : 10, horizontal: 10),
        minimumSize: Size(44, nikah ? 73 : 58),
        backgroundColor: nikah ? const Color(0xFFF9F3E7) : AppColors.white,
        foregroundColor: AppColors.emerald,
        side: BorderSide(
          color: nikah ? AppColors.mintStrong : AppColors.outline,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        children: [
          if (nikah) ...[
            Container(
              width: 52,
              height: 52,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.emerald, AppColors.forest],
                ),
              ),
              child: SvgPicture.asset(
                'assets/brand/nikah-bands.svg',
                excludeFromSemantics: true,
              ),
            ),
            Container(
              width: 1,
              height: 38,
              color: AppColors.mintStrong,
              margin: const EdgeInsets.symmetric(horizontal: 12),
            ),
          ] else ...[
            Icon(icon, size: 22),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: AppText(
              label,
              style: nikah
                  ? Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                    )
                  : const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
            ),
          ),
          const SizedBox(width: 3),
          Icon(Icons.chevron_right, size: nikah ? 20 : 15),
        ],
      ),
    );
  }
}
