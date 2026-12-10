import '../../../app/theme/app_theme.dart';

import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/mobile_reference.dart';
import '../application/nikah_providers.dart';
import '../domain/nikah_models.dart';
import '../data/photo_picker.dart';
import 'nikah_widgets.dart';

class NikahBrowsePage extends ConsumerWidget {
  const NikahBrowsePage({
    super.key,
    this.matches = false,
    this.filters = false,
  });
  final bool matches, filters;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = nikahFiltersProvider(matches ? 'matches' : 'browse');
    final values = ref.watch(list), filter = ref.read(list.notifier);
    final fields = {...values}
      ..remove('cursor')
      ..remove('sort')
      ..remove('reset');
    final mobile = SanctuaryLayout.mobile(context);
    if (!mobile && !matches) ref.watch(nikahSearchDraftProvider.notifier);
    final matchOwner = matches
        ? nikahMap(
            ref
                .watch(nikahQueryProvider(nikahQuery('mine')))
                .asData
                ?.value['profile'],
          )
        : const <String, dynamic>{};
    if (mobile && filters && !matches) {
      return _MobileDiscoveryFilters(values: values);
    }
    return NikahFrame(
      title: matches ? 'Matching Profiles' : 'Browse Profiles',
      eyebrow: mobile ? (matches ? 'Nikah discovery' : 'Nikah') : null,
      subtitle: matches
          ? mobile
                ? null
                : 'Introductions based on your stated preferences. Required preferences are respected in both directions.'
          : 'Explore approved profiles. Your contact details stay private.',
      children: [
        if (matches)
          NikahData(
            query: nikahQuery('mine'),
            builder: (data) {
              final profile = nikahMap(data['profile']);
              if (profile.isEmpty || profile['status'] == 'draft') {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText(
                      'Submit your profile and preferences to see matches.',
                    ),
                    FilledButton(
                      onPressed: () => context.go('/nikah/register'),
                      child: AppText(
                        profile.isEmpty ? 'Register Profile' : 'Edit profile',
                      ),
                    ),
                  ],
                );
              }
              if (mobile) {
                final prefs = nikahMap(profile['preferences']);
                final age = nikahMap(nikahMap(prefs['age'])['value']);
                final area = nikahMap(prefs['state'])['value'];
                final areas = area is List ? area.join(', ') : '${area ?? ''}';
                final summary = [
                  if (age['min'] != null && age['max'] != null)
                    "${tr(context, 'Age')} ${age['min']}–${age['max']}",
                  if (areas.isNotEmpty) areas,
                ].join(' · ');
                return SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppText(
                        'Current preferences',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (summary.isNotEmpty) Text(summary),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: () => context.go('/nikah/register'),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const AppText('Edit preferences'),
                      ),
                    ],
                  ),
                );
              }
              return Wrap(
                spacing: 8,
                children: [
                  AppText('Profile status'),
                  AppText('${profile['status']}'),
                  TextButton(
                    onPressed: () => context.go('/nikah/register'),
                    child: const AppText('Edit preferences'),
                  ),
                ],
              );
            },
          ),
        if (mobile && !matches)
          OutlinedButton.icon(
            onPressed: () => context.push('/nikah?view=filters'),
            icon: const Icon(Icons.tune),
            label: const AppText('Search & filters'),
          )
        else if (!matches)
          ExpansionTile(
            title: const AppText('Search & filters'),
            initiallyExpanded: MediaQuery.sizeOf(context).width > 900,
            children: [
              LayoutBuilder(
                builder: (context, c) => Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final entry in {
                      'profileId': 'Profile ID',
                      'minAge': 'Minimum age',
                      'maxAge': 'Maximum age',
                      'country': 'Country',
                      'state': 'State',
                      'district': 'District',
                      'gender': 'Gender',
                      'partnerType': 'Seeking',
                      'maritalStatus': 'Marital status',
                      'education': 'Education',
                      'occupation': 'Occupation',
                    }.entries)
                      SizedBox(
                        width: c.maxWidth > 600
                            ? (c.maxWidth - 24) / 3
                            : c.maxWidth,
                        child: TextFormField(
                          style: SanctuaryLayout.inputStyle(context),
                          key: ValueKey(
                            '${entry.key}-${values['reset'] ?? ''}',
                          ),
                          initialValue: '${values[entry.key] ?? ''}',
                          decoration: InputDecoration(
                            labelText: tr(context, entry.value),
                            helperText: tr(
                              context,
                              'Exact value; leave empty for any',
                            ),
                          ),
                          keyboardType: entry.key.endsWith('Age')
                              ? TextInputType.number
                              : TextInputType.text,
                          onFieldSubmitted: (v) => filter.set(entry.key, v),
                          onChanged: (v) => ref
                              .read(nikahSearchDraftProvider.notifier)
                              .set(entry.key, v),
                        ),
                      ),
                  ],
                ),
              ),
              Wrap(
                spacing: 12,
                children: [
                  FilledButton(
                    onPressed: () {
                      for (final e
                          in ref.read(nikahSearchDraftProvider).entries) {
                        filter.set(e.key, e.value);
                      }
                    },
                    child: const AppText('Search'),
                  ),
                  TextButton(
                    onPressed: () {
                      filter.clear();
                      ref.invalidate(nikahSearchDraftProvider);
                    },
                    child: const AppText('Clear filters'),
                  ),
                  DropdownButton<String>(
                    value: '${values['sort'] ?? 'id'}',
                    items: const [
                      DropdownMenuItem(
                        value: 'id',
                        child: AppText('Profile ID order'),
                      ),
                      DropdownMenuItem(
                        value: 'age',
                        child: AppText('Age within this page'),
                      ),
                    ],
                    onChanged: (v) => filter.set('sort', v),
                  ),
                ],
              ),
            ],
          ),
        const SizedBox(height: 16),
        if (!matches ||
            (matchOwner.isNotEmpty && matchOwner['status'] != 'draft'))
          NikahData(
            query: nikahQuery('browse', {
              'filters': fields,
              'matches': matches,
              'cursor': values['cursor'],
              'sort': values['sort'],
            }),
            builder: (data) {
              final items = (data['items'] as List? ?? [])
                  .map(nikahMap)
                  .toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (items.isEmpty)
                    EmptyState(
                      title: matches
                          ? 'No matching profiles on this page'
                          : 'No profiles on this page',
                      icon: matches ? Icons.favorite_border : Icons.search,
                      detail: data['nextCursor'] != null
                          ? 'Check the next page for more profiles.'
                          : matches
                          ? 'You can review your partner preferences.'
                          : fields.values.any((v) => '${v ?? ''}'.isNotEmpty)
                          ? 'Try changing your search filters.'
                          : 'Approved profiles will appear here.',
                    ),
                  if (items.isNotEmpty)
                    LayoutBuilder(
                      builder: (context, c) {
                        final columns = c.maxWidth >= 1000
                            ? 3
                            : c.maxWidth >= 640
                            ? 2
                            : 1;
                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            for (final item in items)
                              SizedBox(
                                width:
                                    (c.maxWidth - 16 * (columns - 1)) / columns,
                                child: NikahProfileCard(item),
                              ),
                          ],
                        );
                      },
                    ),
                  const SizedBox(height: 16),
                  const AppText(
                    'Results are checked in bounded pages. Ranking and age sorting apply within the current page.',
                  ),
                  Wrap(
                    spacing: 12,
                    children: [
                      if (values['cursor'] != null)
                        TextButton(
                          onPressed: () => filter.cursor(null),
                          child: const AppText('First page'),
                        ),
                      if (data['nextCursor'] != null)
                        FilledButton(
                          onPressed: () =>
                              filter.cursor(data['nextCursor'] as String),
                          child: const AppText('Next page'),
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
}

final nikahSearchDraftProvider =
    NotifierProvider.autoDispose<NikahDialogValues, NikahMap>(
      NikahDialogValues.new,
    );

class _MobileDiscoveryFilters extends ConsumerWidget {
  const _MobileDiscoveryFilters({required this.values});
  final NikahMap values;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(nikahSearchDraftProvider);
    final filter = ref.read(nikahFiltersProvider('browse').notifier);
    Widget field(String key, String label) => TextFormField(
      style: SanctuaryLayout.inputStyle(context),
      key: ValueKey('$key-${values['reset'] ?? ''}'),
      initialValue: '${draft[key] ?? values[key] ?? ''}',
      decoration: InputDecoration(labelText: tr(context, label)),
      keyboardType: key.endsWith('Age')
          ? TextInputType.number
          : TextInputType.text,
      onChanged: (value) =>
          ref.read(nikahSearchDraftProvider.notifier).set(key, value),
    );
    Widget pair(Widget first, Widget second) => LayoutBuilder(
      builder: (context, c) =>
          c.maxWidth < MediaQuery.textScalerOf(context).scale(250)
          ? Column(children: [first, const SizedBox(height: 10), second])
          : Row(
              children: [
                Expanded(child: first),
                const SizedBox(width: 10),
                Expanded(child: second),
              ],
            ),
    );
    return PageContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeading('Search & filters', eyebrow: 'Nikah discovery'),
          field('profileId', 'Profile ID'),
          const SizedBox(height: 10),
          pair(field('minAge', 'Minimum age'), field('maxAge', 'Maximum age')),
          const SizedBox(height: 10),
          pair(field('country', 'Country'), field('district', 'District')),
          const SizedBox(height: 10),
          SurfaceCard(
            padding: 0,
            child: ExpansionTile(
              title: const AppText('More filters'),
              childrenPadding: const EdgeInsets.all(12),
              children: [
                for (final e in {
                  'state': 'State',
                  'gender': 'Gender',
                  'partnerType': 'Seeking',
                  'maritalStatus': 'Marital status',
                  'education': 'Education',
                  'occupation': 'Occupation',
                }.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: field(e.key, e.value),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SanctuaryChoices<String>(
            options: const {
              'id': 'Profile ID order',
              'age': 'Age within this page',
            },
            value: '${draft['sort'] ?? values['sort'] ?? 'id'}',
            onChanged: (v) =>
                ref.read(nikahSearchDraftProvider.notifier).set('sort', v),
          ),
          const SizedBox(height: 12),
          pair(
            OutlinedButton(
              onPressed: () {
                filter.clear();
                ref.invalidate(nikahSearchDraftProvider);
              },
              child: const AppText('Clear filters'),
            ),
            FilledButton.icon(
              onPressed: () {
                for (final e in draft.entries) {
                  filter.set(e.key, e.value);
                }
                context.go('/nikah');
              },
              icon: const Icon(Icons.search),
              label: const AppText('Search'),
            ),
          ),
        ],
      ),
    );
  }
}

class NikahMyProfilePage extends ConsumerWidget {
  const NikahMyProfilePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => NikahFrame(
    title: 'My Profile',
    eyebrow: SanctuaryLayout.mobile(context) ? 'Nikah account' : null,
    children: [
      const NikahActionError(),
      NikahData(
        query: nikahQuery('mine'),
        builder: (data) {
          final p = nikahMap(data['profile']);
          if (p.isEmpty) {
            return EmptyState(
              title: 'Begin your introduction',
              detail:
                  'Create a profile, choose your preferences and submit it for admin approval.',
              action: FilledButton(
                onPressed: () => context.go('/nikah/register'),
                child: const AppText('Register Profile'),
              ),
            );
          }
          void edit() => context.go('/nikah/register');
          void matches() => context.go('/nikah/matches');
          final VoidCallback? add = ref.watch(nikahActionProvider).isLoading
              ? null
              : () async {
                  try {
                    final bytes = await pickNikahPhoto();
                    if (bytes == null || !context.mounted) return;
                    await ref
                        .read(nikahActionProvider.notifier)
                        .run('photoSave', {
                          'profileId': p['profileId'],
                          'expectedRevision': p['revision'],
                          'base64': base64Encode(bytes),
                        });
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: AppText('$e')));
                    }
                  }
                };
          void remove() =>
              ref.read(nikahActionProvider.notifier).run('photoSave', {
                'profileId': p['profileId'],
                'expectedRevision': p['revision'],
                'remove': true,
              });
          void toggle() =>
              ref.read(nikahActionProvider.notifier).run('activity', {
                'profileId': p['profileId'],
                'expectedRevision': p['revision'],
                'active': p['active'] != true,
              });
          Future<void> delete() async {
            final decision = await nikahDecision(
              context,
              title: 'Delete your Nikah profile?',
            );
            if (decision != null && context.mounted) {
              await ref.read(nikahActionProvider.notifier).run('activity', {
                'profileId': p['profileId'],
                'expectedRevision': p['revision'],
                'action': 'delete',
                'confirm': true,
              });
            }
          }

          if (SanctuaryLayout.mobile(context)) {
            final public = nikahMap(p['publicData']);
            final photo = '${p['photoId'] ?? ''}'.isNotEmpty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NikahProfileIdentity(
                        public,
                        profileId: '${p['profileId']}',
                        photo: photo,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        children: [
                          StatusBadge(
                            '${p['status']}',
                            neutral: p['status'] != 'approved',
                          ),
                          StatusBadge(
                            p['active'] == true ? 'Active' : 'Paused',
                            neutral: p['active'] != true,
                          ),
                        ],
                      ),
                      if ('${p['moderationReason'] ?? ''}'.isNotEmpty)
                        Text('${p['moderationReason']}'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SurfaceCard(
                  padding: 2,
                  child: Column(
                    children: [
                      MobileInfoRow(
                        Icons.edit_outlined,
                        'Edit profile or preferences',
                        onTap: edit,
                      ),
                      const Divider(height: 1),
                      MobileInfoRow(
                        Icons.add_photo_alternate_outlined,
                        'Add or replace photo',
                        onTap: add,
                      ),
                      if (photo) ...[
                        const Divider(height: 1),
                        MobileInfoRow(
                          Icons.image_not_supported_outlined,
                          'Remove photo',
                          onTap: remove,
                        ),
                      ],
                      const Divider(height: 1),
                      MobileInfoRow(
                        Icons.pause_circle_outline,
                        p['active'] == true
                            ? 'Pause visibility'
                            : 'Resume visibility',
                        onTap: toggle,
                      ),
                      const Divider(height: 1),
                      MobileInfoRow(
                        Icons.delete_outline,
                        'Delete profile',
                        onTap: delete,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const MobileCallout(
                  'After an edit',
                  'Changing displayed information or a photo hides the profile until it is approved again. Private preference changes do not require reapproval.',
                  icon: Icons.visibility_outlined,
                ),
                TextButton(
                  onPressed: matches,
                  child: const AppText('Matching Profiles'),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${p['profileId']}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Wrap(
                      spacing: 12,
                      children: [
                        const AppText('Profile status'),
                        AppText('${p['status']}'),
                        AppText(p['active'] == true ? 'Active' : 'Paused'),
                      ],
                    ),
                    if ('${p['moderationReason'] ?? ''}'.isNotEmpty)
                      Text('${p['moderationReason']}'),
                    const SizedBox(height: 18),
                    Text('${nikahMap(p['publicData'])['displayName'] ?? ''}'),
                    if ('${p['photoId'] ?? ''}'.isNotEmpty)
                      NikahPhoto('${p['profileId']}', size: 160),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton(
                    onPressed: edit,
                    child: const AppText('Edit profile or preferences'),
                  ),
                  OutlinedButton(
                    onPressed: matches,
                    child: const AppText('Matching Profiles'),
                  ),
                  OutlinedButton(
                    onPressed: add,
                    child: const AppText('Add or replace photo'),
                  ),
                  if ('${p['photoId'] ?? ''}'.isNotEmpty)
                    OutlinedButton(
                      onPressed: remove,
                      child: const AppText('Remove photo'),
                    ),
                  OutlinedButton(
                    onPressed: toggle,
                    child: AppText(
                      p['active'] == true
                          ? 'Pause visibility'
                          : 'Resume visibility',
                    ),
                  ),
                  TextButton(
                    onPressed: delete,
                    child: const AppText('Delete profile'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const AppText(
                'Changing displayed information or a photo hides the profile until it is approved again. Private preference changes do not require reapproval.',
              ),
              const AppText(
                'Previously viewed or copied information cannot be recalled. Contact permissions are checked again whenever details are opened.',
              ),
            ],
          );
        },
      ),
    ],
  );
}

class NikahDetailPage extends ConsumerWidget {
  const NikahDetailPage({super.key, required this.profileId});
  final String profileId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => NikahFrame(
    title: 'Profile introduction',
    eyebrow: SanctuaryLayout.mobile(context)
        ? "${tr(context, 'Profile')} · $profileId"
        : null,
    children: [
      const NikahActionError(),
      NikahData(
        query: nikahQuery('detail', {'profileId': profileId}),
        builder: (data) {
          final p = nikahMap(data['profile']);
          if (p.isEmpty) {
            return const EmptyState(title: 'This profile is unavailable.');
          }
          final VoidCallback? request = ref.watch(nikahActionProvider).isLoading
              ? null
              : () async {
                  final result = await ref
                      .read(nikahActionProvider.notifier)
                      .run('requestContact', {'profileId': profileId});
                  if (result != null && context.mounted) {
                    context.go('/nikah/contacts');
                  }
                };
          Future<void> block() async {
            final answer = await nikahDecision(
              context,
              title: 'Block this profile?',
            );
            if (answer == null || !context.mounted) return;
            final result = await ref.read(nikahActionProvider.notifier).run(
              'block',
              {'profileId': profileId, 'blocked': true},
            );
            if (result != null && context.mounted) {
              context.go('/nikah');
            }
          }

          Future<void> report() async {
            final answer = await nikahDecision(
              context,
              title: 'Report this profile',
              reason: true,
            );
            if (answer == null || !context.mounted) return;
            final result = await ref.read(nikahActionProvider.notifier).run(
              'report',
              {'profileId': profileId, 'reason': answer['reason']},
            );
            if (result != null && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: AppText('Report sent to the admin queue.'),
                ),
              );
            }
          }

          if (SanctuaryLayout.mobile(context)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NikahProfileIdentity(
                        p,
                        profileId: profileId,
                        photo: p['hasPhoto'] == true,
                      ),
                      const SizedBox(height: 8),
                      const StatusBadge('Admin approved'),
                      const Divider(height: 16),
                      for (final key in ['occupation', 'education', 'district'])
                        if ('${p[key] ?? ''}'.isNotEmpty)
                          DetailRow(nikahFields[key]!, '${p[key]}'),
                    ],
                  ),
                ),
                if ('${p['introduction'] ?? ''}'.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  AppText(
                    'Introduction',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text('${p['introduction']}'),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: request,
                  icon: const Icon(Icons.chat_bubble_outline, size: 16),
                  label: const AppText('Request Contact'),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: block,
                        child: const AppText('Block profile'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: report,
                        child: const AppText('Report profile'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const AppText(
                  'Phones and other private contacts are shared only with permission.',
                  style: TextStyle(fontSize: 11),
                ),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const AppText('Profile details'),
                  children: [
                    for (final key in [
                      'gender',
                      'country',
                      'state',
                      'town',
                      'maritalStatus',
                      'height',
                      'familyIntroduction',
                    ])
                      if ('${p[key] ?? ''}'.isNotEmpty)
                        DetailRow(nikahFields[key]!, '${p[key]}'),
                  ],
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p['hasPhoto'] == true) NikahPhoto(profileId, size: 220),
              const SizedBox(height: 16),
              Text(
                '${p['displayName']}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text('$profileId · ${p['age']}'),
              const AppText('Admin approved'),
              const SizedBox(height: 24),
              for (final key in [
                'gender',
                'country',
                'state',
                'district',
                'town',
                'maritalStatus',
                'education',
                'occupation',
                'height',
                'introduction',
                'familyIntroduction',
              ])
                if ('${p[key] ?? ''}'.isNotEmpty)
                  if (SanctuaryLayout.mobile(context))
                    DetailRow(nikahFields[key] ?? key, '${p[key]}')
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            nikahFields[key]!,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text('${p[key]}'),
                        ],
                      ),
                    ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton(
                    onPressed: request,
                    child: const AppText('Request Contact'),
                  ),
                  OutlinedButton(
                    onPressed: block,
                    child: const AppText('Block profile'),
                  ),
                  TextButton(
                    onPressed: report,
                    child: const AppText('Report profile'),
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

class NikahContactsPage extends ConsumerWidget {
  const NikahContactsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = nikahFiltersProvider('contacts');
    final filters = ref.watch(list),
        controller = ref.read(list.notifier),
        tab = '${filters['tab'] ?? 'incoming'}';
    return NikahFrame(
      title: 'Contact requests',
      children: [
        Wrap(
          spacing: 12,
          children: [
            for (final item in [
              ('incoming', 'Received'),
              ('outgoing', 'Sent'),
              ('blocked', 'Blocked profiles'),
            ])
              OutlinedButton(
                onPressed: () => controller.set('tab', item.$1),
                child: AppText(item.$2),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const NikahActionError(),
        NikahData(
          query: nikahQuery(tab == 'blocked' ? 'blocks' : 'contacts', {
            'incoming': tab == 'incoming',
            'cursor': filters['cursor'],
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
                    padding: const EdgeInsets.only(bottom: 16),
                    child: SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${p['displayName'] ?? p['profileId']}'),
                          if (tab != 'blocked') AppText('${p['status']}'),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              if (tab == 'blocked')
                                OutlinedButton(
                                  onPressed: () => ref
                                      .read(nikahActionProvider.notifier)
                                      .run('block', {
                                        'profileId': p['profileId'],
                                        'blocked': false,
                                      }),
                                  child: const AppText('Unblock'),
                                ),
                              if (tab == 'incoming' &&
                                  p['status'] == 'pending') ...[
                                FilledButton(
                                  onPressed: () async {
                                    final decision = await nikahDecision(
                                      context,
                                      title: 'Share selected contact details?',
                                      share: true,
                                    );
                                    if (decision != null && context.mounted) {
                                      await ref
                                          .read(nikahActionProvider.notifier)
                                          .run('respond', {
                                            'requestId': p['requestId'],
                                            'accept': true,
                                            'fields': decision['fields'],
                                          });
                                    }
                                  },
                                  child: const AppText(
                                    'Accept & choose details',
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => ref
                                      .read(nikahActionProvider.notifier)
                                      .run('respond', {
                                        'requestId': p['requestId'],
                                        'accept': false,
                                      }),
                                  child: const AppText('Decline'),
                                ),
                              ],
                              if (tab == 'outgoing' &&
                                  p['status'] == 'accepted')
                                FilledButton(
                                  onPressed: () => showAdaptiveDialog<void>(
                                    context: context,
                                    barrierDismissible: true,
                                    builder: (_) => MaqamAlertDialog(
                                      title: const AppText(
                                        'Shared contact details',
                                      ),
                                      content: SizedBox(
                                        width: 380,
                                        child: NikahData(
                                          query: nikahQuery('contactRead', {
                                            'requestId': p['requestId'],
                                          }),
                                          builder: (result) => Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              for (final entry in nikahMap(
                                                result['details'],
                                              ).entries)
                                                SelectableText(
                                                  '${tr(context, nikahFields[entry.key] ?? entry.key)}: ${entry.value}',
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          child: const AppText('Close'),
                                        ),
                                      ],
                                    ),
                                  ),
                                  child: const AppText('View shared contacts'),
                                ),
                              if (tab != 'blocked')
                                TextButton(
                                  onPressed: () => context.go(
                                    '/nikah/profiles/${p['profileId']}',
                                  ),
                                  child: const AppText('View profile'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                if (filters['cursor'] != null)
                  TextButton(
                    onPressed: () => controller.cursor(null),
                    child: const AppText('First page'),
                  ),
                if (data['nextCursor'] != null)
                  FilledButton(
                    onPressed: () => controller.cursor('${data['nextCursor']}'),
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
