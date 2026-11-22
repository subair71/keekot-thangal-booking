import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/visitor_design.dart';
import '../../booking/domain/booking_models.dart';

class MobilePassTicket extends StatelessWidget {
  const MobilePassTicket({super.key, required this.booking});
  final VisitBooking booking;
  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VisitorInk.canvas,
        border: Border.all(color: VisitorInk.gold, width: 3),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          const Center(child: Emblem(size: 48)),
          const AppText(
            'ONLINE ENTRY PASS',
            textAlign: TextAlign.center,
            style: VisitorInk.eyebrow,
          ),
          AppText(
            'Keekkott Sayyid Attakoya Thangal Maqam',
            textAlign: TextAlign.center,
            style: VisitorInk.title(18, VisitorInk.green),
          ),
          Center(
            child: VisitorPill(
              b.status.toUpperCase(),
              background: b.upcoming ? VisitorInk.green : VisitorInk.muted,
              foreground: Colors.white,
            ),
          ),
          const Divider(color: VisitorInk.line),
          for (final row in [
            ('Visitor', b.visitorName),
            ('Date', VisitClock.dayLabel(b.visitDate)),
            ('Time slot', b.timeLabel),
            ('Visitors', '${b.visitors}'),
            ('Token number', b.tokenLabel),
            ('Visitor Phone Number', b.visitorPhoneDisplay),
            if (b.bookedByDisplay.isNotEmpty) ('Booked by', b.bookedByDisplay),
            if (b.khadimName != null) ('Khadim', b.khadimName!),
          ])
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Expanded(
                  child: AppText(
                    row.$1,
                    style: VisitorInk.body(11, VisitorInk.muted),
                  ),
                ),
                Flexible(
                  flex: 2,
                  child: AppText(
                    row.$2,
                    textAlign: TextAlign.right,
                    style: VisitorInk.body(12, VisitorInk.ink, FontWeight.w700),
                  ),
                ),
              ],
            ),
          CustomPaint(
            size: const Size(double.infinity, 18),
            painter: const _TicketSeam(),
          ),
          if (b.upcoming)
            Semantics(
              image: true,
              label: tr(context, 'Private QR pass for entry staff'),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: VisitorInk.panel(color: Colors.white),
                  child: QrImageView(
                    data: b.qrToken,
                    size: 158,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
            ),
          AppText(
            'Booking reference: ${b.reference}',
            textAlign: TextAlign.center,
            style: VisitorInk.body(12, VisitorInk.green, FontWeight.w700),
          ),
          AppText(
            b.upcoming
                ? 'Show this pass to entry staff'
                : 'This pass is no longer valid for entry.',
            textAlign: TextAlign.center,
            style: VisitorInk.body(10.5, VisitorInk.muted),
          ),
        ],
      ),
    );
  }
}

class _TicketSeam extends CustomPainter {
  const _TicketSeam();
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = VisitorInk.gold
      ..strokeWidth = 1.5;
    final y = size.height / 2;
    for (double x = 0; x < size.width; x += 9) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + 5).clamp(0, size.width), y),
        pen,
      );
    }
    for (final x in [-18.0, size.width + 18]) {
      canvas.drawCircle(Offset(x, y), 8, Paint()..color = VisitorInk.deep);
      canvas.drawCircle(Offset(x, y), 8, pen..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(_TicketSeam oldDelegate) => false;
}
