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
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          minimumSize: const Size(48, 53),
                          foregroundColor: date == day ? Colors.white : ink,
                          backgroundColor: date == day ? ink : Colors.white,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              DateFormat.E(
                                AppLanguage.of(context),
                              ).format(DateTime.parse(date)),
                              style: const TextStyle(fontSize: 9),
                            ),
                            Text(
                              '${DateTime.parse(date).day}',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: SanctuaryPalette.outline),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        const Expanded(
          child: AppText(
            'Visitors',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          tooltip: tr(context, 'Remove one visitor'),
          onPressed: count > 1
              ? () {
                  AppHaptics.selection();
                  onChanged(count - 1);
                }
              : null,
          icon: const Icon(Icons.remove, size: 16),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            '$count',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: tr(context, 'Add one visitor'),
          onPressed: count < maximum
              ? () {
                  AppHaptics.selection();
                  onChanged(count + 1);
                }
              : null,
          icon: const Icon(Icons.add, size: 16),
        ),
      ],
    ),
  );
}
