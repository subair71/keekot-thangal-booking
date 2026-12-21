import 'package:cloud_functions/cloud_functions.dart';
import '../domain/nikah_models.dart';
import '../../../core/services/firebase_errors.dart';

abstract interface class NikahRepository {
  Future<NikahMap> call(String operation, [NikahMap values = const {}]);
}

/// Web builds compiled to Wasm decode every number in a callable response as a
/// double (3 arrives as 3.0). Restores whole numbers to int, as on Android.
dynamic nikahWholeNumbers(dynamic value) => switch (value) {
  double() when value.isFinite && value == value.truncateToDouble() =>
    value.toInt(),
  Map() => {
    for (final entry in value.entries)
      entry.key: nikahWholeNumbers(entry.value),
  },
  List() => [for (final item in value) nikahWholeNumbers(item)],
  _ => value,
};

class FirebaseNikahRepository implements NikahRepository {
  const FirebaseNikahRepository(this.functions);
  final FirebaseFunctions functions;
  @override
  Future<NikahMap> call(String operation, [NikahMap values = const {}]) =>
      protect(() async {
        final result = await functions.httpsCallable('nikah').call<dynamic>({
          ...values,
          'operation': operation,
        });
        return nikahMap(nikahWholeNumbers(result.data));
      });
}
