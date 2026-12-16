import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../theme.dart';
import '../../widgets/filter_bar.dart';
import '../../widgets/paged.dart';
import '../../widgets/site.dart';
import 'lists.dart';

/// A whole curated list ("See all").
class ListScreen extends StatelessWidget {
  const ListScreen({super.key, required this.name});

  final ListName name;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const SiteAppBar(),
    body: CuratedListBody(name: name, showHeading: true),
  );
}

/// Every item of a curated list, with filters and endless scroll. The
/// first unfiltered page reuses Home's fetch, so "See all" opens instantly.
class CuratedListBody extends ConsumerStatefulWidget {
  const CuratedListBody({
    super.key,
    required this.name,
    this.showHeading = false,
  });

  final ListName name;
  final bool showHeading;

  @override
  ConsumerState<CuratedListBody> createState() => _CuratedListBodyState();
}

class _CuratedListBodyState extends ConsumerState<CuratedListBody> {
  static const _pageSize = 30;

  TitleFilters _filters = TitleFilters.none;
  late final _loader = PagedLoader<Object, CuratedList>(_fetch);

  Future<PageResult<Object, CuratedList>> _fetch(int page) async {
    final list = await guardApi(
      () => ref
          .read(apiProvider)
          .list(widget.name, page: page, limit: _pageSize, filters: _filters),
    );
    return listPage(list);
  }

  @override
  void initState() {
    super.initState();
    final cached = ref.read(curatedListProvider(widget.name)).value;
    if (cached != null) {
      _loader.seed(listPage(cached));
    } else {
      _loader.refresh();
    }
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  void _setFilters(TitleFilters f) {
    if (f == _filters) return;
    setState(() => _filters = f);
    _loader.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final name = widget.name;
    return ListenableBuilder(
      listenable: _loader,
      builder: (context, _) {
        final first = _loader.first;
        // Older servers send no filters or genres: show no filter bar then.
        final supportsFilters =
            first != null &&
            (first.genres.isNotEmpty ||
                first.paging.limit > 0 ||
                !_filters.isEmpty);
        final total = first?.paging.total ?? 0;
        return PagedListView<Object, CuratedList>(
          loader: _loader,
          itemBuilder: (_, item) => switch (item) {
            final ListTitle t => TitleCard(title: t),
            final ListDeath d => DeathCard(death: d),
            _ => const SizedBox.shrink(),
          },
          header: [
            if (widget.showHeading) ...[
              Text(
                (first?.heading.isNotEmpty ?? false)
                    ? first!.heading
                    : name.label,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              if (first?.description.isNotEmpty ?? false) ...[
                const SizedBox(height: 6),
                Text(
                  first!.description,
                  style: TextStyle(color: c.muted, fontSize: 15, height: 1.4),
                ),
              ],
              const SizedBox(height: 16),
            ],
            if (supportsFilters) ...[
              FilterBar(
                filters: _filters,
                genres: first.genres,
                onChanged: _setFilters,
                padding: EdgeInsets.zero,
                set: name == ListName.recentDeaths
                    ? FilterSet.basic
                    : FilterSet.all,
              ),
              const SizedBox(height: 8),
              Text(
                total == 1 ? '1 match' : '$total matches',
                style: TextStyle(color: c.muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
            ],
          ],
          empty: _NoMatches(
            filtered: !_filters.isEmpty,
            onClear: () => _setFilters(TitleFilters.none),
          ),
        );
      },
    );
  }
}

/// A [CuratedList] as one page of mixed title and death items.
PageResult<Object, CuratedList> listPage(CuratedList list) => (
  items: <Object>[...list.titles, ...list.deaths],
  next: list.paging.hasMore ? list.paging.page + 1 : null,
  meta: list,
);

class _NoMatches extends StatelessWidget {
  const _NoMatches({required this.filtered, required this.onClear});

  final bool filtered;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Text(
            filtered ? 'Nothing matches these filters.' : 'Nothing here yet.',
            style: TextStyle(color: c.muted, fontSize: 15),
          ),
          if (filtered)
            TextButton(onPressed: onClear, child: const Text('Clear filters')),
        ],
      ),
    );
  }
}
