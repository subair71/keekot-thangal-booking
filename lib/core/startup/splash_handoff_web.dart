import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

bool _scheduled = false;

/// Hand off after the route shell (or startup error page) has submitted a
/// frame. Request one more frame so even a static page reaches the browser
/// compositor without waiting for a batched performance-timings report.
void revealStartupSurface() {
  if (_scheduled) return;
  _scheduled = true;
  final binding = WidgetsBinding.instance;
  binding.addPostFrameCallback((_) {
    binding.addPostFrameCallback((_) {
      web.window.dispatchEvent(web.Event('maqam-surface-ready'));
    });
    binding.scheduleFrame();
  });
}
