import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

final TargetPlatform? mobileBrowserPlatform = _mobilePlatform(
  web.window.navigator.userAgent,
);

TargetPlatform? _mobilePlatform(String agent) {
  if (RegExp(r'iPhone|iPod|iPad', caseSensitive: false).hasMatch(agent)) {
    return TargetPlatform.iOS;
  }
  if (agent.contains('Android')) return TargetPlatform.android;
  return null;
}
