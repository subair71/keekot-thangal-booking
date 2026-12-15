import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// web/index.html preloads the Firebase JS SDK modules that FlutterFire
/// injects at startup. A dependency upgrade that changes the SDK version would
/// otherwise make those preloads silently download an unused version.
void main() {
  test('Firebase JS SDK preloads match firebase_core_web', () {
    final config =
        jsonDecode(File('.dart_tool/package_config.json').readAsStringSync())
            as Map<String, dynamic>;
    final package = (config['packages'] as List).cast<Map>().firstWhere(
      (p) => p['name'] == 'firebase_core_web',
    );
    final rootUri = package['rootUri'] as String;
    final root = Uri.parse(
      '.dart_tool/package_config.json',
    ).resolve(rootUri.endsWith('/') ? rootUri : '$rootUri/');
    final versionFile = File.fromUri(
      root.resolve('lib/src/firebase_sdk_version.dart'),
    );
    final supported = RegExp(
      r"supportedFirebaseJsSdkVersion\s*=\s*'([^']+)'",
    ).firstMatch(versionFile.readAsStringSync())!.group(1);

    final html = File('web/index.html').readAsStringSync();
    final preloaded = RegExp(
      r'firebasejs/([^/]+)/',
    ).allMatches(html).map((m) => m.group(1)).toSet();
    expect(preloaded, {supported});
  });
}
