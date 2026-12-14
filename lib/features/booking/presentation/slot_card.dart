import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/feedback/app_haptics.dart';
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
    final mobile = SanctuaryLayout.mobile(context);
    final label = selected
        ? 'Selected'
        : switch (slot.status) {
            SlotStatus.available =>
              enabled
                  ? limited
                        ? '${slot.remaining} places left'
                        : (mobile ? 'Available' : 'Open')
                  : (mobile
                        ? 'Group too large'
                        : 'Not enough places for this group'),
            SlotStatus.full => mobile ? 'Full' : 'Fully booked',
            SlotStatus.blocked => slot.reason.isEmpty ? 'Closed' : slot.reason,
            SlotStatus.past => 'Expired',
          };
    final ink = Theme.of(context).colorScheme.primary;
    // Redesign (mobile): selected is a mint tile with a heavy emerald border,
    // "few left" carries a gold border, unavailable tiles sit back in grey,
    // so states differ by shape and weight as well as colour.
    const mint = SanctuaryPalette.selected, gold = SanctuaryPalette.accentTint;
    final mobileFill = selected
        ? mint
        : enabled
        ? Colors.white
        : SanctuaryPalette.surfaceMuted;
    final mobileSide = selected
        ? BorderSide(color: ink, width: 2.5)
        : limited
        ? const BorderSide(color: gold, width: 1.5)
        : BorderSide(
            color: enabled ? AppColors.outline : SanctuaryPalette.outline,
          );
    void select() {
      AppHaptics.selection();
      onSelect();
    }

    return Semantics(
      // Keep the full time range available to assistive technology while the
      // visible tile uses the same compact start-time design as the home sheet.
      label: '${tr(context, slot.label)}. ${tr(context, label)}',
      excludeSemantics: true,
      onTap: enabled ? select : null,
      button: true,
      selected: selected,
      enabled: enabled,
      child: OutlinedButton(
        onPressed: enabled ? select : null,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.all(mobile ? 2 : 9),
          // Large, easy targets for older visitors.
          minimumSize: mobile ? const Size(48, 48) : null,
          backgroundColor: mobile
              ? mobileFill
              : selected
              ? AppColors.emerald
              : enabled
              ? AppColors.ivory
              : AppColors.disabled,
          foregroundColor: selected && !mobile
              ? AppColors.ivory
              : AppColors.primary,
          shape: mobile
              ? RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SanctuaryRadius.md),
                )
              : null,
          side: mobile
              ? mobileSide
              : BorderSide(
                  color: selected ? AppColors.brass : AppColors.outline,
                ),
        ),
        child: Column(
          mainAxisSize: mobile ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: mobile
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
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
            SizedBox(height: mobile ? 1 : 4),
            AppText(
              label,
              textAlign: mobile ? TextAlign.center : null,
              style: TextStyle(
                fontSize: 10,
                color: selected
                    ? (mobile ? ink : AppColors.mintStrong)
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
