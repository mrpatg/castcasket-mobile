import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers.dart';
import '../../theme.dart';

/// What the app is, where its data comes from and how alive or dead is
/// decided (kept in step with castcasket.com/about), the attribution the API
/// terms require, and links to the privacy policy and terms.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = SiteColors.of(context);
    final site = ref.watch(appConfigProvider).apiBaseUrl;

    Future<void> open(String path) async {
      final messenger = ScaffoldMessenger.of(context);
      final url = '$site$path';
      var opened = false;
      try {
        opened = await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      } on Exception {
        // Reported below, like a launch that returns false.
      }
      if (!opened) {
        messenger.showSnackBar(SnackBar(content: Text("Couldn't open $url")));
      }
    }

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 6),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );
    const body = TextStyle(fontSize: 16, height: 1.5);
    TextSpan status(String text, Color color) => TextSpan(
      text: text,
      style: TextStyle(color: color, fontWeight: FontWeight.w700),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          const Text(
            "Search a show or movie and see the whole cast at once: who's "
            'still with us, who has passed, and how old everyone is.',
            style: body,
          ),
          heading('Where the data comes from'),
          const Text(
            'Titles, cast lists and photos come from The Movie Database '
            '(TMDB). Birth and death dates come from Wikidata, with TMDB as a '
            'backup. Photos without a TMDB picture come from Wikimedia '
            'Commons.',
            style: body,
          ),
          heading('How alive or dead is decided'),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Someone is '),
                status('dead', c.dead),
                const TextSpan(text: " when a death is on record. They're "),
                status('alive', c.alive),
                const TextSpan(
                  text:
                      " when we know when they were born, there's no death "
                      "date, and they'd be 105 or younger. Anyone else is ",
                ),
                status('unknown', c.muted),
                const TextSpan(
                  text:
                      ', and the percentage leaves them out. Records can lag '
                      'behind the news by a day or so, or about a week for '
                      'movies and shows few people open.',
                ),
              ],
            ),
            style: body,
          ),
          const SizedBox(height: 16),
          const Divider(),
          for (final (label, path) in const [
            ('Privacy policy', '/privacy'),
            ('Terms', '/terms'),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(label),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () => open(path),
            ),
          const Divider(),
          const SizedBox(height: 12),
          Text(
            'This product uses the TMDB API but is not endorsed or certified '
            'by TMDB.',
            style: TextStyle(color: c.muted, fontSize: 14, height: 1.4),
          ),
        ],
      ),
    );
  }
}
