import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/components.dart';
import '../../../core/utils/visit_clock.dart';
import '../../booking/domain/booking_models.dart';
import '../data/pass_download.dart' deferred as pass_download;

class PassCard extends ConsumerStatefulWidget {
  const PassCard({super.key, required this.booking, this.allowCancel = true});
  final VisitBooking booking;
  final bool allowCancel;
  @override
  ConsumerState<PassCard> createState() => _PassCardState();
}

class _PassCardState extends ConsumerState<PassCard> {
  bool busy = false;
  Future<void> cancel() async {
    final yes = await confirmDialog(
      context,
      'Cancel this visit?',
      'Your places will become available to other visitors.',
      confirmLabel: 'Cancel visit',
    );
    if (!yes || !mounted) return;
    setState(() => busy = true);
    try {
      await ref
          .read(bookingRepositoryProvider)
          .cancel(widget.booking.id, 'Cancelled by visitor');
      if (mounted) {
        ref.invalidate(availabilityProvider(widget.booking.visitDate));
        showMessage(context, 'Your booking has been cancelled.');
      }
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    return SurfaceCard(
      color: AppColors.white,
      borderColor: AppColors.brass,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Emblem(size: 40),
              SizedBox(width: 12),
              Expanded(
                child: AppText(
                  AppBrand.name,
                  style: TextStyle(
                    fontFamily: 'Playfair Display',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.emerald,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.mintStrong,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const AppText(
              'VISITOR PASS',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          AppText(
            'Token number: ${b.tokenLabel}',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(color: AppColors.gold),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, size) {
              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VisitFact(
                    Icons.calendar_today_outlined,
                    VisitClock.dayLabel(b.visitDate),
                  ),
                  VisitFact(Icons.schedule, '${b.timeLabel} · IST'),
                  VisitFact(
                    Icons.person_outline,
                    '${b.visitorName} · ${b.visitors} ${b.visitors == 1 ? 'visitor' : 'visitors'}',
                  ),
                  const AppText(
                    'Visitor Phone Number',
                    style: TextStyle(fontSize: 11),
                  ),
                  VisitFact(Icons.phone_outlined, b.visitorPhoneDisplay),
                  VisitFact(Icons.confirmation_number_outlined, b.reference),
                ],
              );
              final qr = b.upcoming
                  ? Semantics(
                      label: tr(context, 'Private QR pass for entry staff'),
                      image: true,
                      child: QrImageView(
                        data: b.qrToken,
                        size: 126,
                        backgroundColor: AppColors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Colors.black,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Colors.black,
                        ),
                      ),
                    )
                  : const SizedBox();
              return size.maxWidth >= 300 &&
                      MediaQuery.textScalerOf(context).scale(1) <= 1.3
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: details),
                        const SizedBox(width: 8),
                        qr,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        details,
                        if (b.upcoming) Center(child: qr),
                      ],
                    );
            },
          ),
          const SizedBox(height: 12),
          StatusBadge(
            b.status.toUpperCase(),
            danger: b.status == 'cancelled',
            neutral: b.status == 'expired',
          ),
          const SizedBox(height: 16),
          if (b.upcoming) ...[
            const AppText(
              'Show this pass to entry staff',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      setState(() => busy = true);
                      try {
                        await pass_download.loadLibrary();
                        await pass_download.PassDownload.download(b);
                      } catch (e) {
                        if (context.mounted) {
                          showMessage(context, failureMessage(e));
                        }
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              icon: const Icon(Icons.download_outlined),
              label: const AppText('Download pass (PDF)'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () {
                final cleanPhone = b.visitorPhone.replaceAll(
                  RegExp(r'[^\d]'),
                  '',
                );
                final passToken =
                    (b.passViewToken != null && b.passViewToken!.isNotEmpty)
                    ? b.passViewToken!
                    : b.id;
                final passUrl =
                    'https://www.keekkottbungalow.com/#/pass/$passToken';
                final text =
                    'Keekkott Sayyid Attakoya Thangal Maqam\n'
                    'Visit Confirmed: ${b.visitDate} (${b.timeLabel})\n'
                    'Token: ${b.tokenLabel}\n'
                    'Download Pass: $passUrl';
                final waUrl = cleanPhone.isNotEmpty
                    ? 'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(text)}'
                    : 'https://wa.me/?text=${Uri.encodeComponent(text)}';
                launchUrl(
                  Uri.parse(waUrl),
                  mode: LaunchMode.externalApplication,
                );
              },
              icon: const Icon(Icons.share_outlined),
              label: const AppText('Share pass via WhatsApp'),
            ),
          ] else
            const AppText(
              'This pass is no longer valid for entry.',
              textAlign: TextAlign.center,
            ),
          const Divider(height: 28),
          const SizedBox(height: 16),
          if (b.visitorAddress.isNotEmpty) ...[
            const SizedBox(height: 16),
            InfoLine(Icons.location_on_outlined, 'Address', b.visitorAddress),
          ],
          const SizedBox(height: 16),
          InfoLine(
            Icons.support_agent,
            b.khadimName ?? 'Khadim assignment pending',
            switch (b.serviceStatus) {
              'assigned' => 'Assigned',
              'inProgress' => 'In progress',
              'completed' => 'Completed',
              'cancelled' => 'Cancelled',
              _ => 'Unassigned',
            },
          ),
          if (b.bookedByDisplay.isNotEmpty) ...[
            const SizedBox(height: 16),
            InfoLine(Icons.support_agent, 'Booked by', b.bookedByDisplay),
          ],
          if (b.canCancel && widget.allowCancel) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: busy ? null : cancel,
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              icon: const Icon(Icons.cancel_outlined),
              label: const AppText('Cancel booking'),
            ),
          ],
        ],
      ),
    );
  }
}
