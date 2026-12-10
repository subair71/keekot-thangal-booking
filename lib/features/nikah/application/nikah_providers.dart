import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/widgets/components.dart';
import '../data/nikah_repository.dart';
import '../domain/nikah_models.dart';

final nikahRepositoryProvider = Provider<NikahRepository>((ref) {
  ref.listen(authProvider, (previous, next) {
    if (previous?.asData?.value?.id != next.asData?.value?.id) {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    }
  });
  return FirebaseNikahRepository(
    FirebaseFunctions.instanceFor(region: ref.watch(appConfigProvider).region),
  );
});
String nikahQuery(String operation, [NikahMap data = const {}]) =>
    jsonEncode({'operation': operation, ...data});

// Callable responses are held only while a signed-in screen observes them.
// Refreshes are bounded and suspended in the background. Errors hide old data.
final nikahQueryProvider = StreamProvider.autoDispose.family<NikahMap, String>((
  ref,
  query,
) {
  final user = ref.watch(authProvider).asData?.value;
  ref.listen(authProvider, (previous, next) {
    if (previous?.asData?.value?.id != next.asData?.value?.id) {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    }
  });
  if (user == null) return Stream.value({});
  final repository = ref.watch(nikahRepositoryProvider),
      request = nikahMap(jsonDecode(query));
  final controller = StreamController<NikahMap>();
  Timer? timer;
  var disposed = false, loading = false;
  Future<void> refresh() async {
    if (disposed || loading) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    loading = true;
    try {
      final data = await repository.call(
        request['operation'] as String,
        request,
      );
      if (!disposed) controller.add(data);
    } catch (error, stack) {
      if (!disposed) controller.addError(error, stack);
    } finally {
      loading = false;
      if (!disposed) {
        timer?.cancel();
        timer = Timer(switch (request['operation']) {
          'photo' => const Duration(seconds: 45),
          'dashboard' => const Duration(minutes: 1),
          _ => const Duration(seconds: 15),
        }, refresh);
      }
    }
  }

  final lifecycle = AppLifecycleListener(onResume: refresh);
  ref.onDispose(() {
    disposed = true;
    timer?.cancel();
    lifecycle.dispose();
    unawaited(controller.close());
  });
  unawaited(refresh());
  return controller.stream;
});

class NikahAction extends Notifier<AsyncValue<NikahMap?>> {
  @override
  AsyncValue<NikahMap?> build() {
    ref.watch(authProvider);
    return const AsyncData(null);
  }

  Future<NikahMap?> run(String operation, [NikahMap data = const {}]) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref.read(nikahRepositoryProvider).call(operation, data),
    );
    if (!ref.mounted) return null;
    state = result;
    if (result.hasValue) ref.invalidate(nikahQueryProvider);
    return result.asData?.value;
  }
}

final nikahActionProvider =
    NotifierProvider.autoDispose<NikahAction, AsyncValue<NikahMap?>>(
      NikahAction.new,
    );

class NikahFilters extends Notifier<NikahMap> {
  NikahFilters(String scope);

  @override
  NikahMap build() {
    ref.watch(authProvider);
    return {};
  }

  void set(String key, dynamic value) =>
      state = {...state, key: value, 'cursor': null};
  void cursor(String? value) => state = {...state, 'cursor': value};
  void clear() => state = {'reset': (state['reset'] as int? ?? 0) + 1};
}

final nikahFiltersProvider = NotifierProvider.autoDispose
    .family<NikahFilters, NikahMap, String>(NikahFilters.new);

class NikahEditor extends Notifier<NikahEditorState> {
  int _generation = 0;
  @override
  NikahEditorState build() {
    ref.listen(authProvider, (previous, next) {
      final oldId = previous?.asData?.value?.id;
      if (oldId != null && oldId != next.asData?.value?.id) {
        _generation++;
        state = const NikahEditorState(loading: false);
      }
    });
    return const NikahEditorState();
  }

  Future<void> load({String? profileId, bool adminCreate = false}) async {
    state = const NikahEditorState();
    final generation = ++_generation;
    try {
      final data = adminCreate
          ? <String, dynamic>{}
          : await ref.read(nikahRepositoryProvider).call(
              profileId == null ? 'mine' : 'review',
              {'profileId': ?profileId},
            );
      if (ref.mounted && generation == _generation) {
        state = NikahEditorState(
          profile: nikahMap(data['profile']),
          loading: false,
        );
      }
    } catch (e) {
      if (ref.mounted && generation == _generation) {
        state = NikahEditorState(loading: false, loadError: failureMessage(e));
      }
    }
  }

  void field(String key, dynamic value) {
    final group = nikahPrivateFields.contains(key) || key == 'consent'
        ? 'privateData'
        : 'publicData';
    state = state.copy(
      profile: {
        ...state.profile,
        group: {...nikahMap(state.profile[group]), key: value},
      },
      errors: {...state.errors}..remove(key),
    );
  }

  void preference(String key, dynamic value, bool mandatory) {
    state = state.copy(
      profile: {
        ...state.profile,
        'preferences': {
          ...nikahMap(state.profile['preferences']),
          key: {'value': value, 'mandatory': mandatory},
        },
      },
    );
  }

  void owner(String uid) => state = state.copy(ownerId: uid);
  void ownerConsent(bool value) => state = state.copy(ownerConsent: value);
  bool validate([bool all = false]) {
    final errors = <String, String>{};
    final keys = all
        ? nikahFields.keys
        : state.step < 3
        ? nikahStepFields[state.step]
        : <String>[];
    for (final key in keys) {
      final message = validateNikahField(key, state.field(key));
      if (message != null) errors[key] = message;
    }
    final age = nikahMap(nikahMap(state.profile['preferences'])['age']);
    if ((all || state.step == 3) && age['value'] is Map) {
      final range = nikahMap(age['value']),
          min = int.tryParse('${range['min']}'),
          max = int.tryParse('${range['max']}');
      if (min == null || max == null || min < 18 || max > 120 || min > max) {
        errors['age'] = 'Choose a valid partner age range.';
      }
    }
    if (all && nikahMap(state.profile['privateData'])['consent'] != true) {
      errors['consent'] = 'Consent is required before submitting a profile.';
    }
    state = state.copy(
      errors: errors,
      error: errors.isEmpty ? null : 'Please check the highlighted fields.',
    );
    return errors.isEmpty;
  }

  void next() {
    if (validate()) state = state.copy(step: (state.step + 1).clamp(0, 4));
  }

  void back() => state = state.copy(step: (state.step - 1).clamp(0, 4));
  Future<bool> save({bool submit = false}) async {
    if (state.loading || state.loadError != null || state.busy) return false;
    if (submit && !validate(true)) return false;
    state = state.copy(busy: true);
    final generation = _generation;
    try {
      final result = await ref.read(nikahRepositoryProvider).call('save', {
        ...state.profile,
        'expectedRevision': state.profile['revision'] ?? 0,
        'submit': submit,
        if (state.ownerId.isNotEmpty) 'ownerId': state.ownerId,
        'ownerConsent': state.ownerConsent,
      });
      if (!ref.mounted || generation != _generation) return false;
      state = state.copy(busy: false, profile: {...state.profile, ...result});
      ref.invalidate(nikahQueryProvider);
      return true;
    } catch (e) {
      if (ref.mounted && generation == _generation) {
        state = state.copy(busy: false, error: failureMessage(e));
      }
      return false;
    }
  }
}

final nikahEditorProvider =
    NotifierProvider.autoDispose<NikahEditor, NikahEditorState>(
      NikahEditor.new,
    );

class NikahDialogValues extends Notifier<NikahMap> {
  @override
  NikahMap build() => {};
  void set(String key, dynamic value) => state = {...state, key: value};
}

final nikahDialogProvider =
    NotifierProvider.autoDispose<NikahDialogValues, NikahMap>(
      NikahDialogValues.new,
    );
