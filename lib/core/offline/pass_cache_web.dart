import 'package:web/web.dart' as web;

const _key = 'keekkott.savedPasses';

String? readPassCache() {
  try {
    return web.window.localStorage.getItem(_key);
  } catch (_) {
    return null;
  }
}

void writePassCache(String? value) {
  try {
    if (value == null) {
      web.window.localStorage.removeItem(_key);
    } else {
      web.window.localStorage.setItem(_key, value);
    }
  } catch (_) {
    /* Passes still load online when storage is unavailable. */
  }
}
