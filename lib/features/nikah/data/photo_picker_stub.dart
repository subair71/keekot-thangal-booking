import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'profile_image.dart';

Future<Uint8List?> pickNikahPhoto() async {
  const images = XTypeGroup(
    label: 'Profile photo',
    extensions: ['png', 'jpg', 'jpeg', 'webp'],
    mimeTypes: ['image/png', 'image/jpeg', 'image/webp'],
    uniformTypeIdentifiers: [
      'public.png',
      'public.jpeg',
      'org.webmproject.webp',
    ],
  );
  final image = await openFile(acceptedTypeGroups: [images]);
  if (image == null) return null;
  if (await image.length() > 10000000) {
    throw const FormatException('Choose an image smaller than 10 MB.');
  }
  return prepareProfileImage(await image.readAsBytes());
}
