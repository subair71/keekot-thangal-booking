import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../../booking/domain/booking_models.dart';

class CancelVisitButton extends ConsumerStatefulWidget {
  const CancelVisitButton({
    super.key,
    required this.booking,
    this.disabled = false,
  });
  final VisitBooking booking;
  final bool disabled;
  @override
  ConsumerState<CancelVisitButton> createState() => _CancelVisitButtonState();
}

class _CancelVisitButtonState extends ConsumerState<CancelVisitButton> {
  bool busy = false;
  Future<void> cancel() async {
    if (busy || !widget.booking.canCancel) return;
    setState(() => busy = true);
    final booking = widget.booking;
    try {
      final yes = await confirmDialog(
        context,
        'Cancel this visit?',
        'Your places will become available to other visitors.',
        confirmLabel: 'Cancel visit',
      );
      if (!yes || !mounted) return;
      await ref
          .read(bookingRepositoryProvider)
          .cancel(booking.id, 'Cancelled by visitor');
      if (mounted) {
        ref.invalidate(availabilityProvider(booking.visitDate));
        showMessage(context, 'Your booking has been cancelled.');
      }
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: busy || widget.disabled ? null : cancel,
    style: TextButton.styleFrom(foregroundColor: AppColors.error),
    icon: const Icon(Icons.cancel_outlined, size: 15),
    label: const AppText('Cancel booking'),
  );
}
