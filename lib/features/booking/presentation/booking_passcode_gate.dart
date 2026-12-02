import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/state/screen_value.dart';
import '../../../core/widgets/components.dart';
import '../domain/booking_repository.dart';

final bookingAccessProvider = NotifierProvider<BookingAccess, String?>(
  BookingAccess.new,
);

class BookingAccess extends Notifier<String?> {
  Timer? expiry;

  @override
  String? build() {
    ref.onDispose(() => expiry?.cancel());
    ref.listen(authProvider, (before, after) {
      final previous = before?.asData?.value;
      if (previous != null && after.asData?.value?.id != previous.id) clear();
    });
    return null;
  }

  void unlock(BookingGrant grant) {
    expiry?.cancel();
    state = grant.token;
    expiry = Timer(grant.validFor, clear);
  }

  void clear() {
    expiry?.cancel();
    state = null;
  }
}

class BookingPasscodeGate extends ConsumerStatefulWidget {
  const BookingPasscodeGate({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<BookingPasscodeGate> createState() =>
      _BookingPasscodeGateState();
}

class _BookingPasscodeGateState extends ConsumerState<BookingPasscodeGate> {
  final code = TextEditingController();
  final busy = screenValue(false);
  final error = screenValue<String?>(null);

  Future<void> verify() async {
    if (ref.read(busy)) return;
    final value = code.text.trim();
    if (value.length < 4 || value.length > 32) {
      ref
          .read(error.notifier)
          .set('Enter a 4 to 32 character booking passcode.');
      return;
    }
    ref.read(busy.notifier).set(true);
    ref.read(error.notifier).set(null);
    try {
      final grant = await ref
          .read(bookingRepositoryProvider)
          .verifyPasscode(value);
      if (!mounted) return;
      code.clear();
      ref.read(bookingAccessProvider.notifier).unlock(grant);
    } catch (e) {
      if (mounted) ref.read(error.notifier).set(failureMessage(e));
    } finally {
      if (mounted) ref.read(busy.notifier).set(false);
    }
  }

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).asData?.value;
    final token = ref.watch(bookingAccessProvider);
    final checking = ref.watch(busy);
    final message = ref.watch(error);
    if (user?.canBookForVisitor == true || token != null) return widget.child;
    return PageContainer(
      width: 500,
      child: SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading('Booking passcode'),
            const AppText(
              'Enter the passcode shared by the administrator today to choose a visit slot.',
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('visitor-booking-passcode'),
              controller: code,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 32,
              onSubmitted: (_) => verify(),
              decoration: InputDecoration(
                label: const AppText('Booking passcode'),
                errorText: message == null ? null : tr(context, message),
                errorMaxLines: 3,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const ValueKey('verify-booking-passcode'),
              onPressed: checking ? null : verify,
              child: const AppText('Continue to booking'),
            ),
          ],
        ),
      ),
    );
  }
}
