import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme.dart';
import '../../widgets/site.dart';
import 'app_update.dart';

/// A quiet card on Home when a newer build is out. Takes no space otherwise.
class UpdateCard extends ConsumerWidget {
  const UpdateCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(appUpdateProvider).value;
    if (update == null) return const SizedBox.shrink();
    final c = SiteColors.of(context);

    Future<void> download() async {
      final messenger = ScaffoldMessenger.of(context);
      var opened = false;
      try {
        opened = await launchUrl(
          update.apkUrl,
          mode: LaunchMode.externalApplication,
        );
      } on Exception {
        // Reported below, like a launch that returns false.
      }
      if (!opened) {
        messenger.showSnackBar(
          const SnackBar(content: Text("Couldn't open the download")),
        );
      }
    }

    return Padding(
      padding: kPagePadding.copyWith(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Update available',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                'A newer version of CastCasket is ready to download.',
                style: TextStyle(color: c.muted, fontSize: 14, height: 1.4),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  children: [
                    TextButton(
                      onPressed: () =>
                          ref.read(appUpdateProvider.notifier).snooze(),
                      style: TextButton.styleFrom(foregroundColor: c.muted),
                      child: const Text('Not now'),
                    ),
                    TextButton(
                      onPressed: download,
                      child: const Text('Download'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
