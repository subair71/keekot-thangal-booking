import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/bootstrap/providers.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import 'admin_export_button.dart';

class AdminBookingsHeader extends ConsumerWidget {
  const AdminBookingsHeader({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).asData?.value;
    void download() {
      final panel = Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Builder(
                builder: (c) => Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: tr(c, 'Close'),
                    onPressed: () => Navigator.pop(c),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
              const AdminExportButton(),
            ],
          ),
        ),
      );
      if (MediaQuery.sizeOf(context).width < 768) {
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => panel,
        );
      } else {
        showDialog<void>(
          context: context,
          builder: (_) => Dialog(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: panel,
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeading('Bookings', eyebrow: 'Home / Bookings'),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            if (user?.canBookForVisitor == true)
              FilledButton.icon(
                onPressed: () => context.go('/book'),
                icon: const Icon(Icons.calendar_month_outlined),
                label: const AppText('Book for a visitor'),
              ),
            if (user?.can('bookings') == true)
              OutlinedButton.icon(
                key: const ValueKey('booking-export'),
                onPressed: download,
                icon: const Icon(Icons.file_download_outlined),
                label: const AppText('Download bookings'),
              ),
          ],
        ),
      ],
    );
  }
}
