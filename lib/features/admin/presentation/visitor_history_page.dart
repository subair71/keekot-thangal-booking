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
  const VisitorHistoryPage({super.key});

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
          ref.read(_number) != phone) {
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
    final phone = ref.watch(_number);
    final result = phone == null ? null : ref.watch(_history(phone));
    final busy = ref.watch(_exporting);
    final visits = result?.asData?.value;
    final style = Theme.of(context).textTheme;
    return SliverPageContainer(
      width: 720,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.go('/admin'),
                  icon: const Icon(Icons.arrow_back),
                  label: const AppText('Dashboard'),
                ),
              ),
              AppText('Visitor history', style: style.headlineLarge),
              const SizedBox(height: 18),
              AppText('Visitor Phone Number', style: style.titleMedium),
              const SizedBox(height: 6),
              LocalizedForm(
                formKey: _form,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _input,
                  builder: (context, value, _) => Semantics(
                    label: tr(context, 'Visitor Phone Number'),
                    child: TextFormField(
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
                onPressed: busy ? null : () => _download(phone!, visits),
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
              color: const Color(0xffF9F3E7),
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
