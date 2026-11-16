import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../application/nikah_providers.dart';
import '../domain/nikah_models.dart';

class NikahHomeCard extends ConsumerWidget {
  const NikahHomeCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: SurfaceCard(
      color: AppColors.cream,
      padding: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.favorite_border, color: AppColors.emerald, size: 32),
          const SizedBox(height: 12),
          AppText(
            'Nikah / നിക്കാഹ്',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const AppText(
            'A thoughtful beginning. Create your profile and explore introductions with privacy and consent.',
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(
                onPressed: () => context.go('/nikah/register'),
                child: const AppText('Register Profile'),
              ),
              OutlinedButton(
                onPressed: () => context.go('/nikah'),
                child: const AppText('Browse Profiles'),
              ),
              if (ref.watch(authProvider).asData?.value != null)
                TextButton(
                  onPressed: () => context.go('/nikah/my-profile'),
                  child: const AppText('My Nikah Profile'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class NikahFrame extends StatelessWidget {
  const NikahFrame({
    super.key,
    required this.title,
    required this.children,
    this.subtitle = '',
  });
  final String title, subtitle;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => PageContainer(
    width: 1200,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(title, eyebrow: 'Nikah / നിക്കാഹ്', subtitle: subtitle),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in [
              ('Browse Profiles', '/nikah'),
              ('My Profile', '/nikah/my-profile'),
              ('Matching Profiles', '/nikah/matches'),
              ('Contact requests', '/nikah/contacts'),
            ])
              TextButton(
                onPressed: () => context.go(item.$2),
                child: AppText(item.$1),
              ),
          ],
        ),
        const SizedBox(height: 20),
        ...children,
        const SizedBox(height: 24),
        const AppText(
          'Admin approval is a content review. It does not verify identity or guarantee compatibility.',
        ),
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
          child: Center(child: CircularProgressIndicator()),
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
      borderRadius: BorderRadius.circular(16),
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
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (profile['hasPhoto'] == true && !preview)
              NikahPhoto('${profile['profileId']}', size: 64)
            else
              const CircleAvatar(radius: 28, child: Icon(Icons.person_outline)),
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
        Text('${profile['education'] ?? ''} · ${profile['occupation'] ?? ''}'),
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

Future<NikahMap?> nikahDecision(
  BuildContext context, {
  required String title,
  bool reason = false,
  bool share = false,
}) => showDialog<NikahMap>(
  context: context,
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
    return AlertDialog(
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
          child: const AppText('Confirm'),
        ),
      ],
    );
  }
}
