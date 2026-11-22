import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/visitor_design.dart';

/// The civil Hijri calendar is for display. Availability always uses the IST day key.
({int year, int month, int day}) civilHijri(DateTime date) {
  final days =
      DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).difference(DateTime.utc(1970)).inDays +
      2440588 -
      1948440;
  final year = (30 * days + 10646) ~/ 10631;
  final yearStart = (year - 1) * 354 + (3 + 11 * year) ~/ 30;
  final dayOfYear = days - yearStart;
  final month = (dayOfYear * 2 ~/ 59 + 1).clamp(1, 12);
  return (
    year: year,
    month: month,
    day: dayOfYear - ((month - 1) * 59 + 1) ~/ 2 + 1,
  );
}

class MobileVisitCalendar extends StatefulWidget {
  const MobileVisitCalendar({
    super.key,
    required this.day,
    required this.dates,
    required this.closed,
    required this.onSelect,
  });
  final String day;
  final List<String> dates;
  final Set<String> closed;
  final ValueChanged<String> onSelect;
  @override
  State<MobileVisitCalendar> createState() => _MobileVisitCalendarState();
}

class _MobileVisitCalendarState extends State<MobileVisitCalendar> {
  bool hijri = true;
  late DateTime month;
  DateTime monthOf(String day) {
    final date = DateTime.parse(day);
    return DateTime.utc(date.year, date.month);
  }

  @override
  void initState() {
    super.initState();
    month = monthOf(widget.day);
  }

  @override
  void didUpdateWidget(MobileVisitCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.day != widget.day ||
        month.isBefore(monthOf(widget.dates.first)) ||
        month.isAfter(monthOf(widget.dates.last))) {
      month = monthOf(widget.day);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = VisitClock.now();
    final available = widget.dates.toSet().difference(widget.closed);
    final locale = AppLanguage.of(context);
    final count = DateTime.utc(month.year, month.month + 1, 0).day;
    final selected = DateTime.parse(widget.day);
    final lunar = civilHijri(
      selected.year == month.year && selected.month == month.month
          ? selected
          : month,
    );
    const lunarMonths = [
      'Muharram',
      'Safar',
      'Rabi al-Awwal',
      'Rabi al-Thani',
      'Jumada al-Awwal',
      'Jumada al-Thani',
      'Rajab',
      'Sha’ban',
      'Ramadan',
      'Shawwal',
      'Dhul-Qadah',
      'Dhul-Hijjah',
    ];
    final offset = month.weekday % 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            for (final (offset, label) in const [(0, 'Today'), (1, 'Tomorrow')])
              Expanded(
                child: Builder(
                  builder: (context) {
                    final date = DateTime.utc(
                      today.year,
                      today.month,
                      today.day + offset,
                    );
                    final key = VisitClock.dayKey(date);
                    return OutlinedButton(
                      onPressed: available.contains(key)
                          ? () => widget.onSelect(key)
                          : null,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: widget.day == key
                            ? VisitorInk.green
                            : VisitorInk.card,
                        foregroundColor: widget.day == key
                            ? VisitorInk.lightGold
                            : VisitorInk.green,
                        side: const BorderSide(color: VisitorInk.line),
                      ),
                      child: Text(
                        '${tr(context, label)} · ${DateFormat.MMMd(locale).format(date)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
        Container(
          decoration: VisitorInk.panel(),
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).previousMonthTooltip,
                    onPressed: month.isAfter(monthOf(widget.dates.first))
                        ? () => setState(
                            () => month = DateTime.utc(
                              month.year,
                              month.month - 1,
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.chevron_left, size: 16),
                  ),
                  Expanded(
                    child: Text(
                      [
                        if (hijri)
                          '${tr(context, lunarMonths[lunar.month - 1])} ${lunar.year}',
                        DateFormat.yMMMM(locale).format(month),
                      ].join(' / '),
                      style: VisitorInk.body(
                        12,
                        VisitorInk.ink,
                        FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).nextMonthTooltip,
                    onPressed: month.isBefore(monthOf(widget.dates.last))
                        ? () => setState(
                            () => month = DateTime.utc(
                              month.year,
                              month.month + 1,
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.chevron_right, size: 16),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilterChip(
                  label: const AppText(
                    'Approximate Hijri dates',
                    style: TextStyle(fontSize: 10),
                  ),
                  selected: hijri,
                  onSelected: (value) => setState(() => hijri = value),
                ),
              ),
              Table(
                children: [
                  TableRow(
                    children: [
                      for (final name in MaterialLocalizations.of(
                        context,
                      ).narrowWeekdays)
                        Center(
                          child: Text(
                            name,
                            style: VisitorInk.body(10, VisitorInk.muted),
                          ),
                        ),
                    ],
                  ),
                  for (int week = 0; week < (offset + count + 6) ~/ 7; week++)
                    TableRow(
                      children: [
                        for (int column = 0; column < 7; column++)
                          Builder(
                            builder: (context) {
                              final d = week * 7 + column - offset + 1;
                              if (d < 1 || d > count) {
                                return const SizedBox.shrink();
                              }
                              final date = DateTime.utc(
                                    month.year,
                                    month.month,
                                    d,
                                  ),
                                  key = VisitClock.dayKey(date);
                              final selected = widget.day == key,
                                  enabled = available.contains(key);
                              final islamic = civilHijri(date);
                              final special =
                                  hijri &&
                                  (islamic.day == 10 || islamic.day == 24);
                              return Padding(
                                padding: const EdgeInsets.all(1.5),
                                child: Semantics(
                                  button: true,
                                  selected: selected,
                                  enabled: enabled,
                                  label: DateFormat.yMMMMEEEEd(
                                    locale,
                                  ).format(date),
                                  child: InkWell(
                                    onTap: enabled
                                        ? () => widget.onSelect(key)
                                        : null,
                                    child: AnimatedContainer(
                                      duration: VisitorInk.motion(context, 150),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                      ),
                                      constraints: const BoxConstraints(
                                        minHeight: 36,
                                      ),
                                      decoration: VisitorInk.panel(
                                        color: selected
                                            ? VisitorInk.green
                                            : !enabled
                                            ? VisitorInk.card
                                            : special
                                            ? const Color(0xffeee1c6)
                                            : Colors.white,
                                        border: selected
                                            ? VisitorInk.green
                                            : special && enabled
                                            ? VisitorInk.gold
                                            : VisitorInk.line,
                                        radius: 9,
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            '$d',
                                            style: VisitorInk.body(
                                              12,
                                              selected
                                                  ? Colors.white
                                                  : enabled
                                                  ? VisitorInk.ink
                                                  : VisitorInk.muted,
                                              FontWeight.w700,
                                            ),
                                          ),
                                          if (hijri)
                                            Text(
                                              '${islamic.day}/${islamic.month}',
                                              style: VisitorInk.body(
                                                8,
                                                selected
                                                    ? VisitorInk.lightGold
                                                    : VisitorInk.muted,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
