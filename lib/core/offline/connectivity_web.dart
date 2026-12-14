import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool currentlyOnline() {
  try {
    return web.window.navigator.onLine;
  } catch (_) {
    return true;
  }
}

Stream<bool> onlineChanges() {
  late final StreamController<bool> controller;
  final listener = ((web.Event _) => controller.add(currentlyOnline())).toJS;
  controller = StreamController<bool>(
    onListen: () {
      web.window.addEventListener('online', listener);
      web.window.addEventListener('offline', listener);
    },
    onCancel: () {
      web.window.removeEventListener('online', listener);
      web.window.removeEventListener('offline', listener);
    },
  );
  return controller.stream;
}
