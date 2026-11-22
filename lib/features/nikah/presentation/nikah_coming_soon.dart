import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';
import 'package:flutter/material.dart';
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
  Widget build(BuildContext context) => PageContainer(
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
          AppText('Nikah', style: Theme.of(context).textTheme.titleMedium),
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
