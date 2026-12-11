import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../auth/session.dart';

final myPicksProvider = FutureProvider.autoDispose<List<PickListSummary>>(
  (ref) => guardApi(ref.watch(apiProvider).myPicks),
);

/// Home screen for signed-in users.
class MyPicksScreen extends ConsumerWidget {
  const MyPicksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(myPicksProvider);
    final user = ref.watch(sessionProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My picks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search',
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.local_fire_department_outlined),
            tooltip: 'Latest',
            onPressed: () => context.push('/'),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (v) {
              if (v == 'about') context.push('/about');
              if (v == 'signout') ref.read(sessionProvider.notifier).signOut();
            },
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text(user?.email ?? '')),
              const PopupMenuItem(value: 'about', child: Text('About')),
              const PopupMenuItem(value: 'signout', child: Text('Sign out')),
            ],
          ),
        ],
      ),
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
                  children: [
                    for (final l in lists)
                      ListTile(
                        leading: const Icon(Icons.format_list_numbered),
                        title: Text(l.name),
                        subtitle: Text(
                          '${l.count} ${l.count == 1 ? 'person' : 'people'}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/picks/${l.id}'),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
