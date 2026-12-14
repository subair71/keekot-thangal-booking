import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../localization/app_language.dart';
import '../services/sharing/booking_share.dart';
import 'components.dart';
import '../../app/theme/sanctuary_tokens.dart';

class BookingShareButton extends ConsumerStatefulWidget {
  const BookingShareButton({super.key, this.compact = false, this.builder});
  final bool compact;
  final Widget Function(VoidCallback? onShare)? builder;

  @override
  ConsumerState<BookingShareButton> createState() => _BookingShareButtonState();
}

class _BookingShareButtonState extends ConsumerState<BookingShareButton> {
  final _busyProvider = screenValue<bool>(false);

  Future<void> share() async {
    if (ref.read(_busyProvider)) return;
    ref.read(_busyProvider.notifier).set(true);
    try {
      final handled = await shareBookingMessage(bookingShareMessage);
      if (handled || !mounted) return;
      await showAdaptiveDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) => MaqamAlertDialog(
          title: const AppText('Share booking link'),
          content: const SingleChildScrollView(
            child: SelectableText(
              bookingShareMessage,
              style: TextStyle(fontFamily: AppFonts.malayalam, height: 1.7),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const AppText('Close'),
            ),
            TextButton.icon(
              icon: const Icon(Icons.copy_outlined),
              label: const AppText('Copy message'),
              onPressed: () async {
                try {
                  await Clipboard.setData(
                    const ClipboardData(text: bookingShareMessage),
                  );
                  if (dialogContext.mounted) {
                    showMessage(dialogContext, 'Message copied');
                    Navigator.pop(dialogContext);
                  }
                } catch (_) {
                  if (dialogContext.mounted) {
                    showMessage(
                      dialogContext,
                      'Select the message to copy it.',
                    );
                  }
                }
              },
            ),
            FilledButton.icon(
              icon: const Icon(Icons.chat_outlined),
              label: const AppText('WhatsApp'),
              onPressed: () async {
                try {
                  final opened = await launchUrl(
                    Uri.https('wa.me', '/', {'text': bookingShareMessage}),
                    mode: LaunchMode.externalApplication,
                  );
                  if (!opened && dialogContext.mounted) {
                    showMessage(
                      dialogContext,
                      'Please copy the message instead.',
                    );
                  }
                } catch (_) {
                  if (dialogContext.mounted) {
                    showMessage(
                      dialogContext,
                      'Please copy the message instead.',
                    );
                  }
                }
              },
            ),
          ],
        ),
      );
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(_busyProvider);
    return widget.builder?.call(busy ? null : share) ??
        (widget.compact
            ? IconButton(
                tooltip: tr(context, 'Share booking link'),
                onPressed: busy ? null : share,
                icon: const Icon(Icons.share_outlined),
              )
            : OutlinedButton.icon(
                onPressed: busy ? null : share,
                icon: const Icon(Icons.share_outlined),
                label: const AppText('Share booking link'),
              ));
  }
}
