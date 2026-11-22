import 'package:flutter/foundation.dart';

import 'presentation_platform_stub.dart'
    if (dart.library.js_interop) 'presentation_platform_web.dart'
    as browser;

/// Browsers can expose a desktop host platform alongside a mobile user agent.
TargetPlatform get presentationPlatform =>
    browser.mobileBrowserPlatform ?? defaultTargetPlatform;
