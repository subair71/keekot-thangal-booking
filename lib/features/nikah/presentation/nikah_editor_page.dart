import '../../../core/widgets/components.dart' show SurfaceCard;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_language.dart';
import '../application/nikah_providers.dart';
import '../domain/nikah_models.dart';
import 'nikah_widgets.dart';
import '../../../app/theme/app_theme.dart';

class NikahEditorPage extends ConsumerStatefulWidget {
  const NikahEditorPage({super.key, this.profileId, this.adminCreate = false});
  final String? profileId;
  final bool adminCreate;
  @override
  ConsumerState<NikahEditorPage> createState() => _NikahEditorPageState();
}

class _NikahEditorPageState extends ConsumerState<NikahEditorPage> {
  @override
  void initState() {
    super.initState();
    scheduleMicrotask(() {
      if (mounted) {
        ref
            .read(nikahEditorProvider.notifier)
            .load(profileId: widget.profileId, adminCreate: widget.adminCreate);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(nikahEditorProvider),
        controller = ref.read(nikahEditorProvider.notifier);
    final mobile = SanctuaryLayout.mobile(context);
    return NikahFrame(
      eyebrow: mobile
          ? 'Nikah · ${state.step + 1} / ${nikahSteps.length}'
          : null,
      title: widget.adminCreate
          ? 'Create a profile for a visitor'
          : widget.profileId != null && mobile
          ? 'Edit profile'
          : SanctuaryLayout.mobile(context)
          ? nikahSteps[state.step]
          : 'Your Nikah profile',
      subtitle: mobile
          ? null
          : 'Save a draft at any step. Your profile appears only after approval.',
      children: [
        if (state.loading)
          const Center(child: CircularProgressIndicator.adaptive())
        else if (state.loadError != null) ...[
          AppText(state.loadError!),
          OutlinedButton(
            onPressed: () => controller.load(
              profileId: widget.profileId,
              adminCreate: widget.adminCreate,
            ),
            child: const AppText('Retry'),
          ),
        ] else ...[
          if (widget.adminCreate) ...[
            const AppText(
              'Link the verified visitor account by its UID. A phone number alone cannot assign ownership.',
            ),
            TextFormField(
              style: SanctuaryLayout.inputStyle(context),
              initialValue: state.ownerId,
              decoration: InputDecoration(
                labelText: tr(context, 'Verified visitor UID'),
              ),
              onChanged: controller.owner,
            ),
            CheckboxListTile(
              title: const AppText(
                'This adult has explicitly consented to profile creation and account linking.',
              ),
              value: state.ownerConsent,
              onChanged: state.busy
                  ? null
                  : (v) => controller.ownerConsent(v == true),
            ),
          ],
          if (mobile)
            Row(
              children: [
                for (var i = 0; i < nikahSteps.length; i++)
                  Expanded(
                    child: Container(
                      height: 5,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: i <= state.step
                            ? SanctuaryPalette.nikah
                            : SanctuaryPalette.nikahLineSoft,
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
              ],
            )
          else
            LinearProgressIndicator(
              value: (state.step + 1) / nikahSteps.length,
            ),
          const SizedBox(height: 16),
          if (!SanctuaryLayout.mobile(context) || widget.adminCreate)
            AppText(
              nikahSteps[state.step],
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          const SizedBox(height: 20),
          if (state.step < 3) ...[
            if (mobile)
              LayoutBuilder(
                builder: (context, c) {
                  final compact =
                      c.maxWidth >= 280 &&
                      MediaQuery.textScalerOf(context).scale(14) < 18;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 12,
                    children: [
                      for (final key in nikahStepFields[state.step].where(
                        (k) => !['height', 'familyIntroduction'].contains(k),
                      ))
                        SizedBox(
                          width:
                              compact &&
                                  [
                                    'country',
                                    'state',
                                    'district',
                                    'town',
                                    'education',
                                    'occupation',
                                    'gender',
                                    'partnerType',
                                  ].contains(key)
                              ? (c.maxWidth - 10) / 2
                              : c.maxWidth,
                          child: _field(context, state, controller, key),
                        ),
                      if (state.step == 1)
                        ExpansionTile(
                          title: const AppText('Optional details'),
                          children: [
                            for (final key in ['height', 'familyIntroduction'])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _field(context, state, controller, key),
                              ),
                          ],
                        ),
                    ],
                  );
                },
              )
            else
              for (final key in nikahStepFields[state.step])
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: _field(context, state, controller, key),
                ),
          ],
          if (state.step == 2)
            const AppText(
              'Phone numbers and full date of birth stay private. Contact details are disclosed only after you accept a request.',
            ),
          if (state.step == 3) ...[
            if (mobile) ...[
              for (final key in ['age', 'district'])
                _PreferenceField(
                  field: key,
                  label: nikahPreferenceFields[key]!,
                ),
              SurfaceCard(
                padding: 0,
                child: ExpansionTile(
                  title: const AppText('Other preferences'),
                  children: [
                    for (final e in nikahPreferenceFields.entries.where(
                      (v) => !['age', 'district'].contains(v.key),
                    ))
                      _PreferenceField(field: e.key, label: e.value),
                  ],
                ),
              ),
            ] else ...[
              const AppText(
                'Leave a preference empty for No preference. Required preferences are never relaxed automatically.',
              ),
              for (final e in nikahPreferenceFields.entries)
                _PreferenceField(field: e.key, label: e.value),
            ],
          ],
          if (state.step == 4) ...[
            NikahProfileCard({
              ...nikahMap(state.profile['publicData']),
              'profileId': state.profile['profileId'] ?? 'Preview',
              'age': nikahAge(state.field('dob')),
            }, preview: true),
            const SizedBox(height: 16),
            for (final key
                in mobile
                    ? ['occupation', 'education', 'town']
                    : [
                        'country',
                        'state',
                        'town',
                        'gender',
                        'partnerType',
                        'maritalStatus',
                        'height',
                        'introduction',
                        'familyIntroduction',
                      ])
              if (state.field(key).isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        nikahFields[key]!,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Text(state.field(key)),
                    ],
                  ),
                ),
            const SizedBox(height: 16),
            const AppText(
              'Photo is optional. You can add or replace it from My Profile after saving. Photo changes require reapproval.',
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const AppText(
                'I consent to processing this profile and showing its discovery information to signed-in visitors after admin approval.',
              ),
              value: nikahMap(state.profile['privateData'])['consent'] == true,
              onChanged: state.busy
                  ? null
                  : (v) => controller.field('consent', v == true),
            ),
          ],
          if (state.error != null)
            AppText(
              state.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (state.errors.isNotEmpty) ...[
            for (final entry in state.errors.entries)
              AppText(
                '${tr(context, nikahFields[entry.key] ?? nikahPreferenceFields[entry.key] ?? 'Consent')}: ${tr(context, entry.value)}',
              ),
          ],
          if (state.busy) const LinearProgressIndicator(),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (state.step > 0)
                OutlinedButton(
                  onPressed: state.busy ? null : controller.back,
                  child: const AppText('Back'),
                ),
              OutlinedButton(
                onPressed: state.busy
                    ? null
                    : () async {
                        if (await controller.save() && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: AppText(
                                ref
                                            .read(nikahEditorProvider)
                                            .profile['status'] ==
                                        'draft'
                                    ? 'Draft saved'
                                    : 'Profile changes saved.',
                              ),
                            ),
                          );
                        }
                      },
                child: const AppText('Save Draft'),
              ),
              FilledButton(
                onPressed: state.busy
                    ? null
                    : () async {
                        if (state.step < 4) {
                          controller.next();
                          return;
                        }
                        if (await controller.save(submit: true) &&
                            context.mounted) {
                          final saved = ref.read(nikahEditorProvider).profile;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: AppText(
                                saved['status'] == 'pending'
                                    ? 'Profile submitted for admin approval.'
                                    : 'Profile changes saved.',
                              ),
                            ),
                          );
                          context.go(
                            widget.adminCreate || widget.profileId != null
                                ? '/admin/nikah/review/${saved['profileId']}'
                                : saved['status'] == 'suspended'
                                ? '/nikah/my-profile'
                                : '/nikah/matches',
                          );
                        }
                      },
                child: AppText(
                  state.step < 4
                      ? 'Continue'
                      : state.profile['status'] == 'suspended'
                      ? 'Save changes'
                      : 'Submit for approval',
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String? mobileCounter(BuildContext context) =>
      SanctuaryLayout.mobile(context) ? '' : null;
  Widget _field(
    BuildContext context,
    NikahEditorState state,
    NikahEditor controller,
    String key,
  ) {
    final options = switch (key) {
      'gender' || 'partnerType' => nikahGenders,
      'maritalStatus' => nikahMaritalStatuses,
      _ => <String>[],
    };
    final decoration = InputDecoration(
      labelText: tr(context, nikahFields[key]!),
      counterText: mobileCounter(context),
      errorText: state.errors[key] == null
          ? null
          : tr(context, state.errors[key]!),
    );
    if (options.isNotEmpty) {
      return DropdownButtonFormField<String>(
        key: ValueKey(key),
        initialValue: options.contains(state.field(key))
            ? state.field(key)
            : null,
        isExpanded: true,
        decoration: decoration,
        items: options
            .map((v) => DropdownMenuItem(value: v, child: AppText(v)))
            .toList(),
        onChanged: state.busy ? null : (v) => controller.field(key, v ?? ''),
      );
    }
    return TextFormField(
      style: SanctuaryLayout.inputStyle(context),
      key: ValueKey(key),
      initialValue: state.field(key),
      enabled: !state.busy,
      decoration: decoration,
      maxLength: key == 'introduction'
          ? 1000
          : key == 'familyIntroduction'
          ? 800
          : 100,
      maxLines: ['introduction', 'familyIntroduction'].contains(key) ? 4 : 1,
      keyboardType: ['phone', 'guardianPhone'].contains(key)
          ? TextInputType.phone
          : key == 'height'
          ? TextInputType.number
          : TextInputType.text,
      onChanged: (v) => controller.field(key, v),
    );
  }
}

class _PreferenceField extends ConsumerWidget {
  const _PreferenceField({required this.field, required this.label});
  final String field, label;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(nikahEditorProvider),
        controller = ref.read(nikahEditorProvider.notifier);
    final p = nikahMap(nikahMap(state.profile['preferences'])[field]),
        value = p['value'],
        mandatory = p['mandatory'] == true;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(label, style: Theme.of(context).textTheme.titleMedium),
          if (field == 'age')
            Row(
              children: [
                for (final key in ['min', 'max'])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: TextFormField(
                        style: SanctuaryLayout.inputStyle(context),
                        initialValue: '${nikahMap(value)[key] ?? ''}',
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr(
                            context,
                            key == 'min' ? 'Minimum age' : 'Maximum age',
                          ),
                          hintText: tr(context, 'No preference'),
                        ),
                        onChanged: (v) {
                          final next = {...nikahMap(value), key: v};
                          controller.preference(
                            field,
                            next.values.every((e) => '$e'.isEmpty) ? '' : next,
                            mandatory,
                          );
                        },
                      ),
                    ),
                  ),
              ],
            )
          else
            TextFormField(
              style: SanctuaryLayout.inputStyle(context),
              initialValue: '$value' == 'null' ? '' : '$value',
              maxLength: 100,
              decoration: InputDecoration(
                hintText: tr(context, 'No preference'),
              ),
              onChanged: (v) => controller.preference(field, v, mandatory),
            ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const AppText('Required preference'),
            value: mandatory,
            onChanged: (v) =>
                controller.preference(field, value ?? '', v == true),
          ),
        ],
      ),
    );
  }
}
