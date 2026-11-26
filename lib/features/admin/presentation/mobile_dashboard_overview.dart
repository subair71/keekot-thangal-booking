import 'package:flutter/material.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/mobile_reference.dart';

class MobileDashboardHeading extends StatelessWidget {
  const MobileDashboardHeading({super.key});
  @override
  Widget build(BuildContext context) => PageHeading(
    'Dashboard',
    eyebrow: VisitClock.fullDayLabel(
      VisitClock.today(),
      AppLanguage.of(context),
    ),
  );
}

class MobileDashboardOverview extends StatelessWidget {
  const MobileDashboardOverview({
    super.key,
    required this.labels,
    required this.values,
    required this.onRefresh,
  });
  final Map<String, String> labels;
  final Map<String, int> values;
  final VoidCallback onRefresh;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MobileSummaryCard(
          eyebrow: 'Today at the Maqam',
          title: "${values['visitorsToday'] ?? 0} ${tr(context, 'visitors')}",
          detail: tr(
            context,
            '{count} bookings scheduled for today',
          ).replaceFirst('{count}', "${values['bookingsToday'] ?? 0}"),
          action: IconButton(
            tooltip: tr(context, 'Refresh overview'),
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh, color: Colors.white),
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, c) {
            final columns =
                c.maxWidth < MediaQuery.textScalerOf(context).scale(225)
                ? 1
                : 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in [
                  'bookingsToday',
                  'upcoming',
                  'availableSlots',
                  'fullSlots',
                ])
                  SizedBox(
                    width: (c.maxWidth - (columns - 1) * 8) / columns,
                    child: SurfaceCard(
                      color: scheme.primaryContainer,
                      borderColor: scheme.primaryContainer,
                      padding: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${values[id] ?? 0}',
                            style: theme.headlineLarge,
                          ),
                          AppText(
                            labels[id]!,
                            style: theme.bodySmall?.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: AppText(labels['cancelled']!)),
            Text("${values['cancelled'] ?? 0}"),
          ],
        ),
      ],
    );
  }
}
