import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../application/nikah_providers.dart';
import '../domain/nikah_models.dart';
import 'nikah_widgets.dart';
import 'nikah_dashboard.dart';

class NikahAdminPage extends ConsumerWidget {
  const NikahAdminPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = GoRouterState.of(context).uri.queryParameters;
    final status = query['queue'];
    final title = nikahQueueLabels[status];
    if (status == null || title == null) return const NikahDashboard();
    final cursor = query['cursor'];
    return NikahFrame(
      title: title,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go('/admin/nikah'),
            icon: const Icon(Icons.arrow_back),
            label: const AppText('Nikah dashboard'),
          ),
        ),
        const NikahActionError(),
        NikahData(
          query: nikahQuery(status == 'reports' ? 'reports' : 'queue', {
            'status': status,
            'cursor': cursor,
          }),
          builder: (data) {
            final items = (data['items'] as List? ?? []).map(nikahMap).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (items.isEmpty)
                  const EmptyState(title: 'Nothing to show yet'),
                for (final p in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${p['displayName'] ?? p['profileId']}'),
                          Text('${p['profileId']}'),
                          if (status == 'reports') Text('${p['reason']}'),
                          Wrap(
                            spacing: 12,
                            children: [
                              FilledButton(
                                onPressed: () => context.go(
                                  Uri(
                                    path:
                                        '/admin/nikah/review/${p['profileId']}',
                                    queryParameters: query,
                                  ).toString(),
                                ),
                                child: const AppText('Review profile'),
                              ),
                              if (status == 'reports')
                                TextButton(
                                  onPressed: () async {
                                    final answer = await nikahDecision(
                                      context,
                                      title: 'Resolve report',
                                      reason: true,
                                    );
                                    if (answer != null && context.mounted) {
                                      await ref
                                          .read(nikahActionProvider.notifier)
                                          .run('resolveReport', {
                                            'reportId': p['reportId'],
                                            'reason': answer['reason'],
                                          });
                                    }
                                  },
                                  child: const AppText('Resolve report'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                if (cursor != null)
                  TextButton(
                    onPressed: () => context.go(nikahQueueLocation(status)),
                    child: const AppText('First page'),
                  ),
                if (data['nextCursor'] != null)
                  FilledButton(
                    onPressed: () => context.go(
                      nikahQueueLocation(
                        status,
                        cursor: '${data['nextCursor']}',
                      ),
                    ),
                    child: const AppText('Next page'),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class NikahReviewPage extends ConsumerWidget {
  const NikahReviewPage({super.key, required this.profileId});
  final String profileId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => NikahFrame(
    title: 'Review profile',
    children: [
      const NikahActionError(),
      NikahData(
        query: nikahQuery('review', {'profileId': profileId}),
        builder: (data) {
          final p = nikahMap(data['profile']);
          if (p.isEmpty) {
            return const EmptyState(title: 'This profile is unavailable.');
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(profileId, style: Theme.of(context).textTheme.titleLarge),
              Wrap(
                spacing: 8,
                children: [
                  const AppText('Revision'),
                  Text('${p['revision']}'),
                  AppText('${p['status']}'),
                  AppText(p['active'] == true ? 'Active' : 'Paused'),
                ],
              ),
              Text('Owner UID: ${p['ownerId']}'),
              Text('Creator UID: ${p['creatorId']}'),
              if ('${p['moderationReason'] ?? ''}'.isNotEmpty)
                Text('${p['moderationReason']}'),
              if ('${p['photoId'] ?? ''}'.isNotEmpty)
                NikahPhoto(profileId, size: 200),
              const SizedBox(height: 20),
              for (final group in ['publicData', 'privateData']) ...[
                AppText(
                  group == 'publicData'
                      ? 'Discovery information'
                      : 'Private information',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final entry in nikahMap(p[group]).entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(nikahFields[entry.key] ?? 'Consent'),
                        SelectableText('${entry.value}'),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              const AppText(
                'Approval applies only to this revision. If the owner edits it, review the updated information before approving.',
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final action in [
                    ('approve', 'Approve'),
                    ('reject', 'Reject'),
                    ('corrections', 'Request corrections'),
                    ('suspend', 'Suspend'),
                  ])
                    if (action.$1 != 'approve' || p['status'] == 'pending')
                      OutlinedButton(
                        onPressed: ref.watch(nikahActionProvider).isLoading
                            ? null
                            : () async {
                                final decision = await nikahDecision(
                                  context,
                                  title: action.$2,
                                  reason: action.$1 != 'approve',
                                );
                                if (decision != null && context.mounted) {
                                  await ref
                                      .read(nikahActionProvider.notifier)
                                      .run('moderate', {
                                        'profileId': profileId,
                                        'expectedRevision': p['revision'],
                                        'action': action.$1,
                                        'reason': decision['reason'] ?? '',
                                      });
                                }
                              },
                        child: AppText(action.$2),
                      ),
                  TextButton(
                    onPressed: () => context.go('/admin/nikah/edit/$profileId'),
                    child: const AppText('Edit profile'),
                  ),
                  TextButton(
                    onPressed: () {
                      final query = GoRouterState.of(
                        context,
                      ).uri.queryParameters;
                      final queue = query['queue'] ?? 'pending';
                      context.go(
                        nikahQueueLocation(queue, cursor: query['cursor']),
                      );
                    },
                    child: const AppText('Back to queue'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ExpansionTile(
                title: const AppText('Audit trail'),
                children: [
                  NikahData(
                    query: nikahQuery('audit', {
                      'profileId': profileId,
                      'cursor': ref.watch(nikahFiltersProvider)['cursor'],
                    }),
                    builder: (audit) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final event in (audit['items'] as List? ?? []).map(
                          nikahMap,
                        ))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: SelectableText(
                              '${event['action']} · revision ${event['revision']} · ${event['actorId']}\n${DateTime.fromMillisecondsSinceEpoch(event['at'] as int).toLocal()}\n${event['reason']}',
                            ),
                          ),
                        if (audit['nextCursor'] != null)
                          TextButton(
                            onPressed: () => ref
                                .read(nikahFiltersProvider.notifier)
                                .cursor('${audit['nextCursor']}'),
                            child: const AppText('Next page'),
                          ),
                        TextButton(
                          onPressed: () => ref
                              .read(nikahFiltersProvider.notifier)
                              .cursor(null),
                          child: const AppText('First page'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    ],
  );
}
