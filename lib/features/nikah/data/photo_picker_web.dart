import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'profile_image.dart';
import 'package:web/web.dart' as web;

Future<Uint8List?> pickNikahPhoto() async {
  final input = web.document.createElement('input') as web.HTMLInputElement;
  input.type = 'file';
  input.accept = 'image/png,image/jpeg,image/webp';
  final result = Completer<Uint8List?>();
  input.addEventListener(
    'cancel',
    ((web.Event _) {
      if (!result.isCompleted) result.complete(null);
    }).toJS,
  );
  Future<void> readSelected() async {
    try {
      final file = input.files?.item(0);
      if (file == null) {
        result.complete(null);
        return;
      }
      if (file.size > 10000000) {
        throw const FormatException('Choose an image smaller than 10 MB.');
      }
      final buffer = (await file.arrayBuffer().toDart).toDart;
      final bytes = await prepareProfileImage(buffer.asUint8List());
      result.complete(bytes);
    } catch (e, s) {
      if (!result.isCompleted) result.completeError(e, s);
    }
  }

  input.addEventListener(
    'change',
    ((web.Event _) {
      unawaited(readSelected());
    }).toJS,
  );
  input.click();
  try {
    return await result.future;
  } finally {
    input.remove();
  }
}
