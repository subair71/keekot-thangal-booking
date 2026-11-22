import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/app_language.dart';
import '../../../../core/widgets/components.dart';
import '../../../../core/widgets/visitor_design.dart';
import '../../data/visitor_copy.dart';
import 'video_catalog.dart';
import 'youtube_player.dart';

class MobileVideoLibrary extends StatefulWidget {
  const MobileVideoLibrary({super.key});
  @override
  State<MobileVideoLibrary> createState() => _MobileVideoLibraryState();
}

class _MobileVideoLibraryState extends State<MobileVideoLibrary> {
  bool shorts = false;
  String? playing;
  Future<void> open(MaqamVideo video) async {
    try {
      if (await launchUrl(
        video.watchUri,
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
    if (mounted) {
      showMessage(context, 'Unable to open YouTube. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = maqamVideos.where((v) => v.isShort == shorts);
    final lang = AppLanguage.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        const AppText(VisitorCopy.videosEyebrow, style: VisitorInk.eyebrow),
        AppText(VisitorCopy.videosTitle, style: VisitorInk.title(24)),
        AppText(
          VisitorCopy.videosSub,
          style: VisitorInk.body(12, VisitorInk.muted),
        ),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: VisitorInk.panel(radius: 26),
          child: Row(
            children: [
              for (final (value, label) in const [
                (false, 'Videos'),
                (true, 'Shorts'),
              ])
                Expanded(
                  child: Semantics(
                    selected: value == shorts,
                    child: TextButton(
                      key: ValueKey('archive-$label'),
                      onPressed: () => setState(() {
                        shorts = value;
                        playing = null;
                      }),
                      style: TextButton.styleFrom(
                        backgroundColor: value == shorts
                            ? VisitorInk.green
                            : Colors.transparent,
                        foregroundColor: value == shorts
                            ? VisitorInk.lightGold
                            : VisitorInk.muted,
                      ),
                      child: Text(
                        '${tr(context, label)} (${maqamVideos.where((v) => v.isShort == value).length})',
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        VisitorEntrance(
          key: ValueKey(shorts),
          child: LayoutBuilder(
            builder: (context, c) {
              final cols =
                  shorts && MediaQuery.textScalerOf(context).scale(12) < 20
                  ? 2
                  : 1;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final v in items)
                    SizedBox(
                      width: (c.maxWidth - (cols - 1) * 8) / cols,
                      child: Container(
                        decoration: VisitorInk.panel(
                          gradient: shorts ? VisitorInk.gradient : null,
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            InkWell(
                              key: ValueKey('long-video-${v.id}'),
                              onTap: () => shorts
                                  ? open(v)
                                  : setState(
                                      () => playing = playing == v.id
                                          ? null
                                          : v.id,
                                    ),
                              child: Flex(
                                direction: shorts
                                    ? Axis.vertical
                                    : Axis.horizontal,
                                crossAxisAlignment: shorts
                                    ? CrossAxisAlignment.start
                                    : CrossAxisAlignment.center,
                                spacing: 10,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: shorts
                                        ? VisitorInk.gold
                                        : VisitorInk.green,
                                    child: Icon(
                                      shorts ? Icons.bolt : Icons.play_arrow,
                                      color: shorts
                                          ? VisitorInk.green
                                          : VisitorInk.gold,
                                    ),
                                  ),
                                  Flexible(
                                    flex: shorts ? 0 : 1,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          v.localizedTitle(lang),
                                          style: VisitorInk.body(
                                            12,
                                            shorts
                                                ? VisitorInk.canvas
                                                : VisitorInk.ink,
                                            FontWeight.w700,
                                          ),
                                        ),
                                        if (!shorts)
                                          Text(
                                            v.localizedTitle(
                                              lang == 'ml' ? 'en' : 'ml',
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: VisitorInk.body(
                                              10.5,
                                              VisitorInk.muted,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (playing == v.id) ...[
                              AspectRatio(
                                aspectRatio: 16 / 9,
                                child: KeyedSubtree(
                                  key: ValueKey('youtube-player-${v.id}'),
                                  child: youtubePlayer(v.id),
                                ),
                              ),
                              TextButton(
                                onPressed: () => open(v),
                                child: const AppText('Open on YouTube'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
