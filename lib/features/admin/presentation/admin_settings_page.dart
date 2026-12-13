import 'package:keekot_thangal/app/router/mobile_destinations.dart';

import 'dart:async';

import '../../../app/theme/app_theme.dart';

import 'package:keekot_thangal/core/state/screen_value.dart';

import '../../../core/localization/app_language.dart';
import '../domain/admin_repository.dart';
import 'admin_date_hours.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/widgets/components.dart';
import '../../../core/utils/visit_clock.dart';

final _savedPasscodeProvider =
    FutureProvider.autoDispose<SavedBookingPasscode?>((ref) async {
      final user = ref.watch(authProvider).asData?.value;
      if (user?.admin != true) return null;
      final current = await ref
          .watch(adminRepositoryProvider)
          .getDailyPasscode();
      if (current != null && ref.mounted) {
        final expiry = Timer(current.validFor, ref.invalidateSelf);
        ref.onDispose(expiry.cancel);
      }
      return current;
    });

class AdminSettings extends ConsumerStatefulWidget {
  const AdminSettings({super.key});
  @override
  ConsumerState<AdminSettings> createState() => _AdminSettingsState();
}

class _AdminSettingsState extends ConsumerState<AdminSettings> {
  final form = GlobalKey<FormState>();
  bool loaded = false;
  final _busyProvider = screenValue<bool>(false);
  final _enabledOverrideProvider = screenValue<bool?>(null);
  final _sameDayOverrideProvider = screenValue<bool?>(null);
  final _remindersOverrideProvider = screenValue<bool?>(null);
  final _savingCode = screenValue(false);
  final confirmationCodeController = TextEditingController();
  final fields = <String, TextEditingController>{};
  static const definitions = {
    'openingTime': ('Default opening time', '7:00 AM'),
    'closingTime': ('Default closing time', '7:00 PM'),
    'slotDurationMinutes': ('Slot duration in minutes (10–120)', '30'),
    'bookingWindowDays': ('Booking window in days', '7'),
    'maxVisitorsPerBooking': ('Maximum visitors per booking', ''),
    'defaultSlotCapacity': ('Default slot capacity', ''),
    'arrivalMinutes': ('Arrival lead time in minutes', '10'),
    'reminderMinutes': ('Reminder lead time in minutes', '60'),
    'locationUrl': ('Official directions URL (optional)', ''),
    'contactPhone': ('Contact number with country code (optional)', ''),
  };
  @override
  void initState() {
    super.initState();
    for (final item in definitions.entries) {
      fields[item.key] = TextEditingController(text: item.value.$2);
    }
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    confirmationCodeController.dispose();
    super.dispose();
  }

  Future<void> savePasscode() async {
    if (ref.read(_savingCode)) return;
    final code = confirmationCodeController.text.trim();
    if (code.length < 4 || code.length > 32) {
      showMessage(context, 'Enter a 4 to 32 character booking passcode.');
      return;
    }
    ref.read(_savingCode.notifier).set(true);
    try {
      await ref.read(adminRepositoryProvider).setDailyPasscode(code);
      if (mounted) {
        ref.invalidate(_savedPasscodeProvider);
        confirmationCodeController.clear();
        showMessage(context, 'Today’s booking passcode has been saved.');
      }
    } catch (error) {
      if (mounted) showMessage(context, failureMessage(error));
    } finally {
      if (mounted) ref.read(_savingCode.notifier).set(false);
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    ref.read(_busyProvider.notifier).set(true);
    try {
      final config = ref.read(configurationProvider).asData?.value;
      final settings = <String, dynamic>{
        'timezone': 'Asia/Kolkata',
        'bookingEnabled':
            ref.read(_enabledOverrideProvider) ??
            config?.bookingEnabled ??
            false,
        'allowSameDayBooking':
            ref.read(_sameDayOverrideProvider) ??
            config?.allowSameDayBooking ??
            true,
        'reminderEnabled':
            ref.read(_remindersOverrideProvider) ??
            config?.reminderEnabled ??
            true,
      };
      for (final e in fields.entries) {
        if (e.key == 'openingTime' || e.key == 'closingTime') {
          settings[e.key] = VisitClock.timeValue(e.value.text)!;
          continue;
        }
        settings[e.key] =
            [
              'openingTime',
              'closingTime',
              'locationUrl',
              'contactPhone',
            ].contains(e.key)
            ? e.value.text.trim()
            : int.parse(e.value.text);
      }
      await ref.read(adminRepositoryProvider).updateSettings(settings);
      ref.invalidate(configurationProvider);
      if (mounted) showMessage(context, 'Booking settings saved.');
    } catch (e) {
      if (mounted) showMessage(context, failureMessage(e));
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(_busyProvider);
    final enabledOverride = ref.watch(_enabledOverrideProvider);
    final sameDayOverride = ref.watch(_sameDayOverrideProvider);
    final remindersOverride = ref.watch(_remindersOverrideProvider);
    final savingCode = ref.watch(_savingCode);

    final config = ref.watch(configurationProvider).asData?.value;
    if (!loaded && config != null) {
      loaded = true;
      final data = config.toMap();
      for (final e in fields.entries) {
        e.value.text = e.key == 'openingTime' || e.key == 'closingTime'
            ? VisitClock.timeLabel('${data[e.key]}')
            : '${data[e.key]}';
      }
    }
    final user = ref.watch(authProvider).asData?.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (user?.admin == true) ...[
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppText('Set today’s booking passcode'),
                const SizedBox(height: 8),
                const AppText(
                  'Share this code with visitors. It expires at midnight in Kerala. Saving a new code replaces the current one immediately.',
                ),
                const SizedBox(height: 12),
                ref
                    .watch(_savedPasscodeProvider)
                    .when(
                      skipLoadingOnRefresh: false,
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppText('Could not load the saved passcode.'),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(_savedPasscodeProvider),
                            child: const AppText('Try again'),
                          ),
                        ],
                      ),
                      data: (current) {
                        if (current == null) {
                          return const AppText('No passcode set for today.');
                        }
                        final code = current.passcode;
                        if (code == null) {
                          return const AppText(
                            'Today’s passcode is active. Save it again to display it here.',
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppText('Current booking passcode'),
                            SelectableText(
                              code,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ],
                        );
                      },
                    ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('admin-confirmation-code'),
                  controller: confirmationCodeController,
                  enabled: !savingCode,
                  maxLength: 32,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(
                    label: AppText('New booking passcode'),
                  ),
                ),
                FilledButton(
                  onPressed: savingCode ? null : savePasscode,
                  child: const AppText('Save today’s passcode'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (!SanctuaryLayout.mobile(context) &&
            config != null &&
            user?.can('slots') == true) ...[
          AdminDateHours(config: config),
          const SizedBox(height: 24),
        ],
        SurfaceCard(
          child: LocalizedForm(
            formKey: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!SanctuaryLayout.mobile(context) &&
                    ref.watch(authProvider).asData?.value?.admin == true) ...[
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            openDestination(context, '/admin/khadims'),
                        icon: const Icon(Icons.manage_accounts),
                        label: const AppText('Manage Khadim accounts'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('settings-edit-home-notice'),
                        onPressed: () =>
                            openDestination(context, '/admin/notices'),
                        icon: const Icon(Icons.campaign_outlined),
                        label: const AppText('Edit important visit notice'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                if (!SanctuaryLayout.mobile(context)) ...[
                  AppText(
                    'Default booking configuration',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  const AppText(
                    'These defaults apply to dates without custom hours. Use Hours for a specific date to change one day without changing these defaults. Changes that conflict with confirmed bookings or active reservations are blocked. Default capacity applies to new slots; use Slots & closures to update existing slots.',
                  ),
                  const SizedBox(height: 24),
                ],
                LayoutBuilder(
                  builder: (context, c) {
                    final cols =
                        c.maxWidth > 700 ||
                            (SanctuaryLayout.mobile(context) &&
                                c.maxWidth >=
                                    MediaQuery.textScalerOf(context).scale(260))
                        ? 2
                        : 1;
                    return Wrap(
                      spacing: 20,
                      runSpacing: 20,
                      children: [
                        for (final e in definitions.entries)
                          SizedBox(
                            width: (c.maxWidth - 20 * (cols - 1)) / cols,
                            child: TextFormField(
                              style: SanctuaryLayout.inputStyle(context),
                              controller: fields[e.key],
                              decoration: InputDecoration(
                                label: AppText(e.value.$1),
                              ),
                              validator: (v) {
                                if ([
                                  'locationUrl',
                                  'contactPhone',
                                ].contains(e.key)) {
                                  return null;
                                }
                                if (v == null || v.trim().isEmpty) {
                                  return tr(context, 'This value is required.');
                                }
                                if ([
                                  'openingTime',
                                  'closingTime',
                                ].contains(e.key)) {
                                  return VisitClock.timeValue(v) != null
                                      ? null
                                      : tr(
                                          context,
                                          'Use h:mm AM/PM, for example 7:00 PM.',
                                        );
                                }
                                if (e.key == 'slotDurationMinutes') {
                                  final minutes = int.tryParse(v.trim());
                                  if (minutes == null ||
                                      minutes < 10 ||
                                      minutes > 120) {
                                    return tr(
                                      context,
                                      'Enter 10 to 120 whole minutes.',
                                    );
                                  }
                                }
                                return int.tryParse(v) == null
                                    ? tr(context, 'Enter a whole number.')
                                    : null;
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const AppText('Open bookings to visitors'),
                  value: enabledOverride ?? config?.bookingEnabled ?? false,
                  onChanged: (v) =>
                      ref.read(_enabledOverrideProvider.notifier).set(v),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const AppText('Allow same-day booking'),
                  value: sameDayOverride ?? config?.allowSameDayBooking ?? true,
                  onChanged: (v) =>
                      ref.read(_sameDayOverrideProvider.notifier).set(v),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const AppText('Send visit reminders'),
                  subtitle: const AppText(
                    'Lead time changes apply to new bookings.',
                  ),
                  value: remindersOverride ?? config?.reminderEnabled ?? true,
                  onChanged: (v) =>
                      ref.read(_remindersOverrideProvider.notifier).set(v),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: AppText(
                    busy ? 'Saving…' : 'Save default configuration',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (SanctuaryLayout.mobile(context) &&
            config != null &&
            user?.can('slots') == true) ...[
          const SizedBox(height: 16),
          AdminDateHours(config: config),
        ],
      ],
    );
  }
}
