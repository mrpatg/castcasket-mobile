import 'package:castcasket_api/castcasket_api.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/site.dart';
import '../collections/collections.dart';
import '../lists/list_screen.dart';

/// Browse tab: every curated list, one tab each, then collections.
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
      length: _tabs.length + 1,
      child: Scaffold(
        appBar: const SiteAppBar(),
        body: Column(
          children: [
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                for (final t in _tabs) Tab(text: t.$2),
                const Tab(text: 'Collections'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final t in _tabs) CuratedListView(name: t.$1),
                  const CollectionsBody(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A curated list with filters and endless scroll, for a Browse tab.
class CuratedListView extends StatelessWidget {
  const CuratedListView({super.key, required this.name});

  final ListName name;

  @override
  Widget build(BuildContext context) => CuratedListBody(name: name);
}
