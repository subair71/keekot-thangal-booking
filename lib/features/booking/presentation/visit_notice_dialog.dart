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
import '../../../core/widgets/mobile_reference.dart';
import '../../../core/widgets/components.dart' show PageHeading, SurfaceCard;
import '../../../core/widgets/sanctuary_mobile_shell.dart';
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
    final router = GoRouter.of(context);
    final host = Scaffold.maybeOf(context);
    String? destination;
    return navigator
        .push(
          _VisitNoticeSheetRoute(context, navigator, (path) {
            destination = path;
            navigator.pop(false);
          }),
        )
        .then((accepted) {
          if (destination == 'menu') {
            if (host?.mounted == true) host!.openDrawer();
          } else if (navigator.mounted && destination != null) {
            router.go(destination!);
          }
          return accepted;
        });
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

class _VisitNoticeSheetRoute extends ModalBottomSheetRoute<bool> {
  _VisitNoticeSheetRoute(
    BuildContext context,
    NavigatorState navigator,
    ValueChanged<String> onDestination,
  ) : super(
        settings: _noticeRoute,
        capturedThemes: InheritedTheme.capture(
          from: context,
          to: navigator.context,
        ),
        builder: (_) => MobileBookingFrame(
          onDestination: onDestination,
          child: const VisitNoticeDialog(),
        ),
        barrierLabel: tr(context, 'Close visit notice'),
        modalBarrierColor: Colors.transparent,
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(),
        constraints: const BoxConstraints(maxWidth: double.infinity),
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: true,
        showDragHandle: false,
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
      return Material(
        key: const ValueKey('visit-notice-dialog'),
        color: SanctuaryPalette.page,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: const ValueKey('visit-notice-scroll'),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Stack(
                    alignment: Alignment.bottomLeft,
                    children: [
                      Image.asset(
                        AppBrand.mobileHeroImage,
                        width: double.infinity,
                        height: 215,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -.12),
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                SanctuaryDecor.dialogImageScrim,
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppText(
                              'Book a visit',
                              uppercase: true,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            AppText(
                              'Plan your visit',
                              style: Theme.of(context).textTheme.headlineLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SurfaceCard(
                  padding: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 32,
                          height: 4,
                          decoration: BoxDecoration(
                            color: SanctuaryPalette.handle,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const Expanded(
                            child: PageHeading(
                              'Visit notice',
                              eyebrow: 'Before booking',
                            ),
                          ),
                          IconButton(
                            key: const ValueKey('visit-notice-close'),
                            tooltip: tr(context, 'Close visit notice'),
                            onPressed: () => close(false),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const MobileCallout(
                        'Phone booking required',
                        'Visit passes are only for visitors who have already booked by phone.',
                        icon: Icons.phone_outlined,
                      ),
                      const SizedBox(height: 10),
                      const AppText('Choose the time you plan to arrive.'),
                      CheckboxListTile(
                        key: const ValueKey('visit-notice-acknowledge'),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: const AppText('I have already booked by phone.'),
                        value: acknowledged,
                        onChanged: closing
                            ? null
                            : (v) => ref
                                  .read(_acknowledgedProvider.notifier)
                                  .set(v ?? false),
                      ),
                      FilledButton(
                        key: const ValueKey('visit-notice-continue'),
                        onPressed: acknowledged && !closing
                            ? () => close(true)
                            : null,
                        child: const AppText('Select visit time'),
                      ),
                      const SizedBox(height: 6),
                      OutlinedButton(
                        key: const ValueKey('visit-notice-cancel'),
                        onPressed: () => close(false),
                        child: const AppText('Cancel'),
                      ),
                      if (notice != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: AppText(
                            notice.reason,
                            key: const ValueKey('visit-notice-announcement'),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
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
            ModalRoute.of(context) is _VisitNoticeSheetRoute ? 0 : 18,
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
