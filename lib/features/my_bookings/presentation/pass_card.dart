import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/components.dart';
import '../../../core/utils/visit_clock.dart';
import '../../booking/domain/booking_models.dart';
import '../data/pass_download.dart' deferred as pass_download;

class PassCard extends ConsumerStatefulWidget {
  const PassCard({
    super.key,
    required this.booking,
    this.allowCancel = true,
    this.view,
  });
  final String? view;
  final VisitBooking booking;
  final bool allowCancel;
  @override
  ConsumerState<PassCard> createState() => _PassCardState();
}

class _PassCardState extends ConsumerState<PassCard> {
  final _busyProvider = screenValue<bool>(false);
  Future<void> cancel({bool confirmed = false}) async {
    if (ref.read(_busyProvider) ||
        !widget.allowCancel ||
        !widget.booking.canCancel) {
      return;
    }
    final yes =
        confirmed ||
        await confirmDialog(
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
        showSuccess(context, 'Your booking has been cancelled.');
      }
    } catch (e) {
      if (mounted) showError(context, failureMessage(e));
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(_busyProvider);

    final b = widget.booking;
    final mobile = SanctuaryLayout.mobile(context);
    Future<void> download() async {
      if (ref.read(_busyProvider)) return;
      ref.read(_busyProvider.notifier).set(true);
      try {
        await pass_download.loadLibrary();
        await pass_download.PassDownload.download(b);
      } catch (e) {
        if (context.mounted) {
          showError(context, failureMessage(e));
        }
      } finally {
        if (mounted) {
          ref.read(_busyProvider.notifier).set(false);
        }
      }
    }

    void openView(String name) {
      final uri = GoRouterState.of(context).uri;
      context.push(
        uri
            .replace(queryParameters: {...uri.queryParameters, 'view': name})
            .toString(),
      );
    }

    void closeView() {
      if (context.canPop()) {
        context.pop();
        return;
      }
      final uri = GoRouterState.of(context).uri;
      context.go(
        uri
            .replace(
              queryParameters: Map<String, String>.of(uri.queryParameters)
                ..remove('view'),
            )
            .toString(),
      );
    }

    final downloadButton = FilledButton.icon(
      onPressed: busy
          ? null
          : (mobile && widget.view != 'print'
                ? () => openView('print')
                : download),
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
            '${AppBrand.name}\n'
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
    if (mobile && widget.view == 'print') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SurfaceCard(
            color: SanctuaryPalette.surfaceMuted,
            child: Center(
              child: Container(
                width: 245,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Emblem(size: 30),
                    ),
                    const SizedBox(height: 6),
                    const AppText(
                      AppBrand.name,
                      uppercase: true,
                      style: TextStyle(
                        fontSize: 9,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    AppText(
                      'Visitor entry pass',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const Divider(),
                    for (final field in b.printableFields)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppText(
                                field.$1,
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                field.$2,
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (b.qrToken.isNotEmpty)
                      Center(
                        child: QrImageView(
                          data: b.qrToken,
                          size: 78,
                          backgroundColor: Colors.white,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: busy ? null : download,
            icon: const Icon(Icons.download_outlined),
            label: const AppText('Download A4 PDF'),
          ),
        ],
      );
    }
    final options =
        mobile && widget.view == 'options' && b.canCancel && widget.allowCancel;
    final heading = Theme.of(context).textTheme.headlineMedium;
    // Premium redesign: the pass opens on deep emerald with gold labels.
    final mobileHeader = Container(
      color: SanctuaryDecor.premiumDeep,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: AppText(
                  'Maqam visitor pass',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SanctuaryPalette.accentTint,
                  ),
                ),
              ),
              StatusBadge(
                b.status,
                danger: b.status == 'cancelled',
                neutral: b.status == 'expired',
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppText(
            VisitClock.dayLabel(b.visitDate),
            style: heading?.copyWith(
              fontFamily: AppFonts.serif,
              fontWeight: FontWeight.w700,
              color: SanctuaryPalette.ivory,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${b.timeLabel} IST · ${b.visitors} ${tr(context, 'visitors')}',
            style: TextStyle(color: Colors.white.withValues(alpha: .86)),
          ),
          if (b.tokenStart != null) ...[
            const SizedBox(height: 12),
            // The token is what the entry desk calls out; keep it large
            // enough to read at arm's length.
            const AppText(
              'Token number',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SanctuaryPalette.accent,
              ),
            ),
            Text(
              b.tokenLabel,
              key: const ValueKey('pass-token-large'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 40,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ],
        ],
      ),
    );
    final details = Padding(
      padding: mobile
          ? const EdgeInsets.fromLTRB(18, 4, 18, 18)
          : EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!mobile)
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
                const Emblem(size: 44),
              ],
            ),
          if (mobile) ...[
            for (final item in [
              ('Visitor', b.visitorName),
              ('Visitor Phone Number', b.visitorPhoneDisplay),
              // Shown large in the header once assigned.
              if (b.tokenStart == null) ('Token', b.tokenLabel),
              ('Booking reference', b.reference),
              if (b.bookedByDisplay.isNotEmpty)
                if (b.staffCreated) ('Booked by', b.bookedByDisplay),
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
              AppBrand.name,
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
          if (!options && b.upcoming) ...[
            Center(
              child: Semantics(
                label: tr(context, 'Private QR pass for entry staff'),
                image: true,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(mobile ? 16 : 0),
                    border: mobile
                        ? Border.all(color: SanctuaryPalette.selected, width: 2)
                        : null,
                  ),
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
          ] else if (!options)
            const AppText(
              'This pass is no longer valid for entry.',
              textAlign: TextAlign.center,
            ),
          if (!options && b.canCancel && widget.allowCancel) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: busy
                  ? null
                  : (mobile ? () => openView('options') : cancel),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              icon: const Icon(Icons.cancel_outlined),
              label: const AppText('Cancel booking'),
            ),
          ],
          if (mobile && !options)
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
    final summary = mobile
        ? Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: AppColors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [mobileHeader, const _Perforation(), details],
            ),
          )
        : SurfaceCard(
            color: AppColors.ivory,
            borderColor: AppColors.brass,
            child: details,
          );
    if (!options) return summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        summary,
        const SizedBox(height: 12),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText(
                'Cancel this visit?',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const AppText(
                'Your places will become available to other visitors.',
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: busy ? null : closeView,
                child: const AppText('Keep my booking'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: busy ? null : () => cancel(confirmed: true),
                style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                child: const AppText('Cancel visit'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Perforation extends StatelessWidget {
  const _Perforation();
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 16,
    child: LayoutBuilder(
      builder: (context, c) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var i = 0; i < (c.maxWidth / 12).floor(); i++)
            Container(width: 6, height: 1.5, color: AppColors.outline),
        ],
      ),
    ),
  );
}
