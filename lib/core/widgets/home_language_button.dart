import 'package:flutter/material.dart';

import '../localization/app_language.dart';

class HomeLanguageButton extends StatelessWidget {
  const HomeLanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final english = AppLanguage.of(context) == 'en';
    return TextButton(
      key: const ValueKey('home-language-button'),
      onPressed: () => AppLanguage.select(context, english ? 'ml' : 'en'),
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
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
