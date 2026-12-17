import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';

import 'dart:async';
import 'dart:math' as math;

import 'visit_form_state.dart';
import 'booking_passcode_gate.dart';
import '../../../core/errors/app_failure.dart';

import 'package:flutter/material.dart';
import '../../../core/widgets/mobile_reference.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../domain/booking_models.dart';
import '../domain/visitor_phone.dart';
import '../../notifications/presentation/notifications_page.dart';

class ConfirmationPage extends ConsumerStatefulWidget {
  const ConfirmationPage({super.key, this.onChangeTime, this.onConfirmed});

  /// Set when the page is shown as step two of the booking bottom sheet:
  /// changing the time returns to step one instead of the booking route,
  /// and a confirmed booking is handed back so the sheet can close first.
  final VoidCallback? onChangeTime;
  final ValueChanged<String>? onConfirmed;
  bool get embedded => onConfirmed != null;

  @override
  ConsumerState<ConfirmationPage> createState() => _ConfirmationPageState();
}

class _ConfirmationPageState extends ConsumerState<ConfirmationPage> {
  final name = TextEditingController(),
      address = TextEditingController(),
      phone = TextEditingController();
  final form = GlobalKey<FormState>();
  final elapsed = Stopwatch();
  final _secondsLeft = screenValue<int>(0);
  final _holdProvider = screenValue<SlotHold?>(null);
  final _errorProvider = screenValue<String?>(null);
  final _busyProvider = screenValue<bool>(false);
  final _loadingProvider = screenValue<bool>(true);
  Timer? timer;
  int get remaining => ref.read(_holdProvider) == null
      ? 0
      : ((ref.read(_holdProvider)!.expiresAt -
                    ref.read(_holdProvider)!.serverNow -
                    elapsed.elapsedMilliseconds) ~/
                1000)
            .clamp(0, 300);
  @override
  void initState() {
    super.initState();
    final saved = ref.read(visitorFormProvider);
    name.text = saved.name;
    address.text = saved.address;
    phone.text = saved.phone;
    for (final controller in [name, address, phone]) {
      controller.addListener(saveForm);
    }
    Future.microtask(loadHold);
  }

  void saveForm() => ref.read(visitorFormProvider.notifier).save((
    name: name.text,
    address: address.text,
    phone: phone.text,
  ));

  Future<void> loadHold() async {
    ref.read(_loadingProvider.notifier).set(true);
    ref.read(_errorProvider.notifier).set(null);

    try {
      final repo = ref.read(bookingRepositoryProvider),
          draft = ref.read(draftProvider);
      // Fast path: one call creates the hold. Only when the server reports
      // an existing hold do we look it up and reuse or release it.
      SlotHold? current;
      if (draft.slot != null) {
        try {
          current = await repo.createHold(
            draft.slot!,
            draft.visitors,
            draft.requestId,
            bookingToken: ref.read(bookingAccessProvider),
          );
        } on AppFailure catch (e) {
          if (!_heldElsewhere(e)) rethrow;
        }
        if (!mounted) return;
        if (current != null) {
          ref.invalidate(availabilityProvider(current.visitDate));
        }
      }
      current ??= await repo.activeHold();
      if (current != null &&
          draft.slot != null &&
          (current.slotId != draft.slot!.id ||
              current.visitors != draft.visitors)) {
        await repo.releaseHold(current.id);
        if (!mounted) return;
        ref.invalidate(availabilityProvider(current.visitDate));
        current = null;
      }
      if (current == null && draft.slot != null) {
        current = await repo.createHold(
          draft.slot!,
          draft.visitors,
          draft.requestId,
          bookingToken: ref.read(bookingAccessProvider),
        );
        if (!mounted) return;
        ref.invalidate(availabilityProvider(current.visitDate));
      }
      if (!mounted) return;
      timer?.cancel();
      ref.read(_holdProvider.notifier).set(current);
      elapsed
        ..reset()
        ..start();
      ref.read(_secondsLeft.notifier).set(remaining);
      if (remaining > 0) scheduleCountdownTick();
    } catch (e) {
      if (mounted) handleBookingError(e);
    } finally {
      if (mounted) ref.read(_loadingProvider.notifier).set(false);
    }
  }

  static bool _heldElsewhere(AppFailure e) =>
      e.code == 'failed-precondition' &&
      e.message.contains('already have a held slot');

  void scheduleCountdownTick() {
    timer = Timer(const Duration(seconds: 1), () {
      // A delayed callback must catch up with the server-issued hold deadline.
      final seconds = math.min(ref.read(_secondsLeft) - 1, remaining);
      ref.read(_secondsLeft.notifier).set(seconds);
      if (seconds > 0) scheduleCountdownTick();
    });
  }

  Future<void> submit() async {
    if (ref.read(_busyProvider) ||
        ref.read(_holdProvider) == null ||
        remaining == 0 ||
        !form.currentState!.validate()) {
      return;
    }

    ref.read(_busyProvider.notifier).set(true);
    ref.read(_errorProvider.notifier).set(null);

    try {
      final id = await ref
          .read(bookingRepositoryProvider)
          .confirm(
            ref.read(_holdProvider)!.id,
            name.text.trim(),
            address.text.trim(),
            bookingToken: ref.read(bookingAccessProvider),
            visitorPhone:
                ref.read(authProvider).asData?.value?.canBookForVisitor == true
                ? normalizeVisitorPhone(phone.text)
                : null,
          );
      if (!mounted) return;
      ref.invalidate(availabilityProvider(ref.read(_holdProvider)!.visitDate));
      ref.read(draftProvider.notifier).clear();
      ref.read(visitorFormProvider.notifier).clear();
      ref.read(visitSelectionProvider.notifier).clear();
      if (mounted) {
        ref.read(bookingAccessProvider.notifier).clear();
        final done = widget.onConfirmed;
        if (done != null) {
          done(id);
        } else {
          context.go('/book/success/$id');
        }
      }
    } catch (e) {
      if (mounted) handleBookingError(e);
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  void handleBookingError(Object error) {
    if (error is AppFailure &&
        error.code == 'permission-denied' &&
        ref.read(bookingAccessProvider) != null) {
      ref.read(bookingAccessProvider.notifier).clear();
    }
    ref.read(_errorProvider.notifier).set(failureMessage(error));
  }

  Future<void> change() async {
    ref.read(_busyProvider.notifier).set(true);
    try {
      if (ref.read(_holdProvider) != null) {
        await ref
            .read(bookingRepositoryProvider)
            .releaseHold(ref.read(_holdProvider)!.id);
        if (!mounted) return;
        ref.invalidate(
          availabilityProvider(ref.read(_holdProvider)!.visitDate),
        );
      }
      ref.read(draftProvider.notifier).clear();
      if (mounted) chooseTime();
    } catch (e) {
      if (mounted) {
        showError(context, failureMessage(e));
        ref.read(_busyProvider.notifier).set(false);
      }
    }
  }

  void chooseTime() {
    final back = widget.onChangeTime;
    if (back != null) {
      back();
    } else {
      context.go('/book');
    }
  }

  @override
  void dispose() {
    name.dispose();
    address.dispose();
    phone.dispose();
    timer?.cancel();
    elapsed.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hold = ref.watch(_holdProvider);
    final error = ref.watch(_errorProvider);
    final busy = ref.watch(_busyProvider);
    final loading = ref.watch(_loadingProvider);

    final user = ref.watch(authProvider).asData?.value;
    final mobile = SanctuaryLayout.mobile(context);
    final assisted = user?.canBookForVisitor == true;
    final expired = ref.watch(_secondsLeft.select((seconds) => seconds == 0));
    final content = loading
        ? const Center(
            child: Padding(
              padding: EdgeInsets.all(60),
              child: CircularProgressIndicator.adaptive(),
            ),
          )
        : hold == null
        ? EmptyState(
            title: error ?? 'Select a visit time first',
            action: FilledButton(
              onPressed: chooseTime,
              child: const AppText('Choose a time'),
            ),
          )
        : expired && SanctuaryLayout.mobile(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Icon(Icons.timer_off_outlined, size: 44),
              ),
              MobileCallout(
                'Select your time again',
                hold.label,
                warning: true,
                icon: Icons.access_time,
              ),
              const SizedBox(height: 12),
              SurfaceCard(
                child: Column(
                  children: [
                    if (name.text.trim().isNotEmpty)
                      DetailRow('Visitor', name.text.trim()),
                    DetailRow('Group size', '${hold.visitors}'),
                    DetailRow(
                      'Selected date',
                      VisitClock.dayLabel(hold.visitDate),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: change,
                icon: const Icon(Icons.calendar_month_outlined),
                label: const AppText('Choose a new time'),
              ),
            ],
          )
        : TwoColumn(
            main: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppText(
                        'Booking summary',
                        style: mobile
                            ? Theme.of(context).textTheme.titleMedium
                            : Theme.of(context).textTheme.headlineMedium,
                      ),
                      Consumer(
                        builder: (context, ref, _) {
                          final seconds = ref.watch(_secondsLeft);
                          return StatusBadge(
                            seconds > 0
                                ? 'Held ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}'
                                : 'Hold expired',
                            // Turns red in the last minute so the visitor
                            // notices before the held time is released.
                            danger: seconds <= 60,
                          );
                        },
                      ),
                    ],
                  ),
                  if (mobile) ...[
                    const SizedBox(height: 6),
                    DetailRow(
                      'Visit date',
                      VisitClock.dayLabel(hold.visitDate),
                    ),
                    DetailRow('Time · IST', hold.label),
                    DetailRow('Visitors', '${hold.visitors}'),
                  ] else ...[
                    const SizedBox(height: 24),
                    const InfoLine(
                      Icons.location_on_outlined,
                      AppBrand.name,
                      'Chavakkad, Kerala',
                    ),
                    const SizedBox(height: 24),
                    InfoLine(
                      Icons.calendar_today_outlined,
                      'Visit date',
                      VisitClock.dayLabel(hold.visitDate),
                    ),
                    const SizedBox(height: 24),
                    InfoLine(
                      Icons.schedule,
                      'Your time',
                      '${hold.label}\nIndia Standard Time',
                    ),
                    const SizedBox(height: 24),
                    InfoLine(
                      Icons.people_outline,
                      'Visitors',
                      '${hold.visitors} ${hold.visitors == 1 ? 'visitor' : 'visitors'}',
                    ),
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    const AppText(
                      'Keep your pass ready when you arrive. Please dress respectfully and silence your phone during your visit.',
                    ),
                  ],
                ],
              ),
            ),
            aside: SurfaceCard(
              child: LocalizedForm(
                formKey: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!mobile)
                      AppText(
                        'Visitor details',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    if (!mobile) const SizedBox(height: 24),
                    TextFormField(
                      style: SanctuaryLayout.inputStyle(context),
                      controller: name,
                      enabled: !busy,
                      maxLength: 100,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: InputDecoration(
                        label: AppText('Full name'),
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) =>
                          value == null || value.trim().length < 2
                          ? tr(context, 'Enter your full name.')
                          : null,
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      style: SanctuaryLayout.inputStyle(context),
                      controller: address,
                      enabled: !busy,
                      minLines: mobile ? 1 : 3,
                      maxLines: 5,
                      maxLength: 500,
                      keyboardType: TextInputType.streetAddress,
                      textInputAction: mobile && assisted
                          ? TextInputAction.next
                          : null,
                      textCapitalization: TextCapitalization.sentences,
                      autofillHints: const [AutofillHints.fullStreetAddress],
                      decoration: InputDecoration(
                        label: AppText('Address'),
                        hintText: tr(
                          context,
                          'House / street, area, city and postal code',
                        ),
                        alignLabelWithHint: true,
                        prefixIcon: Icon(Icons.home_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().length < 5
                          ? tr(context, 'Enter your address.')
                          : null,
                    ),
                    const SizedBox(height: 18),
                    if (assisted) ...[
                      TextFormField(
                        style: SanctuaryLayout.inputStyle(context),
                        key: const ValueKey('visitor-phone'),
                        controller: phone,
                        enabled: !busy,
                        maxLength: 40,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        textDirection: TextDirection.ltr,
                        autofillHints: null,
                        decoration: InputDecoration(
                          label: AppText('Visitor Phone Number'),
                          hintText: '+91 9876543210',
                          helperText: tr(
                            context,
                            'Enter the phone number of the visitor you are booking for.',
                          ),
                          helperMaxLines: 3,
                          prefixIcon: const Icon(Icons.phone_outlined),
                        ),
                        validator: (value) =>
                            normalizeVisitorPhone(value ?? '') == null
                            ? tr(
                                context,
                                'Enter a valid phone number with country code.',
                              )
                            : null,
                      ),
                      const SizedBox(height: 18),
                      InfoLine(
                        Icons.support_agent,
                        'Booked by',
                        user!.admin ? 'Administrator' : 'Khadim',
                      ),
                    ] else
                      InfoLine(
                        Icons.verified_user_outlined,
                        'Mobile verified',
                        user?.maskedPhone ?? 'Signed in',
                      ),
                    const SizedBox(height: 24),
                    if (error != null) ...[
                      Semantics(
                        liveRegion: true,
                        child: AppText(
                          error,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (expired) ...[
                      Semantics(
                        liveRegion: true,
                        child: const AppText(
                          'Your hold has ended. Please select your time again.',
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (!SanctuaryLayout.mobile(context))
                      const NotificationOptIn(),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: busy || expired ? null : submit,
                      icon: const Icon(Icons.lock_outline),
                      label: AppText(busy ? 'Confirming…' : 'Confirm booking'),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: busy ? null : change,
                      child: const AppText('Change date or time'),
                    ),
                  ],
                ),
              ),
            ),
          );
    if (widget.embedded) {
      return SingleChildScrollView(
        key: const ValueKey('confirmation-sheet-scroll'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: content,
      );
    }
    return PageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            mobile && expired && hold != null
                ? 'Your hold has ended'
                : mobile && assisted
                ? 'Book for a visitor'
                : 'Confirm your visit',
            eyebrow: mobile && expired && hold != null
                ? 'Booking paused'
                : mobile && assisted
                ? 'Assisted booking'
                : 'Step 2 of 2',
            subtitle: mobile
                ? null
                : assisted
                ? 'Check the visit time and enter the visitor’s name, phone number and address.'
                : 'Check your time and enter your name and address.',
          ),
          if (!mobile) ...[
            const BookingProgress(current: 1),
            const SizedBox(height: 24),
          ],
          content,
        ],
      ),
    );
  }
}
