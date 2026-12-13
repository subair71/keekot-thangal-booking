import 'package:keekot_thangal/app/router/mobile_destinations.dart';

import '../../booking/presentation/booking_passcode_gate.dart';

import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import '../../booking/presentation/visit_notice_dialog.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/router/deferred_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../../booking/domain/booking_models.dart';
import 'quick_booking_card.dart' deferred as quick_booking;
import 'mobile_quick_booking.dart';
import '../../booking/presentation/visit_form_state.dart';

Future<void> loadQuickBookingCard() => quick_booking.loadLibrary();

/// Keep the home route and its scroll position beneath the booking controls.
Future<void> showHomeBookingSheet(BuildContext context) =>
    runVisitorBookingEntry(context, () => _openHomeBookingSheet(context));

Future<void> _openHomeBookingSheet(BuildContext context) async {
  final router = GoRouter.of(context);
  if (SanctuaryLayout.mobile(context)) {
    await router.push<void>('/book/quick');
    return;
  }
  final next = await showMaqamSheet<String>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    routeSettings: const RouteSettings(name: 'home-booking-sheet'),
    builder: (_) => const BookingPasscodeGate(child: HomeBookingSheet()),
  );
  if (context.mounted && next != null) router.go(next);
}

class HomeBookingSheet extends ConsumerWidget {
  const HomeBookingSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          onContinue: () => mobile
              ? openDestination(context, '/book/confirmation')
              : Navigator.of(context).pop('/book/confirmation'),
        ),
      ),
    );
    final close = IconButton(
      key: const ValueKey('home-booking-close'),
      tooltip: tr(context, 'Close'),
      onPressed: () => mobile
          ? backFromMobilePage(context, Uri(path: '/book/quick'))
          : Navigator.pop(context),
      icon: const Icon(Icons.close, size: 17),
    );
    if (mobile) {
      return SingleChildScrollView(
        key: const ValueKey('home-booking-scroll'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: PageHeading(
                    'Choose your visit',
                    eyebrow: 'Plan a visit',
                  ),
                ),
                close,
              ],
            ),
            SurfaceCard(
              padding: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  booking,
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {
                      final current = ref.read(mobileVisitSelectionProvider);
                      ref.read(visitSelectionProvider.notifier).save((
                        day: current.date,
                        slotId: current.slotId,
                        visitors: current.visitors,
                        period: 'All times',
                      ));
                      openDestination(context, '/book');
                    },
                    child: const AppText('View all availability'),
                  ),
                ],
              ),
            ),
          ],
        ),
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
