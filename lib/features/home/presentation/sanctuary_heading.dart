import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';

class SanctuaryHeading extends StatelessWidget {
  const SanctuaryHeading(
    this.eyebrow,
    this.title,
    this.subtitle, {
    super.key,
    this.dark = false,
    this.center = false,
    this.showSubtitleInEnglish = false,
  });
  final String eyebrow, title, subtitle;
  final bool dark, center, showSubtitleInEnglish;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      AppText(
        eyebrow,
        textAlign: center ? TextAlign.center : null,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
          color: dark ? AppColors.mintStrong : AppColors.secondary,
        ),
      ),
      const SizedBox(height: 4),
      Semantics(
        header: true,
        child: AppText(
          title,
          textAlign: center ? TextAlign.center : null,
          style: TextStyle(
            fontFamily: SanctuaryLayout.mobile(context)
                ? Theme.of(context).textTheme.headlineMedium?.fontFamily
                : 'Playfair Display',
            fontSize: 26,
            height: 1.3,
            color: dark ? AppColors.ivory : AppColors.primary,
          ),
        ),
      ),
      if (subtitle.isNotEmpty &&
          (showSubtitleInEnglish || AppLanguage.of(context) == 'ml'))
        AppText(
          subtitle,
          textAlign: center ? TextAlign.center : null,
          style: TextStyle(
            fontFamily: AppLanguage.of(context) == 'ml'
                ? 'Noto Sans Malayalam'
                : 'Plus Jakarta Sans',
            fontSize: 12,
            height: 1.65,
            color: dark ? AppColors.mintStrong : AppColors.muted,
          ),
        ),
    ],
  );
}
