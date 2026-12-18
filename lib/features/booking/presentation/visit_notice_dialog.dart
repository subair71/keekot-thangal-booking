import 'package:keekot_thangal/core/state/screen_value.dart';
import 'dart:async';
import 'booking_passcode_gate.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/adaptive_presentation.dart';
import '../../../core/widgets/booking_sheet.dart';
import '../../home/presentation/home_notice_banner.dart';
import '../../../core/widgets/image_sizing.dart';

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
        staff || await _showVisitNotice(context, navigator) == true;
    if (accepted && context.mounted) {
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(bookingAccessProvider.notifier).clear();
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

const _noticeRoute = RouteSettings(name: 'visitor-booking-notice');

Future<bool?> _showVisitNotice(BuildContext context, NavigatorState navigator) {
  if (MediaQuery.sizeOf(context).width < SanctuaryLayout.mobileBreakpoint) {
    return showBookingBottomSheet<bool>(
      context: context,
      routeSettings: _noticeRoute,
      builder: (_) => const VisitNoticeDialog(),
    );
  }
  return showAdaptiveDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
    routeSettings: _noticeRoute,
    builder: (_) => MaqamDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: const VisitNoticeDialog(),
        ),
      ),
    ),
  );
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
  final _acknowledgedProvider = screenValue<bool>(false);
  bool closing = false;
  void close(bool accepted) {
    if (closing || (accepted && !ref.read(_acknowledgedProvider))) return;
    closing = true;
    Navigator.of(context).pop(accepted);
  }

  @override
  Widget build(BuildContext context) {
    final acknowledged = ref.watch(_acknowledgedProvider);

    final notice = ref.watch(activeHomeNoticeProvider);
    if (SanctuaryLayout.mobile(context)) {
      return _MobileVisitNotice(
        acknowledged: acknowledged,
        closing: closing,
        announcement: notice?.reason,
        onAcknowledge: (v) =>
            ref.read(_acknowledgedProvider.notifier).set(v ?? false),
        onClose: close,
      );
    }
    const bodyStyle = TextStyle(
      fontSize: 16,
      height: 1.45,
      color: AppColors.ink,
    );
    return Material(
      key: const ValueKey('visit-notice-dialog'),
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const ValueKey('visit-notice-scroll'),
          padding: EdgeInsets.fromLTRB(
            18,
            ModalRoute.of(context) is ModalBottomSheetRoute ? 0 : 18,
            18,
            6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      namesRoute: true,
                      header: true,
                      child: const AppText(
                        'Important visit notice',
                        style: TextStyle(
                          fontSize: 23,
                          height: 1.25,
                          letterSpacing: -.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('visit-notice-close'),
                    tooltip: tr(context, 'Close visit notice'),
                    onPressed: () => close(false),
                    icon: const CircleAvatar(
                      radius: 16,
                      backgroundColor: SanctuaryPalette.surfaceMuted,
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: SanctuaryPalette.selected,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _NoticeRow(
                    icon: Icons.phone_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppText(
                          'Phone booking required',
                          style: TextStyle(
                            fontSize: 18,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const AppText(
                          'Visit passes are only for visitors who have already booked by phone.',
                          style: bodyStyle,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const _NoticeRow(
                icon: Icons.access_time_rounded,
                child: AppText(
                  'Choose the time you plan to arrive.',
                  style: bodyStyle,
                ),
              ),
              if (notice != null) ...[
                const SizedBox(height: 16),
                AppText(
                  VisitClock.dayLabel(notice.visitDate),
                  style: bodyStyle.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                AppText(
                  notice.reason,
                  key: const ValueKey('visit-notice-announcement'),
                  style: bodyStyle,
                ),
              ],
              const SizedBox(height: 16),
              const Divider(
                height: 1,
                thickness: 1,
                color: SanctuaryPalette.divider,
              ),
              const SizedBox(height: 4),
              CheckboxListTile(
                key: const ValueKey('visit-notice-acknowledge'),
                value: acknowledged,
                onChanged: closing
                    ? null
                    : (value) => ref
                          .read(_acknowledgedProvider.notifier)
                          .set(value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: HomeColors.emerald,
                checkboxShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                title: const AppText(
                  'I have already booked by phone.',
                  style: bodyStyle,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                key: const ValueKey('visit-notice-continue'),
                onPressed: acknowledged && !closing ? () => close(true) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: HomeColors.emerald,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: SanctuaryPalette.surfaceMuted,
                  disabledForegroundColor: SanctuaryPalette.muted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  minimumSize: const Size(48, 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                child: const Row(
                  children: [
                    SizedBox(width: 22),
                    Expanded(
                      child: AppText(
                        'Select visit time',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward_rounded, size: 22),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                key: const ValueKey('visit-notice-cancel'),
                onPressed: () => close(false),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.muted,
                  minimumSize: const Size(48, 48),
                ),
                child: const AppText(
                  'Cancel',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.icon, required this.child});
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: HomeColors.emerald, size: 26),
      const SizedBox(width: 12),
      Expanded(child: child),
    ],
  );
}

/// Mobile bottom-sheet layout: photo header with the close action on it,
/// a clear title, the phone-booking requirement, and one acknowledgement
/// tile that unlocks the primary action.
class _MobileVisitNotice extends StatelessWidget {
  const _MobileVisitNotice({
    required this.acknowledged,
    required this.closing,
    required this.announcement,
    required this.onAcknowledge,
    required this.onClose,
  });

  final bool acknowledged;
  final bool closing;
  final String? announcement;
  final ValueChanged<bool?> onAcknowledge;
  final void Function(bool accepted) onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const ValueKey('visit-notice-dialog'),
      color: SanctuaryPalette.ivory,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const ValueKey('visit-notice-scroll'),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _hero(context),
              const SizedBox(height: 22),
              Semantics(
                header: true,
                namesRoute: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    AppText(
                      'Before booking',
                      uppercase: true,
                      style: TextStyle(
                        color: SanctuaryPalette.goldText,
                        fontSize: 11,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    AppText(
                      'Visit notice',
                      style: TextStyle(
                        color: SanctuaryPalette.primary,
                        fontSize: 24,
                        height: 1.2,
                        letterSpacing: -.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _requirementCard(),
              const SizedBox(height: 14),
              const _NoticeStep(
                icon: Icons.schedule_rounded,
                text: 'Choose the time you plan to arrive.',
              ),
              if (announcement != null) ...[
                const SizedBox(height: 12),
                _announcement(announcement!),
              ],
              const SizedBox(height: 18),
              _acknowledgeTile(),
              const SizedBox(height: 16),
              FilledButton(
                key: const ValueKey('visit-notice-continue'),
                onPressed: acknowledged && !closing
                    ? () => onClose(true)
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: HomeColors.emerald,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: SanctuaryPalette.surfaceMuted,
                  disabledForegroundColor: SanctuaryPalette.muted,
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(SanctuaryRadius.md + 2),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: AppText(
                        'Select visit time',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                key: const ValueKey('visit-notice-cancel'),
                onPressed: () => onClose(false),
                style: TextButton.styleFrom(
                  foregroundColor: SanctuaryPalette.muted,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const AppText(
                  'Cancel',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(SanctuaryRadius.xl - 4),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 176),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              AppBrand.mobileHeroImage,
              cacheWidth: screenImageCacheWidth(context),
              fit: BoxFit.cover,
              alignment: const Alignment(0, -.12),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, .45, 1],
                  colors: [
                    Colors.black.withValues(alpha: .18),
                    Colors.transparent,
                    SanctuaryPalette.primary.withValues(alpha: .88),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 84, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  'Book a visit',
                  uppercase: true,
                  style: TextStyle(
                    color: SanctuaryPalette.accentLight,
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                AppText(
                  'Plan your visit',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.5,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              key: const ValueKey('visit-notice-close'),
              tooltip: tr(context, 'Close visit notice'),
              onPressed: () => onClose(false),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: .32),
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: .35)),
              ),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _requirementCard() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
      border: Border.all(color: SanctuaryPalette.hairline),
      boxShadow: [
        BoxShadow(
          color: SanctuaryPalette.primary.withValues(alpha: .05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            color: SanctuaryPalette.selected,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.phone_in_talk_rounded,
            color: HomeColors.emerald,
            size: 21,
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                'Phone booking required',
                style: TextStyle(
                  color: SanctuaryPalette.ink,
                  fontSize: 16,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 4),
              AppText(
                'Visit passes are only for visitors who have already booked by phone.',
                style: TextStyle(
                  color: SanctuaryPalette.muted,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _announcement(String text) => Container(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
    decoration: BoxDecoration(
      color: SanctuaryPalette.warningTint,
      borderRadius: BorderRadius.circular(SanctuaryRadius.md),
      border: Border.all(
        color: SanctuaryPalette.warningLine.withValues(alpha: .35),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.campaign_outlined,
          size: 20,
          color: SanctuaryPalette.warningText,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AppText(
            text,
            key: const ValueKey('visit-notice-announcement'),
            style: const TextStyle(
              color: SanctuaryPalette.warningInk,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _acknowledgeTile() => Material(
    color: acknowledged ? SanctuaryPalette.selected : Colors.white,
    animationDuration: const Duration(milliseconds: 180),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SanctuaryRadius.md + 2),
      side: BorderSide(
        color: acknowledged ? HomeColors.emerald : SanctuaryPalette.fieldLine,
        width: acknowledged ? 1.5 : 1,
      ),
    ),
    child: CheckboxListTile(
      key: const ValueKey('visit-notice-acknowledge'),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: const EdgeInsets.only(left: 6, right: 14),
      activeColor: HomeColors.emerald,
      side: const BorderSide(color: SanctuaryPalette.outline, width: 1.5),
      checkboxShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(5),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SanctuaryRadius.md + 2),
      ),
      title: const AppText(
        'I have already booked by phone.',
        style: TextStyle(
          color: SanctuaryPalette.ink,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      value: acknowledged,
      onChanged: closing ? null : onAcknowledge,
    ),
  );
}

class _NoticeStep extends StatelessWidget {
  const _NoticeStep({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 32,
        height: 32,
        decoration: const BoxDecoration(
          color: SanctuaryPalette.sandTint,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 17, color: SanctuaryPalette.goldText),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: AppText(
          text,
          style: const TextStyle(
            color: SanctuaryPalette.ink,
            fontSize: 14.5,
            height: 1.4,
          ),
        ),
      ),
    ],
  );
}
