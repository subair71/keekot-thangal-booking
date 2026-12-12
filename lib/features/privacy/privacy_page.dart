import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context) {
    Future<void> open(Uri uri) async {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Contact keekkottbungalowonline@gmail.com for help.'),
          ),
        );
      }
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Privacy and account deletion',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        ListTile(
          title: const Text('Privacy policy'),
          leading: const Icon(Icons.privacy_tip_outlined),
          onTap: () =>
              open(Uri.https('www.keekkottbungalow.com', '/app-privacy.html')),
        ),
        ListTile(
          title: const Text('Request account and data deletion'),
          subtitle: const Text(
            'Send a request to the Maqam. You can also request deletion after uninstalling the app.',
          ),
          leading: const Icon(Icons.manage_accounts_outlined),
          onTap: () => open(
            Uri.https('www.keekkottbungalow.com', '/account-deletion.html'),
          ),
        ),
        const SelectableText('Contact: keekkottbungalowonline@gmail.com'),
      ],
    );
  }
}
