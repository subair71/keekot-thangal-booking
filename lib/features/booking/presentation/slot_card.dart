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
    final mobile = SanctuaryLayout.mobile(context);
    final ink = Theme.of(context).colorScheme.primary;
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
          padding: EdgeInsets.all(mobile ? 5 : 9),
          backgroundColor: selected
              ? (mobile ? ink : AppColors.emerald)
              : enabled
              ? AppColors.ivory
              : AppColors.disabled,
          foregroundColor: selected ? AppColors.ivory : AppColors.primary,
          side: BorderSide(
            color: selected ? AppColors.brass : AppColors.outline,
          ),
        ),
        child: Column(
          crossAxisAlignment: mobile
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            if (mobile)
              AppText(
                VisitClock.timeLabel(slot.startTime),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: AppText(
                      VisitClock.timeLabel(slot.startTime),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Icons.check_circle,
                      size: 16,
                      color: AppColors.mintStrong,
                    ),
                ],
              ),
            const SizedBox(height: 4),
            AppText(
              label,
              textAlign: mobile ? TextAlign.center : null,
              style: TextStyle(
                fontSize: 10,
                color: selected
                    ? AppColors.mintStrong
                    : limited
                    ? AppColors.limitedText
                    : enabled
                    ? AppColors.available
                    : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
