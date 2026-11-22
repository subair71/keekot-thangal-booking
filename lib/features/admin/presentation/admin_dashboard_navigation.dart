import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
    final items = [
      ('nikah', 'Nikah management', Icons.favorite_border),
      ('bookings', 'Bookings', Icons.calendar_month_outlined),
      ('slots', 'Slots & closures', Icons.event_busy_outlined),
      ('gate', 'Scan visitor pass', Icons.qr_code_scanner),
      ('notices', 'Important visit notice', Icons.campaign_outlined),
      ('khadims', 'Khadim accounts', Icons.group_outlined),
      ('assignments', 'Khadim Assignments', Icons.assignment_ind_outlined),
      ('availability', 'Khadim availability', Icons.event_available_outlined),
      ('settings', 'Settings', Icons.settings_outlined),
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
