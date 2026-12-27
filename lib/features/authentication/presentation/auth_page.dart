import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/mobile_reference.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/widgets/components.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key, this.next = '/my-bookings', this.admin = false});
  final String next;
  final bool admin;
  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final phone = TextEditingController(text: '+91 '),
      code = TextEditingController();
  final username = TextEditingController(), password = TextEditingController();
  final _hidePasswordProvider = screenValue<bool>(true);
  final _sentProvider = screenValue<bool>(false);
  final _busyProvider = screenValue<bool>(false);
  final _consentProvider = screenValue<bool>(false);
  final _errorProvider = screenValue<String?>(null);
  final _secondsProvider = screenValue<int>(0);
  Timer? timer;
  @override
  void initState() {
    super.initState();
    if (!widget.admin && kIsWeb && !ref.read(appConfigProvider).emulators) {
      // Firebase also loads this configuration on demand when sending a code.
      ref.read(authRepositoryProvider).preparePhoneVerification().ignore();
    }
  }

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    phone.dispose();
    code.dispose();
    timer?.cancel();
    super.dispose();
  }

  Future<void> submit() async {
    if (ref.read(_busyProvider)) return;
    if (!widget.admin && !ref.read(_consentProvider)) {
      ref
          .read(_errorProvider.notifier)
          .set('Please agree to receive the verification SMS.');
      return;
    }

    ref.read(_busyProvider.notifier).set(true);
    ref.read(_errorProvider.notifier).set(null);

    try {
      if (widget.admin) {
        final result = await ref.read(firebaseBookingProvider).call(
          'adminLogin',
          {'username': username.text.trim(), 'password': password.text},
        );
        await FirebaseAuth.instance.signInWithCustomToken(
          result['token'] as String,
        );
        password.clear();
        return;
      }
      final auth = ref.read(authRepositoryProvider);
      if (!ref.read(_sentProvider)) {
        await auth.sendCode(phone.text);
        if (!mounted) return;

        ref.read(_sentProvider.notifier).set(true);
        ref.read(_secondsProvider.notifier).set(60);

        timer?.cancel();
        timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!mounted) return;
          ref
              .read(_secondsProvider.notifier)
              .set(ref.read(_secondsProvider) - 1);
          if (ref.read(_secondsProvider) <= 0) t.cancel();
        });
      } else {
        await auth.verifyCode(code.text.trim());
      }
    } catch (e) {
      if (mounted) ref.read(_errorProvider.notifier).set(failureMessage(e));
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mobile = SanctuaryLayout.mobile(context);
    final hidePassword = ref.watch(_hidePasswordProvider);
    final sent = ref.watch(_sentProvider);
    final busy = ref.watch(_busyProvider);
    final consent = ref.watch(_consentProvider);
    final error = ref.watch(_errorProvider);

    return PageContainer(
      width: 560,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!SanctuaryLayout.mobile(context))
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
                ),
                child: const Emblem(size: 64),
              ),
            ),
          if (!SanctuaryLayout.mobile(context)) const SizedBox(height: 28),
          PageHeading(
            sent
                ? (mobile ? 'Enter the SMS code' : 'Verify your mobile')
                : widget.admin
                ? 'Administrator login'
                : (mobile ? 'Sign in for your visit' : 'Welcome to your visit'),
            eyebrow: SanctuaryLayout.mobile(context)
                ? (widget.admin
                      ? 'Administration'
                      : sent
                      ? 'Mobile verification'
                      : 'Visitor login')
                : null,
            subtitle: sent
                ? 'Enter the 6-digit code sent to your mobile.'
                : widget.admin
                ? (mobile
                      ? 'Sign in to manage visits, gate entry and Maqam operations.'
                      : 'Sign in with your administrator username and password.')
                : 'Sign in with your mobile number to reserve a visit and keep your pass.',
          ),
          if (mobile && widget.admin) const StaffRoleSwitch(admin: true),
          if (mobile)
            MobileLoginMark(
              widget.admin
                  ? Icons.verified_user_outlined
                  : sent
                  ? Icons.sms_outlined
                  : Icons.phone_iphone_outlined,
            ),
          Builder(
            builder: (context) {
              final fields = AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.admin) ...[
                      if (mobile) const MobileFieldLabel('Username'),
                      TextField(
                        style: SanctuaryLayout.inputStyle(context),
                        controller: username,
                        enabled: !busy,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.username],
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          label: mobile ? null : const AppText('Username'),
                          hintText: mobile
                              ? tr(context, 'Administrator username')
                              : null,
                          prefixIcon: mobile
                              ? const Icon(Icons.person_outline, size: 18)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (mobile) const MobileFieldLabel('Password'),
                      TextField(
                        style: SanctuaryLayout.inputStyle(context),
                        controller: password,
                        enabled: !busy,
                        obscureText: hidePassword,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => submit(),
                        decoration: InputDecoration(
                          label: mobile ? null : const AppText('Password'),
                          hintText: mobile
                              ? tr(context, 'Enter password')
                              : null,
                          prefixIcon: mobile
                              ? const Icon(Icons.lock_outline, size: 18)
                              : null,
                          suffixIcon: IconButton(
                            tooltip: hidePassword
                                ? tr(context, 'Show password')
                                : tr(context, 'Hide password'),
                            onPressed: () => ref
                                .read(_hidePasswordProvider.notifier)
                                .set(!hidePassword),
                            icon: Icon(
                              hidePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      if (mobile && !sent)
                        const MobileFieldLabel('Mobile number'),
                      if (!mobile || !sent)
                        TextField(
                          style: SanctuaryLayout.inputStyle(context),
                          controller: phone,
                          enabled: !sent && !busy,
                          keyboardType: TextInputType.phone,
                          autofillHints: const [AutofillHints.telephoneNumber],
                          decoration: InputDecoration(
                            label: mobile
                                ? null
                                : const AppText('Mobile number'),
                            prefixIcon: mobile
                                ? const Icon(Icons.phone_outlined, size: 18)
                                : null,
                            helperText: tr(
                              context,
                              'India: 10 digits. For other countries, include the country code.',
                            ),
                            helperMaxLines: 2,
                          ),
                        ),
                      const SizedBox(height: 16),
                      if (!sent)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: consent,
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: busy
                              ? null
                              : (v) => ref
                                    .read(_consentProvider.notifier)
                                    .set(v ?? false),
                          title: const AppText(
                            'Send me a verification SMS',
                            style: TextStyle(fontSize: 15),
                          ),
                          subtitle: const AppText(
                            'Google processes your number for verification and abuse prevention.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      if (sent) ...[
                        if (mobile)
                          _MobileOtpField(
                            controller: code,
                            enabled: !busy,
                            onSubmit: submit,
                          )
                        else
                          TextField(
                            controller: code,
                            autofocus: true,
                            enabled: !busy,
                            keyboardType: TextInputType.number,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => busy ? null : submit(),
                            style: const TextStyle(
                              fontSize: 22,
                              letterSpacing: 3,
                            ),
                            decoration: InputDecoration(
                              label: AppText('SMS verification code'),
                              hintText: tr(context, '000000'),
                            ),
                          ),
                        const SizedBox(height: 20),
                      ],
                      if (busy && !sent) ...[
                        const AppText(
                          'Waiting for phone verification. Complete the security '
                          'check if it appears. This can take up to 90 seconds.',
                        ),
                        const SizedBox(height: 16),
                      ],
                    ],
                    const SizedBox(height: 16),
                    if (error != null) ...[
                      Semantics(
                        liveRegion: true,
                        child: AppText(
                          error,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    FilledButton(
                      onPressed: busy ? null : submit,
                      child: busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator.adaptive(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  AppColors.ivory,
                                ),
                              ),
                            )
                          : AppText(
                              widget.admin
                                  ? 'Sign in'
                                  : sent
                                  ? 'Verify and continue'
                                  : 'Send verification code',
                            ),
                    ),
                    if (sent)
                      Consumer(
                        builder: (context, ref, _) {
                          final seconds = ref.watch(_secondsProvider);
                          return TextButton(
                            onPressed: seconds > 0 || busy
                                ? null
                                : () {
                                    ref.read(_sentProvider.notifier).set(false);
                                    code.clear();
                                  },
                            child: AppText(
                              seconds > 0
                                  ? 'Request a new code in ${seconds}s'
                                  : 'Change number or send a new code',
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
              return mobile ? fields : SurfaceCard(child: fields);
            },
          ),
          SizedBox(height: mobile ? 16 : 24),
          if (!widget.admin && mobile)
            MobileCallout(
              sent ? 'Code expired?' : 'Returning visitor?',
              sent
                  ? 'Request a fresh code and enter the most recent SMS.'
                  : 'Sign in with the number used for your booking to find its pass.',
              icon: sent ? Icons.schedule : Icons.confirmation_number_outlined,
            )
          else if (!widget.admin)
            const AppText(
              'Your number stays with your account. It is never included in the QR code.',
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}

/// The OS and screen readers interact with a single editable OTP field.
class _MobileOtpField extends StatelessWidget {
  const _MobileOtpField({
    required this.controller,
    required this.enabled,
    required this.onSubmit,
  });
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSubmit;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const AppText('SMS verification code'),
      const SizedBox(height: 8),
      Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: TextField(
              controller: controller,
              enabled: enabled,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onSubmit(),
              showCursor: false,
              style: const TextStyle(color: Colors.transparent),
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                // Clear every themed state: the six boxes below draw the field.
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                hintText: tr(context, 'SMS verification code'),
                hintStyle: const TextStyle(color: Colors.transparent),
              ),
            ),
          ),
          IgnorePointer(
            child: ExcludeSemantics(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) => Row(
                  children: [
                    for (var i = 0; i < 6; i++)
                      Expanded(
                        child: Container(
                          alignment: Alignment.center,
                          margin: EdgeInsets.only(right: i == 5 ? 0 : 5),
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: i == value.text.length
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).dividerColor,
                            ),
                            borderRadius: BorderRadius.circular(
                              SanctuaryRadius.sm,
                            ),
                          ),
                          child: Text(
                            i < value.text.length ? '•' : '',
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
