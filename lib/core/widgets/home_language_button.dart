import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';

class HomeLanguageButton extends StatelessWidget {
  const HomeLanguageButton({super.key, this.overlay = false});

  final bool overlay;

  @override
  Widget build(BuildContext context) {
    final english = AppLanguage.of(context) == 'en';
    if (SanctuaryLayout.mobile(context)) {
      return IconButton.outlined(
        key: const ValueKey('home-language-button'),
        tooltip: english ? 'മലയാളം' : 'English',
        onPressed: () => AppLanguage.select(context, english ? 'ml' : 'en'),
        icon: const Icon(Icons.translate, size: 19),
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
          minimumSize: const Size(48, 48),
        ),
      );
    }
    return TextButton(
      key: const ValueKey('home-language-button'),
      onPressed: () => AppLanguage.select(context, english ? 'ml' : 'en'),
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: overlay ? HomeColors.ivory : HomeColors.primary,
        backgroundColor: overlay
            ? HomeColors.emerald.withValues(alpha: .65)
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Text(
        english ? 'മലയാളം' : 'English',
        semanticsLabel: english
            ? 'മലയാളത്തിലേക്ക് മാറ്റുക'
            : 'Switch to English',
        style: TextStyle(
          fontFamily: english ? 'Noto Sans Malayalam' : 'Plus Jakarta Sans',
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
