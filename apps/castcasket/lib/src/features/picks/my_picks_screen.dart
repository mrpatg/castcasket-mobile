import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../router.dart';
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
      appBar: AppBar(title: const Text('My picks')),
      body: signedIn
          ? const _PicksList()
          : ListView(
              children: const [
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

class _PicksList extends ConsumerWidget {
  const _PicksList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(myPicksProvider);
    return AsyncView(
      value: value,
      onRetry: () => ref.invalidate(myPicksProvider),
      data: (lists) => RefreshIndicator(
        onRefresh: () => ref.refresh(myPicksProvider.future),
        child: lists.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 120),
                  Icon(Icons.playlist_add, size: 56),
                  SizedBox(height: 12),
                  Center(child: Text('No pick lists yet.')),
                  SizedBox(height: 4),
                  Center(child: Text('Create one on castcasket.com for now.')),
                ],
              )
            : ListView(
                children: [
                  for (final l in lists)
                    ListTile(
                      leading: const Icon(Icons.format_list_numbered),
                      title: Text(l.name),
                      subtitle: Text(
                        '${l.count} ${l.count == 1 ? 'person' : 'people'}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.openDetail('/pick/${l.id}'),
                    ),
                ],
              ),
      ),
    );
  }
}
