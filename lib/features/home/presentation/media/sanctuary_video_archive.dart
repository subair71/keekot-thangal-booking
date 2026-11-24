import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
class SanctuaryVideoArchive extends ConsumerStatefulWidget {
  const SanctuaryVideoArchive({super.key, this.loadThumbnails = true});

  final bool loadThumbnails;

  @override
  ConsumerState<SanctuaryVideoArchive> createState() =>
      _SanctuaryVideoArchiveState();
}

class _SanctuaryVideoArchiveState extends ConsumerState<SanctuaryVideoArchive> {
  final videos = maqamVideos.where((video) => !video.isShort).toList();
  final _selectedProvider = screenValue<int>(0);
  final _playingProvider = screenValue<bool>(false);
  final _shortsProvider = screenValue<bool>(false);
  final shortVideos = maqamVideos.where((v) => v.isShort).toList();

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
    final selected = ref.watch(_selectedProvider);
    final playing = ref.watch(_playingProvider);
    final shorts = ref.watch(_shortsProvider);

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
        const AppText(
          'Sanctified Visual Archive',
          style: TextStyle(
            fontFamily: 'Playfair Display',
            fontSize: 26,
            height: 1.25,
            color: HomeColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MaqamSegments<bool>(
              value: shorts,
              onChanged: (value) {
                ref.read(_shortsProvider.notifier).set(value);
                ref.read(_playingProvider.notifier).set(false);
              },
              children: {
                for (final entry in const [(false, 'Videos'), (true, 'Shorts')])
                  entry.$1: AppText(
                    entry.$2,
                    key: ValueKey('archive-${entry.$2}'),
                    style: const TextStyle(fontSize: 12),
                  ),
              },
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!shorts)
                  Flexible(
                    child: AppText(
                      '${videos.length} ${tr(context, 'Videos')}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                IconButton(
                  tooltip: tr(context, 'Browse sanctuary recordings'),
                  icon: const Icon(Icons.video_library_outlined, size: 20),
                  onPressed: () => context.push('/videos'),
                ),
              ],
            ),
          ],
        ),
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
                                        if (widget.loadThumbnails)
                                          _YouTubeThumbnail(items[i])
                                        else
                                          const ColoredBox(
                                            color: AppColors.forest,
                                          ),
                                        Semantics(
                                          button: true,
                                          label:
                                              '${tr(context, 'Play video')}: ${title(context, items[i])}',
                                          child: InkWell(
                                            key: ValueKey(
                                              'long-video-${items[i].id}',
                                            ),
                                            onTap: () {
                                              ref
                                                  .read(
                                                    _selectedProvider.notifier,
                                                  )
                                                  .set(i);
                                              ref
                                                  .read(
                                                    _playingProvider.notifier,
                                                  )
                                                  .set(true);
                                            },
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
                              padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: AppText(
                                      title(context, items[i]),
                                      key: i == selected
                                          ? const ValueKey(
                                              'featured-video-title',
                                            )
                                          : null,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        height: 1.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    key: i == selected
                                        ? const ValueKey(
                                            'watch-featured-youtube',
                                          )
                                        : null,
                                    tooltip:
                                        '${tr(context, 'Watch on YouTube')}: ${title(context, items[i])}',
                                    onPressed: () => openYouTube(items[i]),
                                    icon: const Icon(
                                      Icons.open_in_new,
                                      size: 18,
                                    ),
                                  ),
                                ],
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
