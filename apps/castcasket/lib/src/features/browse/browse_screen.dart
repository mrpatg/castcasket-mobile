import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../router.dart';
import '../../widgets/common.dart';

final curatedListProvider = FutureProvider.family<CuratedList, ListName>(
  (ref, name) => guardApi(() => ref.watch(apiProvider).list(name, limit: 30)),
);

/// Browse tab: every curated list, one tab each.
class BrowseScreen extends StatelessWidget {
  const BrowseScreen({super.key});

  static const _tabs = [
    (ListName.recentDeaths, 'Recent deaths'),
    (ListName.recentLosses, 'Recent losses'),
    (ListName.mostGone, 'Most gone'),
    (ListName.lastOneStanding, 'Last one standing'),
    (ListName.stillHere, 'Still here'),
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Browse'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final t in _tabs) Tab(text: t.$2)],
          ),
        ),
        body: TabBarView(
          children: [for (final t in _tabs) CuratedListView(name: t.$1)],
        ),
      ),
    );
  }
}

/// A scrollable curated list with pull to refresh.
class CuratedListView extends ConsumerWidget {
  const CuratedListView({super.key, required this.name});

  final ListName name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(curatedListProvider(name));
    return AsyncView(
      value: value,
      onRetry: () => ref.invalidate(curatedListProvider(name)),
      data: (list) => RefreshIndicator(
        onRefresh: () => ref.refresh(curatedListProvider(name).future),
        child: ListView(children: curatedListTiles(context, list)),
      ),
    );
  }
}

/// Tiles for a curated list, shared by Browse and Home.
List<Widget> curatedListTiles(
  BuildContext context,
  CuratedList list, {
  int? limit,
}) => [
  for (final d in list.deaths.take(limit ?? list.deaths.length))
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
      onTap: () => context.openDetail(routeFor(MediaKind.person, d.id)),
    ),
  for (final t in list.titles.take(limit ?? list.titles.length))
    ListTile(
      leading: Artwork(url: t.poster, size: 40),
      title: Text(t.year == null ? t.title : '${t.title} (${t.year})'),
      subtitle: Text(
        '${t.alive} alive · ${t.dead} dead'
        '${t.percentDead == null ? '' : ' · ${t.percentDead}% gone'}',
      ),
      onTap: () => context.openDetail(routeFor(t.kind, t.id)),
    ),
];
