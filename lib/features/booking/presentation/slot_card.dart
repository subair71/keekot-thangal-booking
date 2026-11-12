import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../domain/booking_models.dart';

class SlotCard extends StatelessWidget {
  const SlotCard({
    super.key,
    required this.slot,
    required this.selected,
    required this.visitors,
    required this.onSelect,
  });
  final VisitSlot slot;
  final bool selected;
  final int visitors;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final enabled = slot.accepts(visitors);
    final limited = enabled && slot.remaining < slot.capacity;
    final label = selected
        ? 'Selected'
        : switch (slot.status) {
            SlotStatus.available =>
              enabled
                  ? limited
                        ? '${slot.remaining} places left'
                        : 'Open'
                  : 'Not enough places for this group',
            SlotStatus.full => 'Fully booked',
            SlotStatus.blocked => slot.reason.isEmpty ? 'Closed' : slot.reason,
            SlotStatus.past => 'Expired',
          };
    return Semantics(
      // Keep the full time range available to assistive technology while the
      // visible tile uses the same compact start-time design as the home sheet.
      label: '${tr(context, slot.label)}. ${tr(context, label)}',
      excludeSemantics: true,
      onTap: enabled ? onSelect : null,
      button: true,
      selected: selected,
      enabled: enabled,
      child: OutlinedButton(
        onPressed: enabled ? onSelect : null,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(9),
          backgroundColor: selected
              ? AppColors.emerald
              : enabled
              ? AppColors.ivory
              : AppColors.disabled,
          foregroundColor: selected ? AppColors.ivory : AppColors.primary,
          side: BorderSide(
            color: selected ? AppColors.brass : AppColors.outline,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final time = AppText(
              c.maxWidth > 250
                  ? slot.label
                  : VisitClock.timeLabel(slot.startTime),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            );
            final status = AppText(
              label,
              style: TextStyle(
                fontSize: 11,
                color: selected
                    ? AppColors.mintStrong
                    : limited
                    ? AppColors.limitedText
                    : enabled
                    ? AppColors.available
                    : AppColors.muted,
              ),
            );
            if (c.maxWidth > 250) {
              return Row(
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: time),
                  const SizedBox(width: 8),
                  Flexible(child: status),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [time, const SizedBox(height: 5), status],
            );
          },
        ),
      ),
    );
  }
}
