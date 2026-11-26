import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

import '../../app/theme/app_theme.dart';
import 'splash_handoff_stub.dart'
    if (dart.library.js_interop) 'splash_handoff_web.dart'
    as platform;

bool _ready = false;
bool _loadingPhoto = false;
bool _deferred = false;

/// Home opens directly on its photograph, including on a cold image cache.
/// Other entry routes and startup errors can show their own surface immediately.
void revealStartupSurface({BuildContext? photoHome}) {
  if (_ready) return;
  if (photoHome == null) {
    _finishHandoff();
    return;
  }
  if (_loadingPhoto) return;
  _loadingPhoto = true;
  final binding = WidgetsBinding.instance;
  if (!kIsWeb && !binding.firstFrameRasterized) {
    binding.deferFirstFrame();
    _deferred = true;
  }
  unawaited(_loadHomeImages(photoHome).whenComplete(_finishHandoff));
}

Future<void> _loadHomeImages(BuildContext context) async {
  final images = Future.wait<void>([
    for (final asset in [AppBrand.mobileHeroImage, AppBrand.officialLogoImage])
      precacheImage(AssetImage(asset), context),
  ]);
  if (kIsWeb) {
    // A stalled network image must not prevent navigation on a cold start.
    await images.timeout(const Duration(seconds: 8), onTimeout: () => []);
  } else {
    await images;
  }
}

void _finishHandoff() {
  if (_ready) return;
  _ready = true;
  final binding = WidgetsBinding.instance;
  if (_deferred) {
    binding.allowFirstFrame();
  }
  platform.revealStartupSurface();
  binding.ensureVisualUpdate();
}
