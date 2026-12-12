import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/site.dart';
import '../lists/lists.dart';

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
        appBar: const SiteAppBar(),
        body: Column(
          children: [
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [for (final t in _tabs) Tab(text: t.$2)],
            ),
            Expanded(
              child: TabBarView(
                children: [for (final t in _tabs) CuratedListView(name: t.$1)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A scrollable curated list of cards, with pull to refresh.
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: curatedListCards(list),
        ),
      ),
    );
  }
}
