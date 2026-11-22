import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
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

  String title(BuildContext context, MaqamVideo video) =>
      video.localizedTitle(AppLanguage.of(context));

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MaqamShortsRail(),
        const SizedBox(height: 24),
        const AppText(
          'MEDIA SANCTUARY ARCHIVE',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1,
            color: HomeColors.muted,
          ),
        ),
        Row(
          children: [
            const Expanded(
              child: AppText(
                'Sanctified Visual Archive',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: MaqamColors.deep,
                ),
              ),
            ),
            IconButton(
              tooltip: tr(context, 'Browse sanctuary recordings'),
              icon: const Icon(Icons.chevron_right),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const AppText('Videos')),
                    body: const PageContainer(child: VideoGallery()),
                  ),
                ),
              ),
            ),
          ],
        ),
        AppText(
          '${videos.length} ${tr(context, 'Videos')}',
          style: const TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 10),
        if (videos.isEmpty)
          const EmptyState(title: 'No recordings available yet.'),
        for (var i = 0; i < videos.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Semantics(
                      button: true,
                      label:
                          '${tr(context, 'Play video')}: ${title(context, videos[i])}',
                      child: InkWell(
                        key: ValueKey('long-video-${videos[i].id}'),
                        onTap: () => setState(() {
                          selected = i;
                          playing = true;
                        }),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            width: 100,
                            height: 90,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                _YouTubeThumbnail(videos[i]),
                                Center(
                                  child: CircleAvatar(
                                    key: i == selected
                                        ? const ValueKey('featured-video-play')
                                        : null,
                                    radius: 17,
                                    backgroundColor: MaqamColors.ivory,
                                    foregroundColor: MaqamColors.forest,
                                    child: const Icon(Icons.play_arrow),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            title(context, videos[i]),
                            key: i == selected
                                ? const ValueKey('featured-video-title')
                                : null,
                            style: const TextStyle(
                              color: MaqamColors.deep,
                              fontSize: 14,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Tooltip(
                            message:
                                '${tr(context, 'Watch on YouTube')}: ${title(context, videos[i])}',
                            child: TextButton.icon(
                              key: i == selected
                                  ? const ValueKey('watch-featured-youtube')
                                  : null,
                              onPressed: () => openYouTube(videos[i]),
                              style: TextButton.styleFrom(
                                backgroundColor: MaqamColors.forest,
                                foregroundColor: MaqamColors.ivory,
                                minimumSize: const Size(44, 36),
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.play_arrow, size: 16),
                              label: const AppText('YouTube'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (selected == i && playing)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: KeyedSubtree(
                        key: ValueKey('youtube-player-${videos[i].id}'),
                        child: youtubePlayer(videos[i].id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class MaqamShortsRail extends StatelessWidget {
  const MaqamShortsRail({super.key, this.linkToMedia = false});
  final bool linkToMedia;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Expanded(
            child: AppText(
              'Moments of faith',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: MaqamColors.deep,
              ),
            ),
          ),
          if (linkToMedia)
            TextButton(
              onPressed: () => context.go('/?section=videos'),
              child: const AppText('Videos'),
            ),
        ],
      ),
      const AppText(
        'Shorts',
        style: TextStyle(fontSize: 13, color: HomeColors.muted),
      ),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 10,
          children: [
            for (final video in maqamVideos.where((v) => v.isShort))
              SizedBox(
                width: 136,
                child: AspectRatio(
                  aspectRatio: 9 / 16,
                  child: GalleryVideoCard(video),
                ),
              ),
          ],
        ),
      ),
    ],
  );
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
