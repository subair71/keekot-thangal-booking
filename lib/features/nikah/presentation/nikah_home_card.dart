import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../application/nikah_launch.dart';
import 'nikah_coming_soon.dart';
import 'nikah_coming_soon_button.dart';

class NikahHomeCard extends ConsumerWidget {
  const NikahHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final launched = ref.watch(nikahLaunchedProvider);
    void open(String path) {
      if (launched) {
        context.go(path);
      } else {
        showNikahComingSoon(context);
      }
    }

    final mobile = SanctuaryLayout.mobile(context);
    if (mobile) {
      const onCard = Colors.white;
      Widget note(IconData icon, String label) => DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: SanctuaryDecor.nikahGold3),
              const SizedBox(width: 5),
              Flexible(
                child: AppText(
                  label,
                  style: const TextStyle(fontSize: 12, color: onCard),
                ),
              ),
            ],
          ),
        ),
      );
      return Material(
        color: SanctuaryPalette.nikahDeep,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('home-nikah-tile'),
          onTap: () => open('/nikah'),
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [SanctuaryPalette.nikahDeep, SanctuaryPalette.nikah],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: SanctuaryDecor.nikahCardPaper,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SanctuaryDecor.nikahGold2,
                            width: 1.5,
                          ),
                        ),
                        child: SvgPicture.asset(
                          'assets/brand/nikah-bands.svg',
                          width: 32,
                          height: 32,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'Nikah',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: onCard,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            AppText(
                              'Matrimony service',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: onCard.withValues(alpha: .85),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (launched)
                        const Icon(Icons.chevron_right, color: onCard),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      note(Icons.fact_check_outlined, 'Admin review'),
                      note(Icons.lock_outline, 'Private contact details'),
                    ],
                  ),
                  if (!launched) ...[
                    const SizedBox(height: 14),
                    const NikahComingSoonButton(
                      key: ValueKey('nikah-coming-soon'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
    final badge = launched
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: HomeColors.primary,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const AppText(
              'Nikah',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        : const NikahComingSoonButton(key: ValueKey('nikah-coming-soon'));
    final register = DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [HomeColors.emerald, HomeColors.primary],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: FilledButton(
        key: const ValueKey('nikah-register'),
        onPressed: () => open('/nikah/register'),
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          backgroundColor: Colors.transparent,
          minimumSize: const Size(44, 48),
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        child: const AppText(
          'Register Profile',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13),
        ),
      ),
    );
    final browse = OutlinedButton(
      key: const ValueKey('nikah-browse'),
      onPressed: () => open('/nikah'),
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        backgroundColor: Colors.white,
        foregroundColor: HomeColors.primary,
        minimumSize: const Size(44, 48),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      child: const AppText(
        'Browse Profiles',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText(
          'A new way to explore introductions with privacy and consent.',
          style: TextStyle(fontSize: 13),
        ),
        AppText(
          launched
              ? 'Profiles appear after admin approval.'
              : 'Registration will open soon.',
          style: const TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 8),
        const Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            _PrivacyNote(Icons.fact_check_outlined, 'Admin review'),
            _PrivacyNote(Icons.lock_outline, 'Private contact details'),
            _PrivacyNote(Icons.tune, 'You control sharing'),
          ],
        ),
      ],
    );
    final heading = Wrap(
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppText(
          'Nikah / നിക്കാഹ്',
          style: TextStyle(
            fontFamily: AppFonts.display,
            fontSize: mobile ? 19 : 32,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: HomeColors.primary,
          ),
        ),
        badge,
      ],
    );
    const subtitle = AppText(
      'A meaningful beginning.',
      style: TextStyle(
        fontFamily: AppFonts.display,
        fontStyle: FontStyle.italic,
        fontSize: 15,
        color: HomeColors.muted,
      ),
    );
    final actions = LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 285 ||
            MediaQuery.textScalerOf(context).scale(14) > 20) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [register, browse],
          );
        }
        return Row(
          spacing: 8,
          children: [
            Expanded(child: register),
            Expanded(child: browse),
          ],
        );
      },
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: mobile ? 0 : 16),
      child: Material(
        color: mobile ? SanctuaryPalette.surfaceWarm : HomeColors.ivory,
        elevation: mobile ? 3 : 1,
        shadowColor: HomeColors.primary.withValues(alpha: .12),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: HomeColors.gold.withValues(alpha: .4)),
          borderRadius: BorderRadius.circular(mobile ? 28 : 24),
        ),
        child: Padding(
          padding: EdgeInsets.all(mobile ? 14 : 28),
          child: mobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                        listTileTheme: Theme.of(context).listTileTheme.copyWith(
                          minVerticalPadding: 0,
                          horizontalTitleGap: 8,
                        ),
                      ),
                      child: ExpansionTile(
                        key: const PageStorageKey<String>('nikah-home-details'),
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(
                          top: 4,
                          bottom: 8,
                        ),
                        minTileHeight: 44,
                        showTrailingIcon: false,
                        visualDensity: VisualDensity.compact,
                        dense: true,
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: HomeColors.gold.withValues(alpha: .4),
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const NikahIntroductionArt(),
                        ),
                        title: heading,
                        subtitle: const Row(
                          children: [
                            Flexible(child: subtitle),
                            SizedBox(width: 4),
                            Icon(
                              Icons.expand_more,
                              size: 16,
                              color: HomeColors.muted,
                            ),
                          ],
                        ),
                        children: [details],
                      ),
                    ),
                    const SizedBox(height: 6),
                    actions,
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          heading,
                          subtitle,
                          const SizedBox(height: 8),
                          details,
                          const SizedBox(height: 16),
                          actions,
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                    const Expanded(child: NikahIntroductionArt()),
                  ],
                ),
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 22, color: AppColors.emerald),
      const SizedBox(width: 9),
      Flexible(
        child: AppText(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.emerald),
        ),
      ),
    ],
  );
}

/// Decorative blank cards, never real visitors or publicly visible profiles.
class NikahIntroductionArt extends StatelessWidget {
  const NikahIntroductionArt({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 1.35,
      child: CustomPaint(painter: _IntroductionPainter()),
    ),
  );
}

class _IntroductionPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / 360).clamp(0.0, size.height / 260);
    canvas.translate(
      (size.width - 360 * scale) / 2,
      (size.height - 260 * scale) / 2,
    );
    canvas.scale(scale);
    final gold = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final green = Paint()
      ..color = AppColors.secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final arch = Path()
      ..moveTo(40, 224)
      ..lineTo(40, 110)
      ..cubicTo(40, 65, 147, 49, 180, 16)
      ..cubicTo(213, 49, 320, 65, 320, 110)
      ..lineTo(320, 224);
    canvas.drawPath(arch, gold);
    canvas.drawOval(
      const Rect.fromLTWH(30, 224, 300, 18),
      Paint()..color = AppColors.brass.withValues(alpha: .13),
    );
    for (final entry in [(110.0, -.10), (245.0, .10)]) {
      canvas.save();
      canvas.translate(entry.$1, 155);
      canvas.rotate(entry.$2);
      final card = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-57, -70, 114, 145),
        const Radius.circular(12),
      );
      canvas.drawRRect(card, Paint()..color = SanctuaryDecor.nikahCardPaper);
      canvas.drawRRect(card, gold);
      canvas.drawCircle(const Offset(0, -27), 13, green);
      canvas.drawArc(
        const Rect.fromLTWH(-25, -9, 50, 45),
        3.14,
        3.14,
        false,
        green,
      );
      for (var row = 0; row < 2; row++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(-31, 35 + row * 13, row == 0 ? 62 : 44, 5),
            const Radius.circular(2),
          ),
          Paint()..color = AppColors.gold.withValues(alpha: .35),
        );
      }
      canvas.restore();
    }
    canvas.drawCircle(
      const Offset(180, 222),
      26,
      Paint()..color = AppColors.ivory,
    );
    canvas.drawCircle(const Offset(180, 222), 26, gold);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(170, 219, 20, 17),
        const Radius.circular(3),
      ),
      green,
    );
    canvas.drawArc(
      const Rect.fromLTWH(174, 207, 12, 20),
      3.14,
      3.14,
      false,
      green,
    );
    for (final direction in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(direction < 0 ? 27 : 333, 224);
      canvas.scale(direction, 1);
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(17, -42, 1, -84),
        green..strokeWidth = 1,
      );
      for (var i = 0; i < 4; i++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(i.isEven ? 0 : 15, -18.0 - i * 17),
            width: 10,
            height: 19,
          ),
          Paint()..color = AppColors.secondary.withValues(alpha: .32),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _IntroductionPainter oldDelegate) => false;
}
