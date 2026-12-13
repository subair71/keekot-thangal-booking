import 'package:keekot_thangal/app/router/mobile_destinations.dart';

import '../../../app/theme/app_theme.dart';

import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/widgets/components.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => PageContainer(
    width: 800,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(
          'Notifications',
          eyebrow: SanctuaryLayout.mobile(context) ? 'Visitor account' : null,
          subtitle: SanctuaryLayout.mobile(context)
              ? null
              : 'Booking confirmations, changes, and visit reminders.',
        ),
        const NotificationOptIn(),
        const SizedBox(height: 24),
        if (SanctuaryLayout.mobile(context))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppText(
              'Recent updates',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        AsyncPanel(
          value: ref.watch(noticesProvider),
          onRetry: () => ref.invalidate(noticesProvider),
          builder: (items) => items.isEmpty
              ? const EmptyState(
                  title: 'You are all caught up',
                  detail: 'New booking updates will appear here.',
                  icon: Icons.notifications_none,
                )
              : Column(
                  children: [
                    for (final n in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: SurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppText(
                                n.title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              AppText(n.body),
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: () async {
                                  try {
                                    await ref
                                        .read(notificationRepositoryProvider)
                                        .markRead(n.id);
                                  } catch (_) {
                                    /* Reading a booking remains possible if the read receipt fails. */
                                  }
                                  if (context.mounted) {
                                    openDestination(
                                      context,
                                      '/booking/${n.bookingId}',
                                    );
                                  }
                                },
                                child: const AppText('View booking'),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    ),
  );
}

class NotificationOptIn extends ConsumerStatefulWidget {
  const NotificationOptIn({super.key});
  @override
  ConsumerState<NotificationOptIn> createState() => _NotificationOptInState();
}

class _NotificationOptInState extends ConsumerState<NotificationOptIn> {
  final _busyProvider = screenValue<bool>(false);
  final _enabledProvider = screenValue<bool>(false);
  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(_busyProvider);
    final enabled = ref.watch(_enabledProvider);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            enabled
                ? 'Booking notifications enabled'
                : SanctuaryLayout.mobile(context)
                ? 'Booking notifications'
                : 'Get your booking confirmation',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          if (SanctuaryLayout.mobile(context))
            const AppText('Receive updates about your visitor pass.')
          else
            const AppText(
              'Enable notifications before confirming your booking to receive an alert on this device. Updates also appear in Notifications.',
            ),
          const SizedBox(height: 8),
          if (!SanctuaryLayout.mobile(context))
            const AppText(
              'On iPhone, add this app to your Home Screen and open it there to enable notifications.',
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: busy || enabled
                ? null
                : () async {
                    ref.read(_busyProvider.notifier).set(true);
                    try {
                      final ok = await ref
                          .read(notificationRepositoryProvider)
                          .enable();
                      if (mounted) {
                        ref.read(_enabledProvider.notifier).set(ok);
                        if (!ok && context.mounted) {
                          showMessage(
                            context,
                            'You can enable notifications later in your browser settings.',
                          );
                        }
                      }
                    } catch (e) {
                      if (context.mounted) {
                        showMessage(context, failureMessage(e));
                      }
                    } finally {
                      if (mounted) ref.read(_busyProvider.notifier).set(false);
                    }
                  },
            icon: const Icon(Icons.notifications_active_outlined),
            label: AppText(
              busy
                  ? 'Enabling…'
                  : enabled
                  ? 'Enabled'
                  : 'Enable notifications',
            ),
          ),
        ],
      ),
    );
  }
}
