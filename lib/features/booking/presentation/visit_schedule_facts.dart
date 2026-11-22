import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../domain/booking_models.dart';

class VisitScheduleFacts extends StatelessWidget {
  const VisitScheduleFacts({
    super.key,
    required this.config,
    required this.day,
  });
  final BookingConfiguration config;
  final String day;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          constraints.maxWidth < 260 ||
          MediaQuery.textScalerOf(context).scale(14) > 20;
      final width = stacked
          ? constraints.maxWidth
          : (constraints.maxWidth - 8) / 2;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final fact in [
            ('Visiting hours', config.hoursForDate(day)),
            (
              'Time for your visit',
              '${config.slotDurationMinutes} minutes per slot',
            ),
          ])
            Container(
              width: width,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: MaqamColors.border),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    fact.$1,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.goldText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  AppText(
                    fact.$2,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: MaqamColors.forest,
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
