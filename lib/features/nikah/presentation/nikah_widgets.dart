import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

export 'nikah_home_card.dart' show NikahHomeCard;

import 'dart:convert';
import '../../../app/theme/app_theme.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../application/nikah_providers.dart';
import '../domain/nikah_models.dart';

const nikahProfileShortcuts = [
  ('Browse profiles', '/nikah', Icons.people_outline),
  ('My profile', '/nikah/my-profile', Icons.person_outline),
  ('Matching profiles', '/nikah/matches', Icons.link),
  ('Contact requests', '/nikah/contacts', Icons.mail_outline),
];

const nikahRose = SanctuaryPalette.nikah;
const nikahRoseTint = SanctuaryPalette.nikahTintSoft;

final nikahTileStyle = OutlinedButton.styleFrom(
  foregroundColor: nikahRose,
  backgroundColor: nikahRoseTint,
  minimumSize: const Size(0, 48),
  side: const BorderSide(color: SanctuaryPalette.nikahLine),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(SanctuaryRadius.md),
  ),
);

final nikahOutlineStyle = OutlinedButton.styleFrom(
  foregroundColor: nikahRose,
  side: const BorderSide(color: nikahRose),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(SanctuaryRadius.md),
  ),
);

const nikahApprovalNotice =
    'Admin approval is a content review. It does not verify identity or guarantee compatibility.';

class NikahFrame extends StatelessWidget {
  const NikahFrame({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.eyebrow,
    this.insetHeading = false,
  });
  final bool insetHeading;
  final String title;
  final String? subtitle, eyebrow;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => PageContainer(
    width: 1200,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!insetHeading || !SanctuaryLayout.mobile(context))
          PageHeading(
            title,
            eyebrow: eyebrow ?? 'Nikah / നിക്കാഹ്',
            subtitle: subtitle,
          ),
        if (SanctuaryLayout.mobile(context) && title == 'Browse profiles')
          // A quiet row of Nikah shortcuts.
          DecoratedBox(
            decoration: BoxDecoration(
              color: nikahRoseTint,
              borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  for (final item in [
                    (
                      'Register profile',
                      '/nikah/register',
                      Icons.person_add_outlined,
                    ),
                    ...nikahProfileShortcuts.skip(1),
                  ])
                    OutlinedButton.icon(
                      onPressed: () => context.go(item.$2),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: nikahRose,
                        backgroundColor: Colors.transparent,
                        side: BorderSide.none,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            SanctuaryRadius.md,
                          ),
                        ),
                      ),
                      icon: Icon(item.$3, size: 18, color: nikahRose),
                      label: AppText(
                        item.$1,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          )
        else if (!SanctuaryLayout.mobile(context))
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in nikahProfileShortcuts)
                TextButton(
                  onPressed: () => context.go(item.$2),
                  child: AppText(item.$1),
                ),
            ],
          ),
        if (!SanctuaryLayout.mobile(context) || title == 'Browse profiles')
          const SizedBox(height: 20),
        ...children,
        if (!SanctuaryLayout.mobile(context)) ...[
          const SizedBox(height: 24),
          const AppText(nikahApprovalNotice),
        ],
      ],
    ),
  );
}

class NikahData extends ConsumerWidget {
  const NikahData({super.key, required this.query, required this.builder});
  final String query;
  final Widget Function(NikahMap) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(nikahQueryProvider(query))
      .when(
        skipLoadingOnRefresh: false,
        skipLoadingOnReload: false,
        skipError: false,
        loading: () => const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator.adaptive()),
        ),
        error: (e, _) => SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText('Unable to load this information'),
              const SizedBox(height: 8),
              AppText(failureMessage(e)),
              const AppText(
                'Check your connection or sign in again, then retry.',
              ),
              TextButton(
                onPressed: () => ref.invalidate(nikahQueryProvider(query)),
                child: const AppText('Retry'),
              ),
            ],
          ),
        ),
        data: builder,
      );
}

class NikahActionError extends ConsumerWidget {
  const NikahActionError({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final action = ref.watch(nikahActionProvider);
    if (action.isLoading) return const LinearProgressIndicator();
    return action.hasError
        ? Padding(
            padding: const EdgeInsets.all(12),
            child: AppText(
              failureMessage(action.error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          )
        : const SizedBox.shrink();
  }
}

class NikahPhoto extends StatelessWidget {
  const NikahPhoto(this.profileId, {super.key, this.size = 96});
  final String profileId;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(SanctuaryRadius.lg),
      child: NikahData(
        query: nikahQuery('photo', {'profileId': profileId}),
        builder: (data) => data['base64'] == null
            ? const Icon(Icons.person_outline, size: 48)
            : Image.memory(
                base64Decode(data['base64'] as String),
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: false,
                semanticLabel: tr(context, 'Profile photo'),
              ),
      ),
    ),
  );
}

class NikahProfileCard extends StatelessWidget {
  const NikahProfileCard(this.profile, {super.key, this.preview = false});
  final NikahMap profile;
  final bool preview;
  @override
  Widget build(BuildContext context) {
    if (!preview && SanctuaryLayout.mobile(context)) {
      return SurfaceCard(
        borderColor: SanctuaryPalette.nikahLine,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NikahProfileIdentity(
              profile,
              profileId: '${profile['profileId']}',
              photo: profile['hasPhoto'] == true,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                const StatusBadge('Admin approved'),
                if ('${profile['state'] ?? ''}'.isNotEmpty)
                  StatusBadge('${profile['state']}', neutral: true),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              [
                profile['occupation'],
                [
                  profile['state'],
                  profile['country'],
                ].whereType<String>().where((v) => v.isNotEmpty).join(', '),
              ].whereType<String>().where((v) => v.isNotEmpty).join(' · '),
              style: const TextStyle(fontSize: 12),
            ),
            if (profile['reasons'] is List &&
                (profile['reasons'] as List).isNotEmpty)
              ExpansionTile(
                dense: true,
                tilePadding: EdgeInsets.zero,
                title: const AppText('Matching details'),
                children: [
                  for (final reason in profile['reasons'] as List)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AppText('$reason'),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () =>
                  context.go('/nikah/profiles/${profile['profileId']}'),
              style: nikahOutlineStyle,
              child: const AppText('View profile'),
            ),
          ],
        ),
      );
    }
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (profile['hasPhoto'] == true && !preview)
                NikahPhoto('${profile['profileId']}', size: 64)
              else
                const CircleAvatar(
                  radius: 28,
                  child: Icon(Icons.person_outline),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${profile['displayName'] ?? ''}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '${profile['profileId'] ?? ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (!preview) const AppText('Admin approved'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('${profile['age'] ?? ''} · ${profile['district'] ?? ''}'),
          const SizedBox(height: 6),
          Text(
            '${profile['education'] ?? ''} · ${profile['occupation'] ?? ''}',
          ),
          if (profile['reasons'] is List) ...[
            const SizedBox(height: 12),
            for (final reason in profile['reasons'] as List) AppText('$reason'),
          ],
          if (!preview) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () =>
                  context.go('/nikah/profiles/${profile['profileId']}'),
              child: const AppText('View profile'),
            ),
          ],
        ],
      ),
    );
  }
}

Future<NikahMap?> nikahDecision(
  BuildContext context, {
  required String title,
  bool reason = false,
  bool share = false,
}) => showAdaptiveDialog<NikahMap>(
  context: context,
  barrierDismissible: true,
  builder: (_) => ProviderScope(
    child: _NikahDecision(title: title, reason: reason, share: share),
  ),
);

class _NikahDecision extends ConsumerWidget {
  const _NikahDecision({
    required this.title,
    required this.reason,
    required this.share,
  });
  final String title;
  final bool reason, share;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final values = ref.watch(nikahDialogProvider),
        controller = ref.read(nikahDialogProvider.notifier);
    final fields = [
      'phone',
      'guardianName',
      'guardianPhone',
    ].where((key) => values[key] == true).toList();
    return MaqamAlertDialog(
      pageTitle: share
          ? 'Share selected details'
          : reason
          ? (title == 'Report this profile' ? 'Report profile' : title)
          : null,
      pageEyebrow: share
          ? 'Contact request'
          : title == 'Resolve report'
          ? 'Nikah moderation'
          : 'Profile safety',
      pageAccent: SanctuaryPalette.nikah,
      title: AppText(title),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (reason)
                TextFormField(
                  style: SanctuaryLayout.inputStyle(context),
                  maxLength: 1000,
                  maxLines: 4,
                  decoration: InputDecoration(labelText: tr(context, 'Reason')),
                  onChanged: (v) => controller.set('reason', v),
                ),
              if (share) ...[
                const AppText(
                  'Choose only the details you want to share with this requester.',
                ),
                for (final key in ['phone', 'guardianName', 'guardianPhone'])
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: AppText(nikahFields[key]!),
                    value: values[key] == true,
                    onChanged: (v) => controller.set(key, v == true),
                  ),
              ],
              if (!reason && !share)
                const AppText('Please confirm this action.'),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const AppText('Cancel'),
        ),
        FilledButton(
          onPressed:
              (reason && '${values['reason'] ?? ''}'.trim().isEmpty) ||
                  (share && fields.isEmpty)
              ? null
              : () => Navigator.pop(context, {
                  ...values,
                  'fields': fields,
                  'confirm': true,
                }),
          child: AppText(
            !SanctuaryLayout.mobile(context)
                ? 'Confirm'
                : share
                ? 'Accept and share'
                : title == 'Resolve report'
                ? 'Resolve report'
                : title == 'Report this profile'
                ? 'Send report'
                : 'Confirm',
          ),
        ),
      ],
    );
  }
}

class NikahProfileIdentity extends StatelessWidget {
  const NikahProfileIdentity(
    this.profile, {
    super.key,
    required this.profileId,
    required this.photo,
  });
  final NikahMap profile;
  final String profileId;
  final bool photo;
  @override
  Widget build(BuildContext context) {
    final name = '${profile['displayName'] ?? ''}'.trim();
    final age =
        int.tryParse('${profile['age'] ?? ''}') ??
        nikahAge('${profile['dob'] ?? ''}');
    return Row(
      children: [
        if (photo)
          ClipOval(child: NikahPhoto(profileId, size: 46))
        else
          CircleAvatar(
            radius: 23,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Text(name.isEmpty ? '•' : name.characters.first),
          ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? profileId : name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                [
                  if (age > 0) '$age ${tr(context, 'years')}',
                  if ('${profile['district'] ?? ''}'.isNotEmpty)
                    '${profile['district']}',
                ].join(' · '),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
