import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import 'sanctuary_location_card.dart';
import '../../../core/widgets/image_sizing.dart';

class ContactPage extends ConsumerStatefulWidget {
  const ContactPage({super.key, this.enquiry = false});
  final bool enquiry;

  @override
  ConsumerState<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends ConsumerState<ContactPage> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final subject = TextEditingController();
  final message = TextEditingController();
  final _sendingProvider = screenValue<bool>(false);
  final _sentProvider = screenValue<bool>(false);
  final _errorProvider = screenValue<String?>(null);

  @override
  void dispose() {
    for (final controller in [name, email, phone, subject, message]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (ref.read(_sendingProvider) || !formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    ref.read(_sendingProvider.notifier).set(true);
    ref.read(_errorProvider.notifier).set(null);

    try {
      final result = await ref
          .read(firebaseBookingProvider)
          .functions
          .httpsCallable('submitContact')
          .call<Map<String, dynamic>>({
            'name': name.text.trim(),
            'email': email.text.trim(),
            'phone': phone.text.trim(),
            'subject': subject.text.trim(),
            'message': message.text.trim(),
          });
      if (result.data['sent'] != true) throw StateError('Email not accepted');
      if (!mounted) return;
      ref.read(_sentProvider.notifier).set(true);
      for (final controller in [name, email, phone, subject, message]) {
        controller.clear();
      }
    } catch (e) {
      if (!mounted) return;

      ref
          .read(_errorProvider.notifier)
          .set(
            e is FirebaseFunctionsException && e.code == 'resource-exhausted'
                ? 'Too many messages. Please try again later.'
                : 'Your message could not be sent. Please try again later or email us directly.',
          );
    } finally {
      if (mounted) ref.read(_sendingProvider.notifier).set(false);
    }
  }

  Widget field(
    TextEditingController controller,
    String label, {
    int minimum = 2,
    int maximum = 100,
    int lines = 1,
    TextInputType? keyboard,
  }) => Padding(
    padding: EdgeInsets.only(bottom: SanctuaryLayout.mobile(context) ? 10 : 18),
    child: TextFormField(
      style: SanctuaryLayout.inputStyle(context),
      controller: controller,
      enabled: !ref.read(_sendingProvider),
      keyboardType: keyboard,
      minLines: lines,
      maxLines: lines == 1 ? 1 : 8,
      maxLength: maximum,
      textInputAction: lines == 1
          ? TextInputAction.next
          : TextInputAction.newline,
      decoration: InputDecoration(
        label: AppText(label),
        counterText: SanctuaryLayout.mobile(context) ? '' : null,
      ),
      validator: (raw) {
        final value = (raw ?? '').trim();
        if (value.length < minimum || value.length > maximum) {
          return tr(context, 'Please complete this field.');
        }
        if (controller == email &&
            !RegExp(r'^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$').hasMatch(value)) {
          return tr(context, 'Enter a valid email address.');
        }
        if (controller == phone &&
            value.isNotEmpty &&
            !RegExp(r'^[+\d ()-]{6,30}$').hasMatch(value)) {
          return tr(context, 'Enter a valid phone number.');
        }
        return null;
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final sending = ref.watch(_sendingProvider);
    final sent = ref.watch(_sentProvider);
    final error = ref.watch(_errorProvider);
    final mobile = SanctuaryLayout.mobile(context);
    final enquiry = mobile && widget.enquiry;
    return PageContainer(
      width: 850,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mobile)
            PageHeading(
              enquiry ? 'Send a message' : 'Find the Maqam',
              eyebrow: 'Contact us',
            )
          else
            const PageHeading(
              'Contact us',
              eyebrow: AppBrand.name,
              subtitle: 'Have a question about your visit? Send us a message.',
            ),
          if (mobile && !enquiry)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(SanctuaryRadius.md),
                child: Image.asset(
                  AppBrand.mobileHeroImage,
                  cacheWidth: screenImageCacheWidth(context),
                  height: 140,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          if (!enquiry) const SanctuaryLocationCard(),
          if (mobile && !enquiry) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.push('/contact?view=enquiry'),
              icon: const Icon(Icons.mail_outline),
              label: const AppText('Send an enquiry'),
            ),
          ],
          if (!mobile || enquiry) ...[
            if (!mobile) const SizedBox(height: 24),
            SurfaceCard(
              child: sent
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.mark_email_read_outlined,
                          color: AppColors.emerald,
                          size: 48,
                        ),
                        const SizedBox(height: 20),
                        Semantics(
                          liveRegion: true,
                          child: const AppText(
                            'Thank you. Your message has been sent to our team.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 20),
                        OutlinedButton(
                          onPressed: () =>
                              ref.read(_sentProvider.notifier).set(false),
                          child: const AppText('Send another message'),
                        ),
                      ],
                    )
                  : LocalizedForm(
                      formKey: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          field(name, 'Your name'),
                          field(
                            email,
                            'Email address',
                            maximum: 254,
                            keyboard: TextInputType.emailAddress,
                          ),
                          field(
                            phone,
                            'Phone number (optional)',
                            minimum: 0,
                            maximum: 30,
                            keyboard: TextInputType.phone,
                          ),
                          field(subject, 'Subject', minimum: 3, maximum: 120),
                          field(
                            message,
                            'Your message',
                            minimum: 10,
                            maximum: 3000,
                            lines: 5,
                            keyboard: TextInputType.multiline,
                          ),
                          const AppText(
                            'Your contact details and message will be emailed to the Maqam team so we can respond to your enquiry.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 20),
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
                          FilledButton.icon(
                            onPressed: sending ? null : submit,
                            icon: sending
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator.adaptive(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                        AppColors.ivory,
                                      ),
                                    ),
                                  )
                                : const Icon(Icons.send_outlined),
                            label: AppText(
                              sending ? 'Sending…' : 'Send message',
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
