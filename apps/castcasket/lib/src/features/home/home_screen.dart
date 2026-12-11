import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../router.dart';
import '../../widgets/common.dart';

final _listProvider = FutureProvider.family<CuratedList, ListName>(
  (ref, name) => guardApi(() => ref.watch(apiProvider).list(name, limit: 20)),
);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _tabs = [
    (ListName.recentDeaths, 'Recent deaths'),
    (ListName.mostGone, 'Most gone'),
    (ListName.lastOneStanding, 'Last one standing'),
    (ListName.stillHere, 'Still here'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('CastCasket'),
          actions: [
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: 'Search',
              onPressed: () => context.push('/search'),
            ),
            IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip: 'About',
              onPressed: () => context.push('/about'),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabs: [for (final t in _tabs) Tab(text: t.$2)],
          ),
        ),
        body: TabBarView(
          children: [for (final t in _tabs) _ListTab(name: t.$1)],
        ),
      ),
    );
  }
}

class _ListTab extends ConsumerWidget {
  const _ListTab({required this.name});

  final ListName name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_listProvider(name));
    return AsyncView(
      value: value,
      onRetry: () => ref.invalidate(_listProvider(name)),
      data: (list) => RefreshIndicator(
        onRefresh: () => ref.refresh(_listProvider(name).future),
        child: ListView(
          children: [
            for (final d in list.deaths)
              ListTile(
                leading: Artwork(url: d.photo, icon: Icons.person, size: 40),
                title: Text(d.name),
                subtitle: Text(
                  [
                    'Died ${d.died}',
                    if (d.age != null) 'age ${d.age}',
                    ?d.latestTitle,
                  ].join(' · '),
                ),
                onTap: () => context.push(routeFor(MediaKind.person, d.id)),
              ),
            for (final t in list.titles)
              ListTile(
                leading: Artwork(url: t.poster, size: 40),
                title: Text(
                  t.year == null ? t.title : '${t.title} (${t.year})',
                ),
                subtitle: Text(
                  '${t.alive} alive · ${t.dead} dead'
                  '${t.percentDead == null ? '' : ' · ${t.percentDead}% gone'}',
                ),
                onTap: () => context.push(routeFor(t.kind, t.id)),
              ),
          ],
        ),
      ),
    );
  }
}
