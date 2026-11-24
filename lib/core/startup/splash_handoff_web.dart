import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

bool _scheduled = false;

/// Called when the route shell (or startup error page) is mounted. The
/// bootstrap promise may resolve before Firebase or the router is ready.
void revealStartupSurface() {
  if (_scheduled) return;
  _scheduled = true;
  final binding = WidgetsBinding.instance;
  binding.addPostFrameCallback((_) async {
    await binding.waitUntilFirstFrameRasterized;
    web.window.dispatchEvent(web.Event('maqam-surface-ready'));
  });
}
