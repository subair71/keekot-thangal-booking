import 'package:keekot_thangal/core/state/screen_value.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        showError(context, 'Unable to open YouTube. Please try again.');
      }
    } catch (_) {
      if (mounted) {
        showError(context, 'Unable to open YouTube. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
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
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Semantics(
              header: true,
              child: AppText('Sanctuary videos', style: type.headlineSmall),
            ),
            VideoGalleryLink(
              label: 'View all',
              onOpen: () => ref.read(_playingProvider.notifier).set(false),
            ),
          ],
        ),
        Wrap(
          spacing: 14,
          children: [
            for (final (isShort, label) in const [
              (false, 'Videos'),
              (true, 'Shorts'),
            ])
              Semantics(
                selected: shorts == isShort,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: shorts == isShort
                            ? HomeColors.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 44),
                      foregroundColor: shorts == isShort
                          ? HomeColors.primary
                          : HomeColors.muted,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    onPressed: () {
                      ref.read(_shortsProvider.notifier).set(isShort);
                      ref.read(_playingProvider.notifier).set(false);
                    },
                    child: AppText(label, key: ValueKey('archive-$label')),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final thumbnailWidth = ((constraints.maxWidth - 12) / 2).clamp(
              1.0,
              208.0,
            );
            return SingleChildScrollView(
              key: PageStorageKey(
                'archive-${shorts ? 'shorts' : 'videos'}-scroll',
              ),
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  for (var i = 0; i < items.length; i++)
                    if (shorts)
                      SizedBox(
                        width: 99,
                        child: AspectRatio(
                          aspectRatio: 9 / 16,
                          child: GalleryVideoCard(items[i]),
                        ),
                      )
                    else
                      SizedBox(
                        width: selected == i && playing
                            ? MediaQuery.sizeOf(
                                    context,
                                  ).width.clamp(180.0, 320.0) *
                                  .9
                            : thumbnailWidth,
                        child: SurfaceCard(
                          padding: 0,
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
                                          if (widget.loadThumbnails &&
                                              items[i] == maqamVideos.first)
                                            Image.asset(
                                              AppBrand.mobileHeroImage,
                                              cacheWidth:
                                                  (thumbnailWidth *
                                                          MediaQuery.devicePixelRatioOf(
                                                            context,
                                                          ))
                                                      .ceil()
                                                      .clamp(1, 480),
                                              fit: BoxFit.cover,
                                              excludeFromSemantics: true,
                                            )
                                          else if (widget.loadThumbnails)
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
                                                      _selectedProvider
                                                          .notifier,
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
                                                    backgroundColor: HomeColors
                                                        .primary
                                                        .withValues(alpha: .85),
                                                    foregroundColor:
                                                        HomeColors.ivory,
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
                                        style: type.titleSmall,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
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
                ],
              ),
            );
          },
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
    cacheWidth: (208 * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(
      1,
      480,
    ),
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
