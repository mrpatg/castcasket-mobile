import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../router.dart';
import '../../theme.dart';
import '../../widgets/site.dart';
import '../auth/session.dart';
import '../home/home_screen.dart';

final myPicksProvider = FutureProvider.autoDispose<List<PickListSummary>>(
  (ref) => guardApi(ref.watch(apiProvider).myPicks),
);

/// Picks tab. Signed out it explains pick lists and offers sign up.
class MyPicksScreen extends ConsumerWidget {
  const MyPicksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(sessionProvider).value != null;
    return Scaffold(
      appBar: const SiteAppBar(),
      body: signedIn
          ? const _PicksList()
          : ListView(
              padding: const EdgeInsets.only(top: 20),
              children: const [
                _Heading(),
                SizedBox(height: 14),
                SignUpBanner(
                  message:
                      'Pick lists let you choose up to 20 people and watch '
                      'how your picks fare. Sign up to make your first one.',
                ),
              ],
            ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: kPagePadding,
    child: Text(
      'My picks',
      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
    ),
  );
}

class _PicksList extends ConsumerWidget {
  const _PicksList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = SiteColors.of(context);
    final value = ref.watch(myPicksProvider);
    return AsyncView(
      value: value,
      onRetry: () => ref.invalidate(myPicksProvider),
      data: (lists) => RefreshIndicator(
        onRefresh: () => ref.refresh(myPicksProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 32),
          children: [
            const _Heading(),
            const SizedBox(height: 14),
            if (lists.isEmpty) ...[
              const SizedBox(height: 60),
              Icon(Icons.playlist_add, size: 56, color: c.muted),
              const SizedBox(height: 12),
              const Center(child: Text('No pick lists yet.')),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  'Create one on castcasket.com for now.',
                  style: TextStyle(color: c.muted),
                ),
              ),
            ],
            for (final l in lists)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.format_list_numbered),
                    title: Text(
                      l.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${l.count} ${l.count == 1 ? 'person' : 'people'}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.openDetail('/pick/${l.id}'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
