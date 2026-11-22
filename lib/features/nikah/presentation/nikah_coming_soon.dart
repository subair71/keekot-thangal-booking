import '../../../core/widgets/visitor_design.dart';
import '../../home/data/visitor_copy.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';

const nikahComingSoonMessage =
    'The Nikah feature is coming soon. Profile registration and browsing are not available yet.';

Future<void> showNikahComingSoon(BuildContext context) =>
    showAdaptiveDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => MaqamAlertDialog(
        key: const ValueKey('nikah-coming-soon-dialog'),
        backgroundColor: AppColors.ivory,
        icon: const Icon(
          Icons.hourglass_top_rounded,
          color: AppColors.goldText,
        ),
        title: const AppText('Coming soon'),
        content: const AppText(nikahComingSoonMessage),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const AppText('Got it'),
          ),
        ],
      ),
    );

class NikahComingSoonPage extends StatelessWidget {
  const NikahComingSoonPage({super.key});

  @override
  Widget build(BuildContext context) => SanctuaryLayout.mobile(context)
      ? PageContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: VisitorInk.panel(
                  gradient: VisitorInk.gradient,
                  border: VisitorInk.gold,
                  radius: 24,
                ),
                child: Column(
                  spacing: 12,
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: VisitorInk.deep,
                      child: NikahRings(size: 32, color: VisitorInk.gold),
                    ),
                    const VisitorPill(
                      'Coming soon',
                      background: VisitorInk.gold,
                      foreground: VisitorInk.deep,
                    ),
                    AppText(
                      'Nikah',
                      style: VisitorInk.title(24, VisitorInk.lightGold),
                    ),
                    AppText(
                      nikahComingSoonMessage,
                      textAlign: TextAlign.center,
                      style: VisitorInk.body(12, VisitorInk.canvas),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: VisitorInk.panel(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    AppText(
                      VisitorCopy.nikahTagline,
                      style: VisitorInk.body(
                        12,
                        VisitorInk.green,
                        FontWeight.w700,
                      ),
                    ),
                    for (final label in VisitorCopy.highlights)
                      Text(
                        '✓ ${tr(context, label)}',
                        style: VisitorInk.body(12),
                      ),
                  ],
                ),
              ),
              VisitorButton('Return home', () => context.go('/')),
            ],
          ),
        )
      : PageContainer(
          width: 720,
          child: SurfaceCard(
            color: AppColors.ivory,
            padding: 32,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppColors.goldText,
                  size: 40,
                ),
                const SizedBox(height: 24),
                AppText(
                  'Nikah',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                AppText(
                  'Coming soon',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 16),
                const AppText(nikahComingSoonMessage),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: const AppText('Return home'),
                ),
              ],
            ),
          ),
        );
}
