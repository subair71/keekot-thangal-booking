import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';

class HomeLanguageButton extends StatelessWidget {
  const HomeLanguageButton({super.key, this.overlay = false});

  final bool overlay;

  @override
  Widget build(BuildContext context) {
    final english = AppLanguage.of(context) == 'en';
    if (!overlay && SanctuaryLayout.mobile(context)) {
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
          fontSize: overlay && english ? 14.3 : 13,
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
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: label,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    icon: Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffd9e1d6)),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
    ),
  );
}
