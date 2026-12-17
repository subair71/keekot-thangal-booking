import 'package:flutter/services.dart';

import '../../app/app_brand.dart';

/// Only immutable bundled artwork and fonts are shared between documents.
enum BookingPdfAsset {
  bodyFont('assets/fonts/PlusJakartaSans.ttf'),
  headingFont('assets/fonts/PlusJakartaSans.ttf'),
  emblem(AppBrand.officialLogoImage);

  const BookingPdfAsset(this.path);
  final String path;

  Future<ByteData> load() =>
      rootBundle.loadStructuredBinaryData<ByteData>(path, (bytes) => bytes);
}
