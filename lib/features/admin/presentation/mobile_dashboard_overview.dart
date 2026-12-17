import 'package:flutter/material.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/mobile_reference.dart';
import '../../../app/theme/sanctuary_tokens.dart';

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
            icon: const Icon(
              Icons.refresh,
              color: SanctuaryPalette.accentTint,
            ),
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
                for (final (id, icon, accent) in _metrics)
                  SizedBox(
                    width: (c.maxWidth - (columns - 1) * 8) / columns,
                    child: SurfaceCard(
                      color: Colors.white,
                      padding: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Premium redesign: round icon and serif figure.
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: .12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icon, size: 17, color: accent),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${values[id] ?? 0}',
                            style: theme.headlineLarge?.copyWith(
                              fontFamily: AppFonts.serif,
                              fontWeight: FontWeight.w500,
                              color: accent,
                            ),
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
        SurfaceCard(
          color: _clay.withValues(alpha: .06),
          borderColor: _clay.withValues(alpha: .25),
          padding: 12,
          child: Row(
            children: [
              const Icon(Icons.event_busy_outlined, size: 18, color: _clay),
              const SizedBox(width: 8),
              Expanded(child: AppText(labels['cancelled']!)),
              Text(
                "${values['cancelled'] ?? 0}",
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _clay,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

const _slate = SanctuaryPalette.admin;
const _emerald = SanctuaryPalette.primary;
const _clay = SanctuaryPalette.danger;
const _metrics = [
  ('bookingsToday', Icons.today_outlined, _slate),
  ('upcoming', Icons.schedule_outlined, _emerald),
  ('availableSlots', Icons.event_available_outlined, SanctuaryPalette.success),
  ('fullSlots', Icons.block_outlined, _clay),
];
