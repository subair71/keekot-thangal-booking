import 'package:flutter/cupertino.dart' show showCupertinoModalPopup;
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/adaptive_presentation.dart';
import '../../booking/domain/booking_models.dart';
import '../../visitor_information/presentation/information_page.dart';

class PassQrCode extends StatelessWidget {
  const PassQrCode(this.token, {super.key, required this.size});
  final String token;
  final double size;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: tr(context, 'Private QR pass for entry staff'),
      image: true,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.all(12),
        child: QrImageView(
          data: token,
          size: size,
          backgroundColor: Colors.white,
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: Colors.black,
          ),
          dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: Colors.black,
          ),
        ),
      ),
    ),
  );
}

class PassWallet extends StatelessWidget {
  const PassWallet(this.booking, {super.key});
  final VisitBooking booking;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CustomPaint(
        painter: const _TicketPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 4,
                children: const [
                  AppText(
                    'My Pass',
                    style: TextStyle(color: MaqamColors.warm, fontSize: 13),
                  ),
                  AppText(
                    'Digital Pass',
                    style: TextStyle(color: MaqamColors.warm, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              PassQrCode(booking.qrToken, size: 140),
              const SizedBox(height: 18),
              const AppText(
                'Visitor details',
                style: TextStyle(color: MaqamColors.sage, fontSize: 12),
              ),
              Text(
                booking.visitorName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              AppText(
                'Token number: ${booking.tokenLabel}',
                style: const TextStyle(color: MaqamColors.ivory, fontSize: 14),
              ),
              const AppText(
                'For your scheduled visit time',
                style: TextStyle(color: MaqamColors.sage, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
      CustomPaint(
        painter: const _TicketPainter(footer: true),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: AppText(
            'Show this pass to entry staff',
            textAlign: TextAlign.center,
            style: TextStyle(color: MaqamColors.warm, fontSize: 14),
          ),
        ),
      ),
    ],
  );
}

/// Paint each side of the perforation around its own content so the stub can
/// grow when the translated instruction wraps or the visitor enlarges text.
class _TicketPainter extends CustomPainter {
  const _TicketPainter({this.footer = false});
  final bool footer;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 2.0, notch = 7.0, radius = 18.0;
    final right = size.width - 2, mid = size.width / 2, bottom = size.height;
    final edge = Path();
    if (footer) {
      edge.moveTo(left + notch, 0);
      edge.quadraticBezierTo(left + notch, notch, left, notch);
      edge.lineTo(left, bottom - radius);
      edge.quadraticBezierTo(left, bottom - 2, left + radius, bottom - 2);
      edge.lineTo(right - radius, bottom - 2);
      edge.quadraticBezierTo(right, bottom - 2, right, bottom - radius);
      edge.lineTo(right, notch);
      edge.quadraticBezierTo(right - notch, notch, right - notch, 0);
    } else {
      edge.moveTo(left + notch, bottom);
      edge.quadraticBezierTo(
        left + notch,
        bottom - notch,
        left,
        bottom - notch,
      );
      edge.lineTo(left, radius);
      edge.quadraticBezierTo(left, 2, left + radius, 2);
      edge.lineTo(mid - 24, 2);
      edge.cubicTo(mid - 15, 23, mid + 15, 23, mid + 24, 2);
      edge.lineTo(right - radius, 2);
      edge.quadraticBezierTo(right, 2, right, radius);
      edge.lineTo(right, bottom - notch);
      edge.quadraticBezierTo(
        right - notch,
        bottom - notch,
        right - notch,
        bottom,
      );
    }
    canvas.drawPath(
      edge,
      Paint()
        ..shader = const LinearGradient(
          colors: [MaqamColors.forest, MaqamColors.deep],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      edge,
      Paint()
        ..color = MaqamColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    if (footer) {
      final dash = Paint()..color = MaqamColors.sage.withValues(alpha: .4);
      for (double x = 14; x < right - 14; x += 8) {
        canvas.drawLine(Offset(x, 0), Offset(x + 3, 0), dash);
      }
    }
  }

  @override
  bool shouldRepaint(_TicketPainter oldDelegate) =>
      oldDelegate.footer != footer;
}

class PassGuideButton extends StatelessWidget {
  const PassGuideButton({super.key});
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.checklist_outlined),
    label: const AppText('Before you set out'),
    onPressed: () {
      final height = MediaQuery.sizeOf(context).height;
      final needsMoreRoom =
          height < 600 || MediaQuery.textScalerOf(context).scale(14) > 20;
      final constraints = BoxConstraints(
        maxHeight: height * (needsMoreRoom ? .65 : .37),
      );
      if (usesCupertino(context)) {
        showCupertinoModalPopup<void>(
          context: context,
          useRootNavigator: true,
          semanticsDismissible: true,
          builder: (_) => Material(
            color: MaqamColors.ivory,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: constraints,
              child: const _PassGuideSheet(),
            ),
          ),
        );
      } else {
        showMaqamSheet<void>(
          context: context,
          useRootNavigator: true,
          constraints: constraints,
          builder: (_) => const _PassGuideSheet(),
        );
      }
    },
  );
}

class _PassGuideSheet extends StatelessWidget {
  const _PassGuideSheet();
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: MaqamColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: AppText(
                  'Before you set out',
                  style: TextStyle(
                    color: MaqamColors.deep,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: tr(context, 'Close'),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const GuidelinesCard(embedded: true),
        ],
      ),
    ),
  );
}
