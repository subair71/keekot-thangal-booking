import 'package:flutter/widgets.dart';

/// Decode width for an image drawn [fraction] of the screen wide, so phones
/// decode photos at display size instead of their full source resolution.
int screenImageCacheWidth(BuildContext context, {double fraction = 1}) =>
    (MediaQuery.sizeOf(context).width *
            fraction *
            MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(64, 1280);
