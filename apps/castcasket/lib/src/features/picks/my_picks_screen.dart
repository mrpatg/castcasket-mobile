import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../widgets/site.dart';

final myPicksProvider = FutureProvider.autoDispose<List<PickListSummary>>(
  (ref) => guardApi(ref.watch(apiProvider).myPicks),
);

/// Home screen for signed-in users.
class MyPicksScreen extends ConsumerWidget {
  const MyPicksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(myPicksProvider);
    return Scaffold(
      appBar: const SiteAppBar(),
      body: AsyncView(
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
                    Center(
                      child: Text('Create one on castcasket.com for now.'),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  children: [
                    const Text(
                      'My picks',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final l in lists) ...[
                      Card(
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
                          onTap: () => context.push('/picks/${l.id}'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
