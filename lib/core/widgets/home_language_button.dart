import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';
import 'premium.dart';

class HomeLanguageButton extends StatelessWidget {
  const HomeLanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final english = AppLanguage.of(context) == 'en';
    if (SanctuaryLayout.mobile(context)) {
      return MobileHeaderButton(
        key: const ValueKey('home-language-button'),
        label: english ? 'മലയാളം' : 'English',
        icon: Icons.translate,
        onPressed: () => AppLanguage.select(context, english ? 'ml' : 'en'),
      );
    }
    return TextButton(
      key: const ValueKey('home-language-button'),
      onPressed: () => AppLanguage.select(context, english ? 'ml' : 'en'),
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: HomeColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Text(
        english ? 'മലയാളം' : 'English',
        semanticsLabel: english
            ? 'മലയാളത്തിലേക്ക് മാറ്റുക'
            : 'Switch to English',
        style: TextStyle(
          fontFamily: english ? AppFonts.malayalam : AppFonts.body,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class MobileHeaderButton extends StatelessWidget {
  const MobileHeaderButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    final dark = PremiumOnDark.of(context);
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      icon: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: dark ? Colors.black.withValues(alpha: .18) : Colors.white,
          border: Border.all(
            color: dark
                ? SanctuaryPalette.accentTint.withValues(alpha: .45)
                : SanctuaryPalette.hairline,
          ),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 17,
          color: dark
              ? SanctuaryPalette.accentTint
              : Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
