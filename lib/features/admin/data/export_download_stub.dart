import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';

Future<void> downloadExport(
  Uint8List bytes,
  String filename,
  String mime,
) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mime)],
      fileNameOverrides: [filename],
      subject: filename,
    ),
  );
}
