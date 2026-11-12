import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_theme.dart';
import '../localization/app_language.dart';
import 'components.dart';

/// Shared artwork treatment for the visitor pages in the design review.
class PageHero extends StatelessWidget {
  const PageHero(this.title, {super.key, this.subtitle, this.eyebrow});
  final String title;
  final String? subtitle, eyebrow;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 24),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
    child: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/brand/maqam-hero.png',
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            excludeFromSemantics: true,
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.forest,
                  AppColors.forest.withValues(alpha: .92),
                  AppColors.forest.withValues(alpha: .12),
                ],
                stops: const [0, .48, 1],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.all(SanctuaryLayout.mobile(context) ? 22 : 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null) ...[
                  AppText(
                    eyebrow!,
                    style: const TextStyle(
                      color: AppColors.mintStrong,
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Semantics(
                  header: true,
                  child: AppText(
                    title,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: AppColors.ivory,
                      fontSize: SanctuaryLayout.mobile(context) ? 28 : 36,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 10),
                  AppText(
                    subtitle!,
                    style: const TextStyle(
                      color: AppColors.ivory,
                      fontSize: 16,
                      height: 1.55,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// The form remains mounted when the viewport changes size.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.staff = false,
  });
  final String title, subtitle;
  final Widget child;
  final bool staff;

  @override
  Widget build(BuildContext context) => PageContainer(
    width: 1120,
    child: LayoutBuilder(
      builder: (context, size) {
        final wide = size.maxWidth >= 800;
        final form = Padding(
          padding: EdgeInsets.all(wide ? 36 : 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeading(title, subtitle: subtitle),
              child,
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const AppText('Back to home'),
              ),
            ],
          ),
        );
        final art = Container(
          constraints: BoxConstraints(minHeight: wide ? 530 : 140),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/brand/maqam-hero.png',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.forest,
                        AppColors.forest.withValues(alpha: .18),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(wide ? 36 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (wide) ...[
                      const Emblem(size: 52),
                      const SizedBox(height: 32),
                    ],
                    AppText(
                      staff ? title : 'A peaceful place.\nA heartfelt visit.',
                      style: TextStyle(
                        fontFamily: 'Playfair Display',
                        color: AppColors.ivory,
                        fontSize: wide ? 40 : 27,
                        height: 1.2,
                      ),
                    ),
                    if (wide) ...[
                      const SizedBox(height: 20),
                      AppText(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.ivory,
                          fontSize: 16,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
        return wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: art),
                  Expanded(child: form),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [art, const SizedBox(height: 28), form],
              );
      },
    ),
  );
}

class NoticePanel extends StatelessWidget {
  const NoticePanel({
    super.key,
    required this.child,
    this.icon = Icons.info_outline,
    this.warning = false,
  });
  final Widget child;
  final IconData icon;
  final bool warning;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: warning ? AppColors.mintStrong : AppColors.mint,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 21,
          color: warning ? AppColors.goldText : AppColors.emerald,
        ),
        const SizedBox(width: 12),
        Expanded(child: child),
      ],
    ),
  );
}

class AccessStatePage extends StatelessWidget {
  const AccessStatePage({super.key, this.missing = false});
  final bool missing;
  @override
  Widget build(BuildContext context) => PageContainer(
    width: 1000,
    child: Padding(
      padding: EdgeInsets.symmetric(
        vertical: SanctuaryLayout.mobile(context) ? 32 : 88,
      ),
      child: SurfaceCard(
        padding: SanctuaryLayout.mobile(context) ? 24 : 64,
        borderColor: AppColors.gold,
        child: Column(
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: AppColors.mint,
              child: Icon(
                missing ? Icons.travel_explore : Icons.lock_outline,
                size: 32,
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(height: 24),
            AppText(
              missing
                  ? 'This page could not be found'
                  : 'Staff access is required',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 12),
            AppText(
              missing
                  ? 'The link may have changed.'
                  : 'Use an authorized staff account to continue.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: () => context.go('/'),
                  icon: const Icon(Icons.home_outlined),
                  label: const AppText('Back to home'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      context.go(missing ? '/information' : '/login'),
                  icon: Icon(missing ? Icons.menu_book_outlined : Icons.login),
                  label: AppText(missing ? 'Visitor guide' : 'Sign in'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
