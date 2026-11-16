import 'package:cloud_functions/cloud_functions.dart';
import '../domain/nikah_models.dart';
import '../../../core/services/firebase_errors.dart';

abstract interface class NikahRepository {
  Future<NikahMap> call(String operation, [NikahMap values = const {}]);
}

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
        return nikahMap(result.data);
      });
}
