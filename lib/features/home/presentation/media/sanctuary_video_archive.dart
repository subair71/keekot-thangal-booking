import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/widgets/components.dart';
import 'video_catalog.dart';
import 'video_gallery.dart';
import 'youtube_player.dart';

/// Uses the same curated long-form catalogue as the existing video gallery.
/// No sample walkthrough titles, durations or chapter timestamps are attached
/// to unrelated recordings. Every player has a direct YouTube fallback link.
class SanctuaryVideoArchive extends StatefulWidget {
  const SanctuaryVideoArchive({super.key});

  @override
  State<SanctuaryVideoArchive> createState() => _SanctuaryVideoArchiveState();
}

class _SanctuaryVideoArchiveState extends State<SanctuaryVideoArchive> {
  final videos = maqamVideos.where((video) => !video.isShort).toList();
  int selected = 0;
  bool playing = false;
  bool shorts = false;
  final shortVideos = maqamVideos.where((v) => v.isShort).toList();

  String title(BuildContext context, MaqamVideo video) =>
      AppLanguage.of(context) == 'ml'
      ? video.title
      : video.englishTitle ?? video.title;

  Future<void> openYouTube(MaqamVideo video) async {
    try {
      final opened = await launchUrl(
        video.watchUri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        showMessage(context, 'Unable to open YouTube. Please try again.');
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Unable to open YouTube. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) {
      return const EmptyState(title: 'No recordings available yet.');
    }
    final items = shorts ? shortVideos : videos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          'MEDIA SANCTUARY ARCHIVE',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
            color: HomeColors.muted,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const AppText(
              'Sanctified Visual Archive',
              style: TextStyle(
                fontFamily: 'Playfair Display',
                fontSize: 26,
                height: 1.25,
                color: HomeColors.primary,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: const Color(0xFFECEEEB),
                border: Border.all(color: HomeColors.outline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Wrap(
                  children: [
                    for (final entry in [(false, 'Videos'), (true, 'Shorts')])
                      Semantics(
                        selected: shorts == entry.$1,
                        child: TextButton(
                          key: ValueKey('archive-${entry.$2}'),
                          onPressed: () => setState(() {
                            shorts = entry.$1;
                            playing = false;
                          }),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: const StadiumBorder(),
                            backgroundColor: shorts == entry.$1
                                ? HomeColors.primary
                                : Colors.transparent,
                            foregroundColor: shorts == entry.$1
                                ? Colors.white
                                : HomeColors.muted,
                          ),
                          child: AppText(
                            entry.$2,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (!shorts) ...[
          const AppText(
            'Full-length videos from Keekkott Bungalow Online',
            style: TextStyle(fontSize: 13, color: HomeColors.muted),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Expanded(
                child: AppText(
                  'Full-length recordings',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              AppText(
                '${videos.length} ${tr(context, 'Videos')}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        SingleChildScrollView(
          key: PageStorageKey('archive-${shorts ? 'shorts' : 'videos'}-scroll'),
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              for (var i = 0; i < items.length; i++)
                if (shorts)
                  SizedBox(
                    width: 132,
                    child: AspectRatio(
                      aspectRatio: 9 / 16,
                      child: GalleryVideoCard(items[i]),
                    ),
                  )
                else
                  SizedBox(
                    width:
                        MediaQuery.sizeOf(
                          context,
                        ).width.clamp(180, 320).toDouble() *
                        .9,
                    child: DecoratedBox(
                      decoration: HomeColors.card(),
                      child: Material(
                        type: MaterialType.transparency,
                        borderRadius: BorderRadius.circular(24),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AspectRatio(
                              aspectRatio: 16 / 9,
                              child: selected == i && playing
                                  ? KeyedSubtree(
                                      key: ValueKey(
                                        'youtube-player-${items[i].id}',
                                      ),
                                      child: youtubePlayer(items[i].id),
                                    )
                                  : Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        _YouTubeThumbnail(items[i]),
                                        Semantics(
                                          button: true,
                                          label:
                                              '${tr(context, 'Play video')}: ${title(context, items[i])}',
                                          child: InkWell(
                                            key: ValueKey(
                                              'long-video-${items[i].id}',
                                            ),
                                            onTap: () => setState(() {
                                              selected = i;
                                              playing = true;
                                            }),
                                            child: Center(
                                              child: IgnorePointer(
                                                child: CircleAvatar(
                                                  key: i == selected
                                                      ? const ValueKey(
                                                          'featured-video-play',
                                                        )
                                                      : null,
                                                  backgroundColor:
                                                      HomeColors.ivory,
                                                  foregroundColor:
                                                      HomeColors.primary,
                                                  child: const Icon(
                                                    Icons.play_arrow,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const AppText(
                                    'YouTube · Full video',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: HomeColors.muted,
                                    ),
                                  ),
                                  AppText(
                                    title(context, items[i]),
                                    key: i == selected
                                        ? const ValueKey('featured-video-title')
                                        : null,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                key: i == selected
                                    ? const ValueKey('watch-featured-youtube')
                                    : null,
                                onPressed: () => openYouTube(items[i]),
                                icon: const Icon(Icons.open_in_new, size: 16),
                                label: const AppText(
                                  'Watch on YouTube',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const AppText('Videos')),
                body: const PageContainer(child: VideoGallery()),
              ),
            ),
          ),
          icon: const Icon(Icons.video_library_outlined, size: 18),
          label: const AppText('Browse sanctuary recordings'),
        ),
      ],
    );
  }
}

class _YouTubeThumbnail extends StatelessWidget {
  const _YouTubeThumbnail(this.video);
  final MaqamVideo video;
  @override
  Widget build(BuildContext context) => Image.network(
    video.thumbnailUrl,
    fit: BoxFit.cover,
    excludeFromSemantics: true,
    webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
    errorBuilder: (_, _, _) => const ColoredBox(
      color: AppColors.forest,
      child: Center(
        child: Icon(
          Icons.video_library_outlined,
          color: AppColors.mintStrong,
          size: 32,
        ),
      ),
    ),
  );
}
