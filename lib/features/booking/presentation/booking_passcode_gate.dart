import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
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
  final reveal = screenValue(false);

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
    final form = _PasscodeForm(
      controller: code,
      checking: checking,
      revealed: ref.watch(reveal),
      error: message == null ? null : tr(context, message),
      onToggleReveal: () => ref.read(reveal.notifier).set(!ref.read(reveal)),
      onSubmit: verify,
    );
    if (SanctuaryLayout.mobile(context)) {
      return Material(
        color: SanctuaryPalette.ivory,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: form,
          ),
        ),
      );
    }
    return PageContainer(width: 500, child: SurfaceCard(child: form));
  }
}

class _PasscodeForm extends StatelessWidget {
  const _PasscodeForm({
    required this.controller,
    required this.checking,
    required this.revealed,
    required this.error,
    required this.onToggleReveal,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool checking;
  final bool revealed;
  final String? error;
  final VoidCallback onToggleReveal;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(SanctuaryRadius.md + 2),
          borderSide: BorderSide(color: color, width: width),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: HomeColors.emerald,
              shape: BoxShape.circle,
              border: Border.all(
                color: SanctuaryPalette.accent.withValues(alpha: .7),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: SanctuaryPalette.primary.withValues(alpha: .18),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              color: SanctuaryPalette.accentLight,
              size: 24,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                'Today’s access',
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
                'Booking passcode',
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
        const SizedBox(height: 8),
        const AppText(
          'Enter the passcode shared by the administrator today to choose a visit slot.',
          style: TextStyle(
            color: SanctuaryPalette.muted,
            fontSize: 14.5,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          key: const ValueKey('visitor-booking-passcode'),
          controller: controller,
          obscureText: !revealed,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: 32,
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => onSubmit(),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: SanctuaryPalette.ink,
          ),
          decoration: InputDecoration(
            label: const AppText('Booking passcode'),
            filled: true,
            fillColor: Colors.white,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 18,
            ),
            prefixIcon: const Icon(
              Icons.key_rounded,
              color: SanctuaryPalette.goldText,
              size: 20,
            ),
            suffixIcon: IconButton(
              tooltip: tr(
                context,
                revealed ? 'Hide passcode' : 'Show passcode',
              ),
              onPressed: onToggleReveal,
              icon: Icon(
                revealed
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: SanctuaryPalette.muted,
                size: 20,
              ),
            ),
            enabledBorder: border(SanctuaryPalette.fieldLine),
            focusedBorder: border(HomeColors.emerald, 1.5),
            errorBorder: border(SanctuaryPalette.danger),
            focusedErrorBorder: border(SanctuaryPalette.danger, 1.5),
            errorText: error,
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            Icon(
              Icons.schedule_rounded,
              size: 15,
              color: SanctuaryPalette.muted,
            ),
            SizedBox(width: 6),
            Expanded(
              child: AppText(
                'The passcode is valid until midnight today.',
                style: TextStyle(color: SanctuaryPalette.muted, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton(
          key: const ValueKey('verify-booking-passcode'),
          onPressed: checking ? null : onSubmit,
          style: FilledButton.styleFrom(
            backgroundColor: HomeColors.emerald,
            foregroundColor: Colors.white,
            disabledBackgroundColor: HomeColors.emerald.withValues(alpha: .55),
            disabledForegroundColor: Colors.white,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SanctuaryRadius.md + 2),
            ),
          ),
          child: checking
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: AppText(
                        'Continue to booking',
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
      ],
    );
  }
}
