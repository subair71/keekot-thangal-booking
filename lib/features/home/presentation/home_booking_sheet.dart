import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import '../../booking/presentation/visit_notice_dialog.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../../booking/domain/booking_models.dart';
import 'quick_booking_card.dart';
import 'mobile_quick_booking.dart';
import '../../booking/presentation/visit_form_state.dart';

/// Keep the home route and its scroll position beneath the booking controls.
Future<void> showHomeBookingSheet(BuildContext context) =>
    runVisitorBookingEntry(context, () => _openHomeBookingSheet(context));

Future<void> _openHomeBookingSheet(BuildContext context) async {
  final router = GoRouter.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final next = await showMaqamSheet<String>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    routeSettings: const RouteSettings(name: 'home-booking-sheet'),
    builder: (_) => const HomeBookingSheet(),
  );
  if (navigator.mounted && next != null) router.go(next);
}

class HomeBookingSheet extends ConsumerWidget {
  const HomeBookingSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mobile = SanctuaryLayout.mobile(context);
    final configuration = ref.watch(configurationProvider);
    final booking = AsyncPanel(
      value: mobile && configuration.isLoading
          ? const AsyncLoading<BookingConfiguration>()
          : configuration,
      onRetry: () => ref.invalidate(configurationProvider),
      builder: (config) => QuickBookingCard(
        config: config,
        mobileDesign: mobile,
        showViewAll: false,
        onContinue: () => Navigator.of(context).pop('/book/confirmation'),
      ),
    );
    return FractionallySizedBox(
      heightFactor: mobile
          ? (MediaQuery.textScalerOf(context).scale(14) > 19 ||
                    MediaQuery.sizeOf(context).height < 680
                ? 1
                : (usesCupertino(context) ? .81 : .69))
          : (usesCupertino(context) ? 1 : .9),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 8, mobile ? 4 : 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: AppText(
                          mobile ? 'Choose your visit' : 'Book a visit',
                          style:
                              mobile &&
                                  MediaQuery.textScalerOf(context).scale(14) <=
                                      17
                              ? Theme.of(context).textTheme.headlineLarge
                              : Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('home-booking-close'),
                      tooltip: tr(context, 'Close'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: mobile
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: configuration.isLoading || configuration.hasError
                            ? SingleChildScrollView(child: booking)
                            : booking,
                      )
                    : SingleChildScrollView(
                        key: const ValueKey('home-booking-scroll'),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        child: booking,
                      ),
              ),
              if (mobile)
                TextButton(
                  onPressed: () {
                    final current = ref.read(mobileVisitSelectionProvider);
                    ref.read(visitSelectionProvider.notifier).save((
                      day: current.date,
                      slotId: current.slotId,
                      visitors: current.visitors,
                      period: 'All times',
                    ));
                    Navigator.of(context).pop('/book');
                  },
                  child: const AppText('View all availability'),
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
