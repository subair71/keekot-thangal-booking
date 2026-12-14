import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connectivity_stub.dart'
    if (dart.library.js_interop) 'connectivity_web.dart'
    as platform;

/// `true` while the device reports a network connection. Browsers report this
/// through `navigator.onLine`; other platforms are treated as online and rely
/// on normal request errors.
final onlineProvider = StreamProvider<bool>((ref) async* {
  yield platform.currentlyOnline();
  yield* platform.onlineChanges();
});

extension OnlineRef on WidgetRef {
  bool get isOnline => watch(onlineProvider).asData?.value ?? true;
}
