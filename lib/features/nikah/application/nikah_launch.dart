import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Controls visitor navigation. The callable enforces settings/nikah.enabled.
final nikahLaunchedProvider = Provider<bool>(
  (ref) => const bool.fromEnvironment('NIKAH_ENABLED', defaultValue: true),
);
