import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/sanctuary_tokens.dart';
import '../../../../core/localization/app_language.dart';
import 'youtube_player.dart';

/// Shows a lightweight YouTube thumbnail and creates the embedded player only
/// after the visitor taps it.
///
/// An iframe on the web is a platform view: it downloads the YouTube player
/// scripts and makes every scroll frame composite extra canvas layers. Loading
/// it on demand keeps the home page fast.
class YouTubeFacade extends StatefulWidget {
  const YouTubeFacade(this.videoId, {super.key, this.loop = false});

  final String videoId;
  final bool loop;

  @override
  State<YouTubeFacade> createState() => _YouTubeFacadeState();
}

class _YouTubeFacadeState extends State<YouTubeFacade> {
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    if (_playing) {
      return youtubePlayer(widget.videoId, loop: widget.loop);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final pixelWidth = thumbnailDecodeWidth(
          context,
          constraints.maxWidth,
          max: 480,
        );
        return Semantics(
          button: true,
          label: tr(context, 'Play video'),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => setState(() => _playing = true),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    'https://i.ytimg.com/vi/${widget.videoId}/hqdefault.jpg',
                    cacheWidth: pixelWidth,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: AppColors.emerald),
                  ),
                  const Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: SanctuaryDecor.videoShadeDark,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Pixel width to decode a network thumbnail at, so large sources are not
/// decoded at full resolution for a small card.
int thumbnailDecodeWidth(
  BuildContext context,
  double logicalWidth, {
  required int max,
}) {
  if (!logicalWidth.isFinite || logicalWidth <= 0) return max;
  return (logicalWidth * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(
    1,
    max,
  );
}
