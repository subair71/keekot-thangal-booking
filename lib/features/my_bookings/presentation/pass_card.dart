import 'package:keekot_thangal/core/state/screen_value.dart';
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
  final _busyProvider = screenValue<bool>(false);
  Future<void> cancel() async {
    final yes = await confirmDialog(
      context,
      'Cancel this visit?',
      'Your places will become available to other visitors.',
      confirmLabel: 'Cancel visit',
    );
    if (!yes || !mounted) return;
    ref.read(_busyProvider.notifier).set(true);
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
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(_busyProvider);

    final b = widget.booking;
    final mobile = SanctuaryLayout.mobile(context);
    final downloadButton = FilledButton.icon(
      onPressed: busy
          ? null
          : () async {
              ref.read(_busyProvider.notifier).set(true);
              try {
                await pass_download.loadLibrary();
                await pass_download.PassDownload.download(b);
              } catch (e) {
                if (context.mounted) {
                  showMessage(context, failureMessage(e));
                }
              } finally {
                if (mounted) {
                  ref.read(_busyProvider.notifier).set(false);
                }
              }
            },
      icon: const Icon(Icons.download_outlined),
      label: AppText(mobile ? 'Download PDF' : 'Download pass (PDF)'),
    );
    final shareButton = FilledButton.tonalIcon(
      onPressed: () {
        final cleanPhone = b.visitorPhone.replaceAll(RegExp(r'[^\d]'), '');
        final passToken =
            (b.passViewToken != null && b.passViewToken!.isNotEmpty)
            ? b.passViewToken!
            : b.id;
        final passUrl = 'https://www.keekkottbungalow.com/#/pass/$passToken';
        final text =
            'Keekkott Sayyid Attakoya Thangal Maqam\n'
            'Visit Confirmed: ${b.visitDate} (${b.timeLabel})\n'
            'Token: ${b.tokenLabel}\n'
            'Download Pass: $passUrl';
        final waUrl = cleanPhone.isNotEmpty
            ? 'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(text)}'
            : 'https://wa.me/?text=${Uri.encodeComponent(text)}';
        launchUrl(Uri.parse(waUrl), mode: LaunchMode.externalApplication);
      },
      icon: const Icon(Icons.share_outlined),
      label: AppText(mobile ? 'WhatsApp' : 'Share pass via WhatsApp'),
    );
    return SurfaceCard(
      color: mobile ? Colors.white : AppColors.ivory,
      borderColor: mobile ? AppColors.outline : AppColors.brass,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              StatusBadge(
                b.status.toUpperCase(),
                danger: b.status == 'cancelled',
                neutral: b.status == 'expired',
              ),
              if (!mobile) const Emblem(size: 44),
            ],
          ),
          if (mobile) ...[
            const SizedBox(height: 10),
            AppText(
              VisitClock.dayLabel(b.visitDate),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              '${b.timeLabel} IST · ${b.visitors} ${tr(context, 'visitors')}',
            ),
            const Divider(height: 18),
            for (final item in [
              ('Visitor', b.visitorName),
              ('Visitor Phone Number', b.visitorPhoneDisplay),
              ('Token', b.tokenLabel),
              ('Booking reference', b.reference),
              if (b.bookedByDisplay.isNotEmpty)
                if (b.bookingSource == 'staff')
                  ('Booked by', b.bookedByDisplay),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppText(
                        item.$1,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item.$2,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 16),
          ] else ...[
            const SizedBox(height: 20),
            AppText('Booking reference: ${b.reference}'),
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
            const SizedBox(height: 24),
            const InfoLine(
              Icons.location_on_outlined,
              'Keekkott Sayyid Attakoya Thangal Maqam',
              'Chavakkad, Kerala',
            ),
            const SizedBox(height: 22),
            InfoLine(
              Icons.calendar_today_outlined,
              VisitClock.dayLabel(b.visitDate),
              '${b.timeLabel}\nIndia Standard Time',
            ),
            const SizedBox(height: 22),
            InfoLine(
              Icons.confirmation_number_outlined,
              'Token number: ${b.tokenLabel}',
              'For your scheduled visit time',
            ),
            const SizedBox(height: 22),
            InfoLine(
              Icons.person_outline,
              b.visitorName,
              '${b.visitors} ${b.visitors == 1 ? 'visitor' : 'visitors'}',
            ),
            const SizedBox(height: 22),
            InfoLine(
              Icons.phone_outlined,
              'Visitor Phone Number',
              b.visitorPhoneDisplay,
            ),
            if (b.bookedByDisplay.isNotEmpty) ...[
              const SizedBox(height: 22),
              InfoLine(Icons.support_agent, 'Booked by', b.bookedByDisplay),
            ],
            const SizedBox(height: 28),
            const Divider(),
            const SizedBox(height: 24),
          ],
          if (b.upcoming) ...[
            Center(
              child: Semantics(
                label: tr(context, 'Private QR pass for entry staff'),
                image: true,
                child: Container(
                  color: AppColors.white,
                  padding: const EdgeInsets.all(12),
                  child: QrImageView(
                    data: b.qrToken,
                    size: mobile
                        ? 150
                        : (MediaQuery.sizeOf(context).width - 110)
                              .clamp(120, 210)
                              .toDouble(),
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
                ),
              ),
            ),
            const SizedBox(height: 14),
            const AppText(
              'Show this pass to entry staff',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, c) {
                final actions = [downloadButton, shareButton];
                if (mobile &&
                    c.maxWidth > MediaQuery.textScalerOf(context).scale(225)) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: actions.first),
                      const SizedBox(width: 8),
                      Expanded(child: actions.last),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    actions.first,
                    const SizedBox(height: 12),
                    actions.last,
                  ],
                );
              },
            ),
          ] else
            const AppText(
              'This pass is no longer valid for entry.',
              textAlign: TextAlign.center,
            ),
          if (b.canCancel && widget.allowCancel) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: busy ? null : cancel,
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              icon: const Icon(Icons.cancel_outlined),
              label: const AppText('Cancel booking'),
            ),
          ],
          if (mobile)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: InfoLine(
                Icons.support_agent,
                b.khadimName ?? 'Khadim assignment pending',
                b.serviceStatus,
              ),
            ),
        ],
      ),
    );
  }
}
