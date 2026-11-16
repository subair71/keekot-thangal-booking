import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';

/// Opens the same route as the Nikah bottom-navigation destination.
class NikahHomeTile extends StatelessWidget {
  const NikahHomeTile({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Material(
      color: AppColors.ivory,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: const ValueKey('nikah-home-tile'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 12,
        leading: const Icon(
          Icons.favorite_border_rounded,
          color: AppColors.primary,
        ),
        title: const AppText(
          'Nikah',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.muted,
          size: 18,
        ),
        onTap: () => context.go('/nikah'),
      ),
    ),
  );
}
