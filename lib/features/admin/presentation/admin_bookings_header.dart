import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import 'admin_export_button.dart';

/// Booking-page controls only; destinations keep their existing permission gates.
class AdminBookingsHeader extends ConsumerWidget {
  const AdminBookingsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    final items =
        [
              ('dashboard', 'Overview', Icons.home_outlined),
              ('bookings', 'Bookings', Icons.calendar_month_outlined),
              ('slots', 'Slots & closures', Icons.event_busy_outlined),
              ('gate', 'Scan visitor pass', Icons.qr_code_scanner),
              if (user?.admin == true)
                ('notices', 'Important visit notice', Icons.campaign_outlined),
              if (user?.admin == true) ...[
                ('khadims', 'Khadim accounts', Icons.group_outlined),
                (
                  'assignments',
                  'Khadim Assignments',
                  Icons.assignment_ind_outlined,
                ),
                (
                  'availability',
                  'Khadim availability',
                  Icons.event_available_outlined,
                ),
              ],
              ('settings', 'Settings', Icons.settings_outlined),
            ]
            .where(
              (item) =>
                  ['khadims', 'assignments', 'availability'].contains(item.$1)
                  ? user?.admin == true
                  : user?.can(item.$1) == true,
            )
            .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppText(
                    'Administration',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.goldText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  AppText(
                    'Bookings',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ],
              ),
            ),
            if (user?.can('bookings') == true)
              FilledButton.icon(
                key: const ValueKey('booking-export'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (context) => Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: IconButton(
                              tooltip: tr(context, 'Close'),
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                          const AdminExportButton(),
                        ],
                      ),
                    ),
                  ),
                ),
                icon: const Icon(Icons.file_download_outlined, size: 18),
                label: const AppText('Export'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (user?.staff == true)
          SurfaceCard(
            padding: 0,
            color: AppColors.white,
            child: ExpansionTile(
              key: const PageStorageKey('booking-administration-menu'),
              initiallyExpanded: true,
              shape: const Border(),
              collapsedShape: const Border(),
              tilePadding: const EdgeInsets.symmetric(horizontal: 12),
              leading: const Icon(Icons.layers_outlined, size: 22),
              title: const AppText(
                'Administration',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.emerald,
                ),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns =
                        constraints.maxWidth < 280 ||
                            MediaQuery.textScalerOf(context).scale(1) > 1.3 ||
                            AppLanguage.of(context) == 'ml'
                        ? 1
                        : 2;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final item in items)
                          SizedBox(
                            width: item.$1 == 'notices'
                                ? constraints.maxWidth
                                : (constraints.maxWidth - 8 * (columns - 1)) /
                                      columns,
                            child: Semantics(
                              selected: item.$1 == 'bookings',
                              child: OutlinedButton(
                                key: ValueKey('admin-destination-${item.$1}'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(44, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 10,
                                  ),
                                  backgroundColor: item.$1 == 'bookings'
                                      ? AppColors.emerald
                                      : AppColors.white,
                                  foregroundColor: item.$1 == 'bookings'
                                      ? AppColors.white
                                      : AppColors.emerald,
                                ),
                                onPressed: () => context.go(
                                  item.$1 == 'dashboard'
                                      ? '/admin'
                                      : '/admin/${item.$1}',
                                ),
                                child: Row(
                                  children: [
                                    Icon(item.$3, size: 18),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: AppText(
                                        item.$2,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}
