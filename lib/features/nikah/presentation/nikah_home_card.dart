import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../application/nikah_launch.dart';
import 'nikah_coming_soon.dart';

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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.ivory,
              border: Border.all(color: AppColors.gold),
              borderRadius: BorderRadius.circular(20),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 760;
                final actions = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, c) {
                        final stack =
                            c.maxWidth < 430 ||
                            MediaQuery.textScalerOf(context).scale(1) > 1.3;
                        final register = FilledButton(
                          key: const ValueKey('nikah-register'),
                          onPressed: () => open('/nikah/register'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(48, 50),
                          ),
                          child: const AppText(
                            'Register Profile',
                            textAlign: TextAlign.center,
                          ),
                        );
                        final browse = OutlinedButton(
                          key: const ValueKey('nikah-browse'),
                          onPressed: () => open('/nikah'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 50),
                            side: const BorderSide(color: AppColors.emerald),
                          ),
                          child: const AppText(
                            'Browse Profiles',
                            textAlign: TextAlign.center,
                          ),
                        );
                        return stack
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  register,
                                  const SizedBox(height: 10),
                                  browse,
                                ],
                              )
                            : Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [register, browse],
                              );
                      },
                    ),
                    const SizedBox(height: 12),
                    AppText(
                      launched
                          ? 'Profiles appear after admin approval.'
                          : 'Registration will open soon.',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                );
                final introduction = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: AppText(
                        launched ? 'Nikah' : 'Coming soon',
                        style: const TextStyle(
                          color: AppColors.ivory,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppText(
                      'Nikah / നിക്കാഹ്',
                      style: TextStyle(
                        fontFamily: 'Playfair Display',
                        fontFamilyFallback: const ['Noto Sans Malayalam'],
                        fontSize: wide ? 40 : 28,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                        color: AppColors.emerald,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const AppText(
                      'A meaningful beginning.',
                      style: TextStyle(
                        fontFamily: 'Playfair Display',
                        fontSize: 23,
                        fontStyle: FontStyle.italic,
                        color: AppColors.goldText,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const AppText(
                      'A new way to explore introductions with privacy and consent.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.ink,
                      ),
                    ),
                    if (wide) ...[const SizedBox(height: 22), actions],
                  ],
                );
                return Padding(
                  padding: EdgeInsets.all(wide ? 32 : 20),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(flex: 6, child: introduction),
                            const SizedBox(width: 24),
                            const Expanded(
                              flex: 4,
                              child: NikahIntroductionArt(),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            introduction,
                            const SizedBox(height: 10),
                            const SizedBox(
                              height: 160,
                              child: NikahIntroductionArt(),
                            ),
                            const SizedBox(height: 10),
                            actions,
                          ],
                        ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 28,
            runSpacing: 16,
            children: [
              _PrivacyNote(Icons.fact_check_outlined, 'Admin review'),
              _PrivacyNote(Icons.lock_outline, 'Private contact details'),
              _PrivacyNote(Icons.tune, 'You control sharing'),
            ],
          ),
        ],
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
      canvas.drawRRect(card, Paint()..color = const Color(0xFFF7F2E4));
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
