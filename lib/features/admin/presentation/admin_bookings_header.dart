import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import 'admin_export_button.dart';

/// Booking controls stay on the booking page; navigation lives on the dashboard.
class AdminBookingsHeader extends ConsumerWidget {
  const AdminBookingsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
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
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                onPressed: SanctuaryLayout.mobile(context)
                    ? () => context.push<void>('/admin/bookings?view=export')
                    : () => showMaqamSheet<void>(
                        context: context,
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
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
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
      ],
    );
  }
}
