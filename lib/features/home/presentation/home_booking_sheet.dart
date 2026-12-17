import 'dart:async';

import '../../booking/presentation/booking_passcode_gate.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import '../../booking/presentation/visit_notice_dialog.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/router/deferred_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/booking_sheet.dart';
import '../../booking/presentation/confirmation_page.dart'
    deferred as confirmation;
import '../../booking/domain/booking_models.dart';
import 'quick_booking_card.dart' deferred as quick_booking;
import 'mobile_quick_booking.dart';
import '../../booking/presentation/visit_form_state.dart';

Future<void> loadQuickBookingCard() => quick_booking.loadLibrary();
Future<void> loadConfirmationStep() => confirmation.loadLibrary();

/// Keep the home route and its scroll position beneath the booking controls.
Future<void> showHomeBookingSheet(BuildContext context) {
  final warm = _warmBookingFlow(context);
  return runVisitorBookingEntry(
    context,
    () => _openHomeBookingSheet(context),
  ).whenComplete(() => warm?.close());
}

/// Starts the slow parts of booking while the visitor reads the notice:
/// the sheet's code chunks and the first open day's availability, so the
/// time list is usually ready when the sheet appears.
ProviderSubscription<Object?>? _warmBookingFlow(BuildContext context) {
  // Only the web build splits code into separately downloaded chunks.
  if (kIsWeb) {
    for (final load in [loadQuickBookingCard, loadConfirmationStep]) {
      unawaited(load().catchError((Object _) {}));
    }
  }
  final container = ProviderScope.containerOf(context, listen: false);
  final config = container.read(configurationProvider).asData?.value;
  final closed = container.read(closedDaysProvider).asData?.value;
  if (config == null || closed == null || !config.bookingEnabled) return null;
  for (final day in config.dates()) {
    if (closed.contains(day)) continue;
    return container.listen(availabilityProvider(day), (_, _) {});
  }
  return null;
}

Future<void> _openHomeBookingSheet(BuildContext context) async {
  final router = GoRouter.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final mobile = SanctuaryLayout.mobile(context);
  final next = mobile
      ? await showBookingBottomSheet<String>(
          context: context,
          routeSettings: const RouteSettings(name: 'home-booking-sheet'),
          builder: (_) => const BookingPasscodeGate(child: HomeBookingSheet()),
        )
      : await showMaqamSheet<String>(
          context: context,
          useRootNavigator: true,
          showDragHandle: true,
          constraints: const BoxConstraints(maxWidth: 640),
          routeSettings: const RouteSettings(name: 'home-booking-sheet'),
          builder: (_) => const BookingPasscodeGate(child: HomeBookingSheet()),
        );
  if (!navigator.mounted || next == null) return;
  router.go(next);
}

class HomeBookingSheet extends ConsumerStatefulWidget {
  const HomeBookingSheet({super.key});

  @override
  ConsumerState<HomeBookingSheet> createState() => _HomeBookingSheetState();
}

class _HomeBookingSheetState extends ConsumerState<HomeBookingSheet> {
  /// 0: choose date, group and time. 1: confirm details inside the sheet.
  int step = 0;

  @override
  Widget build(BuildContext context) {
    final mobile = SanctuaryLayout.mobile(context);
    final configuration = ref.watch(configurationProvider);
    final booking = DeferredPage(
      loadQuickBookingCard,
      () => AsyncPanel(
        value: mobile && configuration.isLoading
            ? const AsyncLoading<BookingConfiguration>()
            : configuration,
        onRetry: () => ref.invalidate(configurationProvider),
        builder: (config) => quick_booking.QuickBookingCard(
          config: config,
          mobileDesign: mobile,
          showViewAll: false,
          onContinue: () {
            final user = ref.read(authProvider).asData?.value;
            // Sign-in and staff checks still run on the confirmation route.
            final inSheet =
                mobile &&
                user != null &&
                (!user.khadim || user.canBookForVisitor);
            if (inSheet) {
              setState(() => step = 1);
            } else {
              Navigator.of(context).pop('/book/confirmation');
            }
          },
        ),
      ),
    );
    final close = IconButton(
      key: const ValueKey('home-booking-close'),
      tooltip: tr(context, 'Close'),
      onPressed: () => Navigator.pop(context),
      icon: const Icon(Icons.close, size: 17),
    );
    if (mobile) {
      final confirming = step == 1;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BookingSheetHeader(
            title: confirming ? 'Confirm your visit' : 'Choose your visit',
            step: confirming ? 'Step 2 of 2' : 'Step 1 of 2',
            closeKey: const ValueKey('home-booking-close'),
            onClose: () => Navigator.pop(context),
          ),
          BookingSheetSteps(current: step),
          Flexible(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: confirming
                  ? DeferredPage(
                      key: const ValueKey('home-booking-confirm'),
                      loadConfirmationStep,
                      () => confirmation.ConfirmationPage(
                        onChangeTime: () => setState(() => step = 0),
                        onConfirmed: (id) =>
                            Navigator.of(context).pop('/book/success/$id'),
                      ),
                    )
                  : SingleChildScrollView(
                      key: const ValueKey('home-booking-scroll'),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SurfaceCard(padding: 16, child: booking),
                          const SizedBox(height: 4),
                          TextButton.icon(
                            onPressed: () {
                              final current = ref.read(
                                mobileVisitSelectionProvider,
                              );
                              ref.read(visitSelectionProvider.notifier).save((
                                day: current.date,
                                slotId: current.slotId,
                                visitors: current.visitors,
                                period: 'All times',
                              ));
                              Navigator.of(context).pop('/book');
                            },
                            icon: const Icon(
                              Icons.calendar_view_month_outlined,
                              size: 18,
                            ),
                            label: const AppText('View all availability'),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      );
    }
    return FractionallySizedBox(
      heightFactor: usesCupertino(context) ? 1 : .9,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: AppText(
                          'Book a visit',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),
                    close,
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('home-booking-scroll'),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: booking,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeBookingLauncher extends StatelessWidget {
  const HomeBookingLauncher({super.key});

  @override
  Widget build(BuildContext context) => SurfaceCard(
    color: AppColors.cream,
    padding: 20,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          'Plan your visit',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('home-booking-open'),
          onPressed: () => SanctuaryLayout.mobile(context)
              ? showHomeBookingSheet(context)
              : startVisitorBooking(context),
          icon: const Icon(Icons.calendar_month_outlined),
          label: const AppText(
            'Reserve a Visit Slot',
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 8),
        const AppText(
          '100% Free Booking',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    ),
  );
}
