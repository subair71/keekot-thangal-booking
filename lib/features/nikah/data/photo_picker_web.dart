import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' as ui;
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
  input.addEventListener(
    'change',
    ((web.Event _) async {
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
        final immutable = await ui.ImmutableBuffer.fromUint8List(
          buffer.asUint8List(),
        );
        final descriptor = await ui.ImageDescriptor.encoded(immutable);
        if (descriptor.width * descriptor.height > 24000000) {
          descriptor.dispose();
          immutable.dispose();
          throw const FormatException('Choose a smaller photo.');
        }
        final scale =
            400 /
            (descriptor.width > descriptor.height
                ? descriptor.width
                : descriptor.height);
        final codec = await descriptor.instantiateCodec(
          targetWidth: (descriptor.width * scale).round(),
          targetHeight: (descriptor.height * scale).round(),
        );
        final frame = await codec.getNextFrame();
        final png = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        frame.image.dispose();
        codec.dispose();
        descriptor.dispose();
        immutable.dispose();
        final bytes = png!.buffer.asUint8List();
        if (bytes.length > 160000) {
          throw const FormatException('Choose a smaller photo.');
        }
        result.complete(bytes);
      } catch (e, s) {
        if (!result.isCompleted) result.completeError(e, s);
      }
    }).toJS,
  );
  input.click();
  try {
    return await result.future;
  } finally {
    input.remove();
  }
}
