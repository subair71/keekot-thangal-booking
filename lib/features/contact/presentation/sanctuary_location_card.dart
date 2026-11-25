import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../../../core/widgets/mobile_reference.dart';
import '../../home/data/sanctuary_content.dart';
import '../../home/presentation/sanctuary_heading.dart';

Uri _sanctuaryMapUri(String? url) {
  final configured = Uri.tryParse(url ?? '');
  return configured != null && ['https', 'http'].contains(configured.scheme)
      ? configured
      : Uri.parse('https://maps.app.goo.gl/EeBuXUcd7LHgeig17?g_st=ic');
}

Future<void> _openLink(
  BuildContext context,
  Uri uri, {
  String failureMessage = 'Unable to open this link. Please try again.',
}) async {
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        context.mounted) {
      showMessage(context, failureMessage);
    }
  } catch (_) {
    if (context.mounted) {
      showMessage(context, failureMessage);
    }
  }
}

class SanctuaryLocationCard extends ConsumerWidget {
  const SanctuaryLocationCard({super.key});
  static const _small = TextStyle(fontSize: 12, height: 1.55);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = _sanctuaryMapUri(
      ref.watch(configurationProvider).asData?.value.locationUrl,
    );
    final content = ref.watch(sanctuaryContentProvider);
    if (SanctuaryLayout.mobile(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(
                  'Keekkott Bungalow',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const AppText(
                  'Chavakkad, Thrissur District, Kerala 680506, India.',
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => _openLink(context, location),
                  icon: const Icon(Icons.near_me_outlined),
                  label: const AppText('Open in Google Maps'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SurfaceCard(
            padding: 4,
            child: Column(
              children: [
                MobileInfoRow(
                  Icons.mail_outline,
                  'Email the Maqam',
                  detail: 'Open email app',
                  onTap: () => _openLink(
                    context,
                    Uri(scheme: 'mailto', path: content.email),
                  ),
                ),
                const Divider(height: 1),
                MobileInfoRow(
                  Icons.support_agent,
                  'Khadim desk',
                  detail: content.assistanceHours,
                ),
              ],
            ),
          ),
        ],
      );
    }
    return DecoratedBox(
      decoration: HomeColors.card(),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/brand/stitch/map.jpg',
                    cacheWidth: (48 * MediaQuery.devicePixelRatioOf(context))
                        .ceil()
                        .clamp(1, 512),
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SanctuaryHeading(
                        'SANCTUARY LOCATION',
                        'Keekkott Bungalow',
                        '',
                      ),
                      AppText(
                        'Chavakkad, Thrissur District, Kerala 680506, India.',
                        style: _small,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _openLink(context, location),
                icon: const Icon(Icons.near_me_outlined, size: 18),
                label: const AppText('Open in Google Maps'),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.mail_outline,
                  size: 18,
                  color: AppColors.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(child: SelectableText(content.email, style: _small)),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _openLink(
                  context,
                  Uri(scheme: 'mailto', path: content.email),
                  failureMessage:
                      'Please copy the email address into your email app.',
                ),
                child: const AppText('Open email app'),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.support_agent,
                  size: 18,
                  color: AppColors.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppText(content.assistanceHours, style: _small),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
