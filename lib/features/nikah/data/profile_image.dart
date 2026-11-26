import 'dart:typed_data';
import 'dart:ui' as ui;

Future<Uint8List> prepareProfileImage(Uint8List source) async {
  final immutable = await ui.ImmutableBuffer.fromUint8List(source);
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
  final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
  frame.image.dispose();
  codec.dispose();
  descriptor.dispose();
  immutable.dispose();
  final bytes = png!.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  if (bytes.length > 160000) {
    throw const FormatException('Choose a smaller photo.');
  }
  return bytes;
}
