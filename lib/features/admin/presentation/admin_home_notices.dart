import 'package:keekot_thangal/app/router/mobile_destinations.dart';

import '../../../app/theme/app_theme.dart';

import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../../home/presentation/home_notice_banner.dart';
import '../../notifications/domain/home_notice.dart';

class HomeNoticeShortcut extends StatelessWidget {
  const HomeNoticeShortcut({super.key});

  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          'Important visit notice',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const AppText(
          'Tell visitors about cancellations or changes before they travel.',
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const ValueKey('home-notice-manage'),
          onPressed: () => openDestination(context, '/admin/notices'),
          icon: const Icon(Icons.campaign_outlined),
          label: const AppText('Edit important visit notice'),
        ),
      ],
    ),
  );
}

class AdminHomeNotices extends ConsumerWidget {
  const AdminHomeNotices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider).asData?.value?.admin != true) {
      return const EmptyState(title: 'Staff access is required');
    }
    return AsyncPanel(
      value: ref.watch(configurationProvider),
      onRetry: () => ref.invalidate(configurationProvider),
      builder: (config) => _HomeNoticeEditor(
        key: ValueKey(config.homeNotice?.identity),
        notice: config.homeNotice,
      ),
    );
  }
}

class _HomeNoticeEditor extends ConsumerStatefulWidget {
  const _HomeNoticeEditor({super.key, required this.notice});
  final HomeNotice? notice;

  @override
  ConsumerState<_HomeNoticeEditor> createState() => _HomeNoticeEditorState();
}

class _HomeNoticeEditorState extends ConsumerState<_HomeNoticeEditor> {
  final form = GlobalKey<FormState>();
  late final TextEditingController reason;
  late final _dayProvider = screenValue<String>(
    widget.notice?.visitDate ?? VisitClock.today(),
  );
  final _busyProvider = screenValue<bool>(false);

  @override
  void initState() {
    super.initState();
    reason = TextEditingController(text: widget.notice?.reason ?? '');
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> chooseDate() async {
    final today = DateTime.parse(VisitClock.today());
    final last = today.add(const Duration(days: 365));
    final selected = DateTime.parse(ref.read(_dayProvider));
    final picked = await pickMaqamDate(
      context: context,
      firstDate: today,
      lastDate: last,
      initialDate: selected.isBefore(today)
          ? today
          : selected.isAfter(last)
          ? last
          : selected,
    );
    if (picked != null && mounted) {
      ref.read(_dayProvider.notifier).set(VisitClock.dayKey(picked));
    }
  }

  Future<void> save(bool publish) async {
    if (ref.read(_busyProvider)) return;
    if (publish && !form.currentState!.validate()) return;
    if (publish && ref.read(_dayProvider).compareTo(VisitClock.today()) < 0) {
      showMessage(context, 'Choose today or a future visit date.');
      return;
    }
    ref.read(_busyProvider.notifier).set(true);
    try {
      final repository = ref.read(adminRepositoryProvider);
      if (publish) {
        await repository.publishHomeNotice(
          HomeNotice(
            visitDate: ref.read(_dayProvider),
            reason: reason.text.trim(),
            active: true,
          ),
        );
      } else {
        await repository.hideHomeNotice();
      }
      if (!mounted) return;
      ref.invalidate(configurationProvider);
      showMessage(
        context,
        publish ? 'Home notice published.' : 'Home notice hidden.',
      );
    } catch (error) {
      if (mounted) showMessage(context, failureMessage(error));
    } finally {
      if (mounted) ref.read(_busyProvider.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = ref.watch(_dayProvider);
    final busy = ref.watch(_busyProvider);

    final current = widget.notice;
    final visible =
        current?.visibleAt(ref.read(homeNoticeClockProvider)()) == true;
    final mobile = SanctuaryLayout.mobile(context);
    final fields = LocalizedForm(
      formKey: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!mobile) ...[
            AppText(
              'Important visit notice',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            const AppText(
              'Publish a date and reason in a visible banner on the visitor home screen.',
            ),
            const SizedBox(height: 12),
            const AppText(
              'Update affected bookings in Bookings and availability in Slots & closures.',
            ),
            const SizedBox(height: 20),
            AppText(
              visible
                  ? 'Currently visible on Home'
                  : current?.active == true
                  ? 'Notice expired'
                  : 'No active home notice',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (visible) ...[
              const SizedBox(height: 12),
              HomeNoticeCard(notice: current!, animate: false),
            ],
            const SizedBox(height: 24),
          ],
          const AppText('Affected visit date'),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey('home-notice-date'),
              onPressed: busy ? null : chooseDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: AppText(VisitClock.dayLabel(day)),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            style: SanctuaryLayout.inputStyle(context),
            key: const ValueKey('home-notice-reason'),
            controller: reason,
            enabled: !busy,
            maxLines: mobile ? 3 : 4,
            maxLength: 500,
            decoration: InputDecoration(
              label: AppText(
                mobile
                    ? 'Reason shown to visitors'
                    : 'Reason / notice for visitors',
              ),
              counterText: mobile ? '' : null,
              alignLabelWithHint: true,
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter the reason visitors should see.'
                : null,
          ),
          const SizedBox(height: 12),
          if (!mobile)
            const AppText(
              'Visible immediately after publishing, until the end of the affected date in India time. You can hide it earlier.',
            ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: reason,
            builder: (context, value, _) => value.text.trim().isEmpty
                ? const SizedBox.shrink()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 24),
                      AppText(
                        'Banner preview',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      HomeNoticeCard(
                        notice: HomeNotice(
                          visitDate: day,
                          reason: value.text.trim(),
                          active: true,
                        ),
                        animate: false,
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          Builder(
            builder: (context) {
              final actions = <Widget>[
                FilledButton.icon(
                  key: const ValueKey('home-notice-publish'),
                  onPressed: busy ? null : () => save(true),
                  icon: const Icon(Icons.publish_outlined),
                  label: AppText(
                    busy
                        ? 'Saving…'
                        : (current?.active == true
                              ? 'Update notice'
                              : 'Publish notice'),
                  ),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('home-notice-hide'),
                  onPressed: busy || current?.active != true
                      ? null
                      : () => save(false),
                  icon: const Icon(Icons.visibility_off_outlined),
                  label: const AppText('Hide notice'),
                ),
              ];
              return mobile
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        actions.first,
                        const SizedBox(height: 6),
                        actions.last,
                        const SizedBox(height: 8),
                        const AppText(
                          'Visible immediately after publishing, until the end of the affected date in India time. You can hide it earlier.',
                          style: TextStyle(fontSize: 11),
                        ),
                      ],
                    )
                  : Wrap(spacing: 12, runSpacing: 12, children: actions);
            },
          ),
        ],
      ),
    );
    return mobile ? fields : SurfaceCard(child: fields);
  }
}
