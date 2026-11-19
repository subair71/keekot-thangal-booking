import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../home/presentation/home_notice_banner.dart';

/// One entry operation per root navigator, including the booking sheet lifetime.
/// No acknowledgement is persisted or sent as evidence of a phone reservation.
final _entriesInProgress = Expando<bool>('visitor-booking-entry');

Future<void> runVisitorBookingEntry(
  BuildContext context,
  FutureOr<void> Function() onAccepted,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  if (_entriesInProgress[navigator] == true) return;
  _entriesInProgress[navigator] = true;
  final previousFocus = FocusManager.instance.primaryFocus;
  try {
    final user = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(authProvider).asData?.value;
    final staff = user?.admin == true || user?.khadim == true;
    final accepted =
        staff ||
        await showDialog<bool>(
              context: context,
              useRootNavigator: true,
              barrierDismissible: true,
              traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
              routeSettings: const RouteSettings(
                name: 'visitor-booking-notice',
              ),
              builder: (_) => const VisitNoticeDialog(),
            ) ==
            true;
    if (accepted && context.mounted) {
      await onAccepted();
      // Keep the guard until route navigation has completed its first frame.
      await WidgetsBinding.instance.endOfFrame;
    } else if (previousFocus?.context != null) {
      previousFocus!.requestFocus();
    }
  } finally {
    _entriesInProgress[navigator] = false;
  }
}

/// Navigation within an existing attempt does not ask for acknowledgement again.
Future<void> startVisitorBooking(BuildContext context) async {
  final router = GoRouter.of(context);
  final path = router.routeInformationProvider.value.uri.path;
  if (path == '/book') return;
  if (path == '/book/confirmation') {
    router.go('/book');
    return;
  }
  await runVisitorBookingEntry(context, () => router.go('/book'));
}

class VisitNoticeDialog extends ConsumerStatefulWidget {
  const VisitNoticeDialog({super.key});

  @override
  ConsumerState<VisitNoticeDialog> createState() => _VisitNoticeDialogState();
}

class _VisitNoticeDialogState extends ConsumerState<VisitNoticeDialog> {
  bool acknowledged = false;
  bool closing = false;
  Timer? expiry;

  @override
  void dispose() {
    expiry?.cancel();
    super.dispose();
  }

  void close(bool accepted) {
    if (closing || (accepted && !acknowledged)) return;
    closing = true;
    Navigator.of(context).pop(accepted);
  }

  @override
  Widget build(BuildContext context) {
    final notice = ref.watch(configurationProvider).asData?.value.homeNotice;
    final now = ref.read(homeNoticeClockProvider)();
    final visible = notice?.visibleAt(now) == true;
    expiry?.cancel();
    if (visible) {
      expiry = Timer(
        Duration(milliseconds: notice!.expiresAt - now.millisecondsSinceEpoch),
        () {
          if (mounted) setState(() {});
        },
      );
    }
    const bodyStyle = TextStyle(
      fontSize: 16,
      height: 1.45,
      color: AppColors.ink,
    );
    return Dialog(
      key: const ValueKey('visit-notice-dialog'),
      backgroundColor: AppColors.ivory,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          key: const ValueKey('visit-notice-scroll'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: VisitColors.notice,
                        child: Icon(
                          Icons.warning_amber_rounded,
                          size: 30,
                          color: Color(0xFF8C571B),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        key: const ValueKey('visit-notice-close'),
                        tooltip: tr(context, 'Close visit notice'),
                        onPressed: () => close(false),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Semantics(
                  namesRoute: true,
                  header: true,
                  child: const AppText(
                    'Important Visit Notice',
                    textAlign: TextAlign.center,
                    style: VisitColors.heading,
                  ),
                ),
                const SizedBox(height: 20),
                const _Instruction(
                  number: '1',
                  child: AppText(
                    'Please select the time you intend to arrive for your visit.',
                    style: bodyStyle,
                  ),
                ),
                const Divider(height: 24, color: VisitColors.border),
                _Instruction(
                  number: '2',
                  child: AppText(
                    'Only visitors who have already booked by phone should obtain a visit pass.',
                    style: bodyStyle.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (visible) ...[
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 8),
                  AppText(
                    VisitClock.dayLabel(notice!.visitDate),
                    style: bodyStyle.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  // Same live admin-managed text and translation fallback
                  // as HomeNoticeCard. Never copy or truncate announcements.
                  AppText(
                    notice.reason,
                    key: const ValueKey('visit-notice-announcement'),
                    style: bodyStyle,
                  ),
                ],
                const SizedBox(height: 16),
                CheckboxListTile(
                  key: const ValueKey('visit-notice-acknowledge'),
                  value: acknowledged,
                  onChanged: closing
                      ? null
                      : (value) =>
                            setState(() => acknowledged = value ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: VisitColors.border),
                  ),
                  tileColor: VisitColors.canvas,
                  activeColor: VisitColors.primary,
                  title: const AppText(
                    'I have already booked by phone.',
                    style: bodyStyle,
                  ),
                ),
                const SizedBox(height: 16),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 12,
                  overflowSpacing: 6,
                  children: [
                    TextButton(
                      key: const ValueKey('visit-notice-cancel'),
                      onPressed: () => close(false),
                      child: const AppText(
                        'Cancel',
                        style: TextStyle(color: VisitColors.primary),
                      ),
                    ),
                    FilledButton.icon(
                      key: const ValueKey('visit-notice-continue'),
                      onPressed: acknowledged && !closing
                          ? () => close(true)
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(130, 48),
                        backgroundColor: VisitColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward),
                      label: const AppText('Continue'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Instruction extends StatelessWidget {
  const _Instruction({required this.number, required this.child});
  final String number;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: CircleAvatar(
            radius: 13,
            backgroundColor: VisitColors.tint,
            child: Text(
              number,
              style: const TextStyle(fontSize: 14, color: VisitColors.ink),
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(child: child),
    ],
  );
}
