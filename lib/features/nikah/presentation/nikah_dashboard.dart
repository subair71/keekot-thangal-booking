import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../application/nikah_providers.dart';
import '../domain/nikah_models.dart';
import 'nikah_widgets.dart';

const nikahQueueLabels = {
  'pending': 'Pending review',
  'approved': 'Approved',
  'draft': 'Draft',
  'rejected': 'Rejected',
  'suspended': 'Suspended',
  'reports': 'Reports',
};

String nikahQueueLocation(String queue, {String? cursor}) => Uri(
  path: '/admin/nikah',
  queryParameters: {'queue': queue, 'cursor': ?cursor},
).toString();

class NikahDashboard extends ConsumerWidget {
  const NikahDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = nikahQueryProvider(nikahQuery('dashboard'));
    final summary = ref.watch(provider);
    final counts = nikahMap(summary.asData?.value['counts']);
    final theme = Theme.of(context).textTheme;
    return ColoredBox(
      color: HomeColors.ivory,
      child: PageContainer(
        width: 760,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (SanctuaryLayout.mobile(context))
              const PageHeading(
                'Profile moderation',
                eyebrow: 'Nikah administration',
              ),
            if (SanctuaryLayout.mobile(context)) ...[
              SurfaceCard(
                color: const Color(0xff714754),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText(
                      'Pending review',
                      style: TextStyle(fontSize: 12, color: Colors.white),
                    ),
                    if (counts['pending'] == 0)
                      const AppText(
                        'No profiles awaiting review',
                        style: TextStyle(color: Colors.white),
                      )
                    else
                      Text(
                        '${counts['pending'] ?? '—'}',
                        style: theme.headlineLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if ((counts['pending'] as int? ?? 0) > 0)
                FilledButton.icon(
                  onPressed: () => context.go(nikahQueueLocation('pending')),
                  icon: const Icon(Icons.fact_check_outlined),
                  label: const AppText('Open pending reviews'),
                ),
            ] else
              _ReviewHeader(pending: counts['pending'] as int?),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: HomeColors.primary,
                side: const BorderSide(color: HomeColors.primary),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => context.go('/admin/nikah/new'),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const AppText(
                'Create a profile for a visitor',
                textAlign: TextAlign.center,
              ),
            ),
            if (summary.hasError)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const AppText('Profile counts unavailable'),
                  TextButton(
                    onPressed: () => ref.invalidate(provider),
                    child: const AppText('Retry'),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.start,
              children: [
                _SectionTitle('Profile status'),
                TextButton.icon(
                  onPressed: () => context.go(nikahQueueLocation('reports')),
                  icon: const Icon(Icons.outlined_flag, size: 19),
                  label: const AppText('Reports'),
                ),
              ],
            ),
            SurfaceCard(
              padding: 0,
              color: Colors.white,
              child: Table(
                border: const TableBorder.symmetric(
                  inside: BorderSide(color: AppColors.outline),
                ),
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    children: [
                      _StatusTile(
                        'approved',
                        counts,
                        Icons.check_circle_outline,
                        AppColors.secondary,
                      ),
                      _StatusTile(
                        'draft',
                        counts,
                        Icons.insert_drive_file_outlined,
                        AppColors.goldText,
                      ),
                    ],
                  ),
                  TableRow(
                    children: [
                      _StatusTile(
                        'rejected',
                        counts,
                        Icons.highlight_off,
                        AppColors.error,
                      ),
                      _StatusTile(
                        'suspended',
                        counts,
                        Icons.pause_circle_outline,
                        HomeColors.muted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!SanctuaryLayout.mobile(context)) ...[
              _SectionTitle('Profile shortcuts'),
              const SizedBox(height: 8),
              SurfaceCard(
                padding: 0,
                color: Colors.white,
                child: Column(
                  children: [
                    for (final shortcut in nikahProfileShortcuts) ...[
                      if (shortcut != nikahProfileShortcuts.first)
                        const Divider(height: 1, indent: 14, endIndent: 14),
                      ListTile(
                        leading: Icon(shortcut.$3, color: HomeColors.emerald),
                        title: AppText(shortcut.$1),
                        trailing: const Icon(Icons.chevron_right, size: 20),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                        ),
                        minVerticalPadding: 8,
                        minTileHeight: 48,
                        onTap: () => context.go(shortcut.$2),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppText(
                nikahApprovalNotice,
                style: theme.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: AppText(
      label,
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: HomeColors.primary,
      ),
    ),
  );
}

class _StatusTile extends StatelessWidget {
  const _StatusTile(this.status, this.counts, this.icon, this.tint);
  final String status;
  final NikahMap counts;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => context.go(nikahQueueLocation(status)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 24, color: tint),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${counts[status] ?? '—'}',
                  style: const TextStyle(
                    fontSize: 23,
                    height: 1.15,
                    color: HomeColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppText(
                  nikahQueueLabels[status]!,
                  style: const TextStyle(
                    color: HomeColors.muted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ReviewHeader extends StatelessWidget {
  const _ReviewHeader({required this.pending});
  final int? pending;

  @override
  Widget build(BuildContext context) {
    const gold = SanctuaryNavigationColors.goldLight;
    final theme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: SanctuaryLayout.mobile(context)
              ? const [Color(0xff714754), Color(0xff65414d)]
              : const [AppColors.forest, HomeColors.primary],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppText(
                        'Nikah / നിക്കാഹ്',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: .6,
                          fontWeight: FontWeight.w700,
                          color: gold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        header: true,
                        child: AppText(
                          'Nikah dashboard',
                          style: theme.headlineMedium?.copyWith(
                            fontSize: 28,
                            height: 1.2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                SvgPicture.string(
                  _rings,
                  width: 64,
                  height: 56,
                  excludeFromSemantics: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: gold, height: 1),
            const SizedBox(height: 6),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.start,
              spacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${pending ?? '—'}',
                      style: theme.headlineLarge?.copyWith(
                        fontSize: 33,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: AppText(
                        pending == 0
                            ? 'No profiles awaiting review'
                            : 'Pending review',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (pending != 0)
                  FilledButton.icon(
                    iconAlignment: IconAlignment.end,
                    style: FilledButton.styleFrom(
                      backgroundColor: HomeColors.ivory,
                      foregroundColor: HomeColors.primary,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => context.go(nikahQueueLocation('pending')),
                    icon: const Icon(Icons.arrow_forward, size: 17),
                    label: const AppText('Review'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const _rings =
      '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 74 60" fill="none"
    stroke="#DFBF6B" stroke-width="2" stroke-linejoin="round">
    <g stroke-width=".7" opacity=".21">
      <path d="m65 0 3 5 6 1-4 5 1 6-6-3-6 3 1-6-4-5 6-1z"/>
      <path d="m72 40 3 5 6 1-4 5 1 6-6-3-6 3 1-6-4-5 6-1z"/>
    </g>
    <circle cx="24" cy="32" r="19"/><circle cx="46" cy="36" r="18"/>
    <path d="m24 13-7-8 3-4h8l3 4zM17 5h14m-10 0 3 8 3-8"/>
  </svg>''';
}
