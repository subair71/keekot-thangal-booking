import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/state/screen_value.dart';
import '../../../core/utils/visit_clock.dart';
import '../../../core/widgets/components.dart';
import '../../booking/domain/visitor_phone.dart';
import '../data/visitor_history_pdf.dart' deferred as report;
import '../domain/visitor_history_entry.dart';

final _history = FutureProvider.autoDispose
    .family<List<VisitorHistoryEntry>, String>(
      (ref, phone) => ref.watch(adminRepositoryProvider).visitorHistory(phone),
      retry: (_, _) => null,
    );

String? _searchNumber(String input) {
  final value = input.trim();
  if (value.startsWith('+')) return normalizeVisitorPhone(value);
  final digits = value.replaceAll(RegExp(r'[\s()-]'), '');
  return RegExp(r'^\d{10}$').hasMatch(digits) ? '+91$digits' : null;
}

class VisitorHistoryPage extends ConsumerStatefulWidget {
  const VisitorHistoryPage({super.key, this.reportPhone});
  final String? reportPhone;

  @override
  ConsumerState<VisitorHistoryPage> createState() => _VisitorHistoryPageState();
}

class _VisitorHistoryPageState extends ConsumerState<VisitorHistoryPage> {
  final _input = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _number = screenValue<String?>(null);
  final _exporting = screenValue(false);

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _findVisits() {
    if (ref.read(_exporting) || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final phone = _searchNumber(_input.text)!;
    if (ref.read(_number) == phone) ref.invalidate(_history(phone));
    ref.read(_number.notifier).set(phone);
  }

  Future<void> _download(String phone, List<VisitorHistoryEntry> visits) async {
    if (ref.read(_exporting)) return;
    ref.read(_exporting.notifier).set(true);
    try {
      await report.loadLibrary();
      final bytes = await report.visitorHistoryPdf(phone, visits);
      if (!mounted ||
          ref.read(authProvider).asData?.value?.admin != true ||
          (widget.reportPhone ?? ref.read(_number)) != phone) {
        return;
      }
      final lastFour = phone.substring(phone.length - 4);
      await report.saveHistoryPdf(
        bytes,
        'keekkott-visitor-history-$lastFour.pdf',
      );
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not download the PDF. Please try again.');
      }
    } finally {
      if (mounted) ref.read(_exporting.notifier).set(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(authProvider).asData?.value?.admin != true) {
      return const SizedBox.shrink();
    }
    final mobile = SanctuaryLayout.mobile(context);
    final phone = widget.reportPhone ?? ref.watch(_number);
    final result = phone == null ? null : ref.watch(_history(phone));
    final busy = ref.watch(_exporting);
    final visits = result?.asData?.value;
    final style = Theme.of(context).textTheme;
    if (widget.reportPhone != null && result != null) {
      return PageContainer(
        width: 720,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading('Booking history', eyebrow: 'PDF output'),
            AsyncPanel(
              value: result,
              onRetry: () => ref.invalidate(_history(phone!)),
              builder: (rows) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HistoryPreview(phone: phone!, visits: rows),
                  const SizedBox(height: 12),
                  SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText('Document contents', style: style.titleLarge),
                        const SizedBox(height: 6),
                        const AppText(
                          'Each row pairs a dated booking with its recorded visit status.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: busy || rows.isEmpty
                        ? null
                        : () => _download(phone, rows),
                    icon: const Icon(Icons.file_download_outlined),
                    label: AppText(
                      busy ? 'Preparing PDF…' : 'Download history PDF',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return SliverPageContainer(
      width: 720,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (mobile)
                const PageHeading('Visitor history', eyebrow: 'Administration')
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => context.go('/admin'),
                    icon: const Icon(Icons.arrow_back),
                    label: const AppText('Dashboard'),
                  ),
                ),
              if (!mobile) ...[
                AppText('Visitor history', style: style.headlineLarge),
                const SizedBox(height: 18),
              ],
              AppText('Visitor Phone Number', style: style.titleMedium),
              const SizedBox(height: 6),
              LocalizedForm(
                formKey: _form,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _input,
                  builder: (context, value, _) => Semantics(
                    label: tr(context, 'Visitor Phone Number'),
                    child: TextFormField(
                      style: SanctuaryLayout.inputStyle(context),
                      controller: _input,
                      enabled: !busy,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: '98765 43210',
                        prefixIcon: value.text.trimLeft().startsWith('+')
                            ? null
                            : const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 14),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [Text('+91')],
                                ),
                              ),
                      ),
                      validator: (input) => _searchNumber(input ?? '') == null
                          ? tr(
                              context,
                              'Enter 10 digits or an international number starting with +.',
                            )
                          : null,
                      onChanged: (_) => ref.read(_number.notifier).set(null),
                      onFieldSubmitted: (_) => _findVisits(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: busy || result?.isLoading == true
                    ? null
                    : _findVisits,
                icon: const Icon(Icons.search),
                label: AppText(
                  result?.isLoading == true ? 'Searching…' : 'Find bookings',
                ),
              ),
              if (result != null) ...[
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppText('Booking history', style: style.headlineMedium),
                    if (visits != null)
                      Text(
                        '${visits.length} ${tr(context, visits.length == 1 ? 'booking' : 'bookings')}',
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (result.isLoading)
                  const LinearProgressIndicator()
                else if (result.hasError)
                  AppText(failureMessage(result.error!))
                else if (visits!.isEmpty)
                  const SurfaceCard(
                    child: AppText('No bookings found for this number.'),
                  ),
              ],
            ],
          ),
        ),
        if (visits != null && visits.isNotEmpty && !result!.isLoading) ...[
          SliverList.builder(
            itemCount: visits.length,
            itemBuilder: (context, i) => _VisitRow(
              visit: visits[i],
              first: i == 0,
              last: i == visits.length - 1,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        if (mobile) {
                          context.push(
                            '/admin/visitor-history?view=report',
                            extra: phone!,
                          );
                        } else {
                          _download(phone!, visits);
                        }
                      },
                icon: const Icon(Icons.file_download_outlined),
                label: AppText(
                  busy ? 'Preparing PDF…' : 'Download history PDF',
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _VisitRow extends StatelessWidget {
  const _VisitRow({
    required this.visit,
    required this.first,
    required this.last,
  });
  final VisitorHistoryEntry visit;
  final bool first, last;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.parse(visit.date);
    final month = DateFormat.MMM(
      AppLanguage.of(context),
    ).format(date).toUpperCase();
    final style = Theme.of(context).textTheme;
    if (SanctuaryLayout.mobile(context)) {
      final quantity = visit.visitors;
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: SurfaceCard(
          padding: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      visit.reference.isEmpty
                          ? visit.visitorName
                          : visit.reference,
                      style: style.titleMedium,
                    ),
                  ),
                  StatusBadge(
                    visit.statusLabel,
                    neutral: ![
                      'completed',
                      'visited',
                      'confirmed',
                    ].contains(visit.status),
                    danger: visit.status == 'cancelled',
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                [
                  DateFormat.MMMd(AppLanguage.of(context)).format(date),
                  VisitClock.timeLabel(visit.startTime),
                  if (quantity != null)
                    '$quantity ${tr(context, quantity == 1 ? 'visitor' : 'visitors')}',
                ].join(' · '),
                style: style.bodySmall,
              ),
            ],
          ),
        ),
      );
    }
    const radius = Radius.circular(14);
    const edge = BorderSide(color: AppColors.outline);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(
          top: first ? radius : Radius.zero,
          bottom: last ? radius : Radius.zero,
        ),
        border: Border(
          left: edge,
          right: edge,
          top: first ? edge : BorderSide.none,
          bottom: edge,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 9),
            constraints: const BoxConstraints(minWidth: 56),
            decoration: BoxDecoration(
              color: SanctuaryPalette.surfaceWarm,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Text(visit.date.substring(8), style: style.headlineMedium),
                Text(month, style: style.labelSmall),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(visit.visitorName, style: style.titleMedium),
                Text('${date.year} · ${VisitClock.timeLabel(visit.startTime)}'),
                AppText(
                  visit.statusLabel,
                  style: style.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: switch (visit.status) {
                      'cancelled' || 'noShow' => AppColors.error,
                      'confirmed' ||
                      'completed' ||
                      'visited' => AppColors.emerald,
                      _ => AppColors.muted,
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryPreview extends StatelessWidget {
  const _HistoryPreview({required this.phone, required this.visits});
  final String phone;
  final List<VisitorHistoryEntry> visits;
  @override
  Widget build(BuildContext context) => SurfaceCard(
    color: SanctuaryPalette.surfaceMuted,
    padding: 16,
    child: Center(
      child: Container(
        width: 234,
        constraints: const BoxConstraints(minHeight: 250),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: SanctuaryPalette.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppText(
              AppBrand.name,
              uppercase: true,
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 1.3,
                fontWeight: FontWeight.bold,
              ),
            ),
            AppText(
              'Visitor history',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              "${tr(context, 'Visitor phone')} · $phone",
              style: const TextStyle(fontSize: 10),
            ),
            const SizedBox(height: 10),
            for (final visit in visits.take(6)) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat.yMMMd(
                          AppLanguage.of(context),
                        ).format(DateTime.parse(visit.date)),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                    Flexible(
                      child: AppText(
                        visit.statusLabel,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              "${visits.length} ${tr(context, visits.length == 1 ? 'booking' : 'bookings')} · IST",
              style: const TextStyle(fontSize: 10),
            ),
          ],
        ),
      ),
    ),
  );
}
