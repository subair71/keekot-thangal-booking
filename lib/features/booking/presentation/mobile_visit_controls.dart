import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../app/theme/sanctuary_tokens.dart';

class MobileVisitDays extends StatelessWidget {
  const MobileVisitDays({
    super.key,
    required this.dates,
    required this.day,
    required this.closed,
    required this.onChanged,
  });
  final List<String> dates;
  final Set<String> closed;
  final String day;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final ink = Theme.of(context).colorScheme.primary;
    final start = (dates.indexOf(day) - 1)
        .clamp(0, math.max(0, dates.length - 5))
        .toInt();
    final visible = dates.skip(start).take(5).toList();
    return LayoutBuilder(
      builder: (context, c) {
        final width = math.max(48 * scale, (c.maxWidth - 24) / 5);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final date in visible)
                Padding(
                  padding: EdgeInsets.only(right: date == visible.last ? 0 : 6),
                  child: SizedBox(
                    width: width,
                    child: Semantics(
                      selected: date == day,
                      label: VisitClock.dayLabel(date),
                      child: OutlinedButton(
                        onPressed: closed.contains(date)
                            ? null
                            : () {
                                AppHaptics.selection();
                                onChanged(date);
                              },
                        // Premium redesign: rounded day tiles, the chosen
                        // day in deep emerald with a gold weekday.
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          minimumSize: const Size(48, 68),
                          foregroundColor: date == day
                              ? SanctuaryPalette.ivory
                              : ink,
                          backgroundColor: date == day
                              ? SanctuaryDecor.premiumDeep
                              : Colors.white,
                          side: BorderSide(
                            color: date == day
                                ? SanctuaryDecor.premiumDeep
                                : SanctuaryPalette.hairline,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              SanctuaryRadius.lg,
                            ),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              DateFormat.E(
                                AppLanguage.of(context),
                              ).format(DateTime.parse(date)),
                              style: TextStyle(
                                fontSize: 11,
                                color: date == day
                                    ? SanctuaryPalette.accentTint
                                    : SanctuaryPalette.muted,
                              ),
                            ),
                            Text(
                              '${DateTime.parse(date).day}',
                              style: const TextStyle(
                                fontFamily: AppFonts.serif,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

const _stepShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(SanctuaryRadius.sm)),
);

class MobileVisitorCount extends StatelessWidget {
  const MobileVisitorCount({
    super.key,
    required this.count,
    required this.maximum,
    required this.onChanged,
  });
  final int count, maximum;
  final ValueChanged<int> onChanged;
  @override
  // Premium redesign: a white card with a serif count between a quiet
  // remove button and a deep emerald add button.
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: SanctuaryPalette.hairline),
      borderRadius: BorderRadius.circular(SanctuaryRadius.md),
    ),
    child: Row(
      children: [
        const Expanded(
          child: AppText(
            'Visitors',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.outlined(
          tooltip: tr(context, 'Remove one visitor'),
          style: IconButton.styleFrom(
            side: const BorderSide(color: SanctuaryPalette.hairline),
            shape: _stepShape,
          ),
          onPressed: count > 1
              ? () {
                  AppHaptics.selection();
                  onChanged(count - 1);
                }
              : null,
          icon: const Icon(Icons.remove, size: 18),
        ),
        SizedBox(
          width: 36,
          child: Semantics(
            liveRegion: true,
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppFonts.serif,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: SanctuaryPalette.primary,
              ),
            ),
          ),
        ),
        IconButton.filled(
          tooltip: tr(context, 'Add one visitor'),
          style: IconButton.styleFrom(
            backgroundColor: SanctuaryDecor.premiumDeep,
            foregroundColor: SanctuaryPalette.accentTint,
            shape: _stepShape,
          ),
          onPressed: count < maximum
              ? () {
                  AppHaptics.selection();
                  onChanged(count + 1);
                }
              : null,
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    ),
  );
}
