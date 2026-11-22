import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme/app_theme.dart';
import '../core/utils/visit_clock.dart';
import '../core/widgets/visitor_design.dart';
import '../features/booking/presentation/mobile_visit_calendar.dart';

@Preview(name: 'Visitor calendar · iPhone 16', size: Size(393, 852))
Widget visitCalendarPreview() {
  final today = VisitClock.now();
  final days = List.generate(
    30,
    (i) =>
        VisitClock.dayKey(DateTime.utc(today.year, today.month, today.day + i)),
  );
  var selected = days.first;
  return MaterialApp(
    theme: buildTheme(),
    home: Scaffold(
      backgroundColor: VisitorInk.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: StatefulBuilder(
            builder: (context, update) => MobileVisitCalendar(
              day: selected,
              dates: days,
              closed: {days[3]},
              onSelect: (day) => update(() => selected = day),
            ),
          ),
        ),
      ),
    ),
  );
}
