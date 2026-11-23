import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/widgets/components.dart';
import '../data/sanctuary_content.dart';
import 'sanctuary_heading.dart';

Uri sanctuaryMapUri(String? url) {
  final configured = Uri.tryParse(url ?? '');
  return configured != null && ['https', 'http'].contains(configured.scheme)
      ? configured
      : Uri.parse('https://maps.app.goo.gl/EeBuXUcd7LHgeig17?g_st=ic');
}

Future<void> openSanctuaryLink(BuildContext context, Uri uri) async {
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        context.mounted) {
      showMessage(context, 'Unable to open this link. Please try again.');
    }
  } catch (_) {
    if (context.mounted) {
      showMessage(context, 'Unable to open this link. Please try again.');
    }
  }
}

class SanctuaryLocationCard extends ConsumerWidget {
  const SanctuaryLocationCard({super.key, required this.onContact});
  final VoidCallback onContact;
  static const _small = TextStyle(fontSize: 12, height: 1.55);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = sanctuaryMapUri(
      ref.watch(configurationProvider).asData?.value.locationUrl,
    );
    final content = ref.watch(sanctuaryContentProvider);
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
                onPressed: () => openSanctuaryLink(context, location),
                icon: const Icon(Icons.near_me_outlined, size: 18),
                label: const AppText('Open in Google Maps'),
              ),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => openSanctuaryLink(
                context,
                Uri(scheme: 'mailto', path: content.email),
              ),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
              ),
              child: Row(
                children: [
                  const Icon(Icons.mail_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(content.email, style: _small)),
                ],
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
            TextButton(
              onPressed: onContact,
              child: const AppText('Contact us'),
            ),
          ],
        ),
      ),
    );
  }
}
