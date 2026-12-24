import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../format.dart';
import '../../providers.dart';
import '../../router.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/filter_bar.dart';
import '../../widgets/paged.dart';
import '../../widgets/report_mistake.dart';

final _personProvider = FutureProvider.autoDispose.family<PersonPage, int>(
  (ref, id) => guardApi(() => ref.watch(apiProvider).person(id)),
);

class PersonScreen extends ConsumerWidget {
  const PersonScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_personProvider(id));
    return Scaffold(
      appBar: AppBar(
        title: Text(value.value?.name ?? ''),
        actions: [
          if (value.value case final p?)
            ReportMenu(kind: ReportKind.person, id: p.id, name: p.name),
        ],
      ),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(_personProvider(id)),
        data: (p) => p.creditCount == null
            ? _ClassicPersonView(person: p)
            : _FilmographyView(key: ValueKey(p.id), person: p),
      ),
    );
  }
}

/// Name, photo, dates, status and biography.
class _PersonHeader extends ConsumerWidget {
  const _PersonHeader({required this.person});

  final PersonPage person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = person;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: Artwork(url: p.photo?.small, icon: Icons.person, size: 64),
          title: Text(p.name, style: Theme.of(context).textTheme.titleLarge),
          subtitle: Text(lifeLine(p)),
          trailing: StatusChip(status: p.status),
        ),
        MissingDetailsNotice(
          warnings: p.warnings,
          onRetry: () => ref.invalidate(_personProvider(p.id)),
          busy: ref.watch(_personProvider(p.id)).isLoading,
        ),
        if (p.biography.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(p.biography, maxLines: 8, overflow: TextOverflow.fade),
          ),
      ],
    );
  }
}

class _CreditTile extends StatelessWidget {
  const _CreditTile({required this.credit});

  final PersonCredit credit;

  @override
  Widget build(BuildContext context) {
    final c = credit;
    return ListTile(
      leading: Artwork(url: c.poster, size: 40),
      title: Text(c.year == null ? c.title : '${c.title} (${c.year})'),
      subtitle: c.character.isEmpty ? null : Text(c.character),
      onTap: () => context.openDetail(routeFor(c.kind, c.id)),
    );
  }
}

/// For servers without the filmography endpoint: known for and recent
/// credits, as before.
class _ClassicPersonView extends StatelessWidget {
  const _ClassicPersonView({required this.person});

  final PersonPage person;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 24),
    children: [
      _PersonHeader(person: person),
      const Divider(),
      for (final c in [...person.knownFor, ...person.recentCredits])
        _CreditTile(credit: c),
    ],
  );
}

/// Header, then the whole filmography with genre chips, movie/show and
/// year filters and a sort, loading more as you scroll (as on the site).
class _FilmographyView extends ConsumerStatefulWidget {
  const _FilmographyView({super.key, required this.person});

  final PersonPage person;

  @override
  ConsumerState<_FilmographyView> createState() => _FilmographyViewState();
}

class _FilmographyViewState extends ConsumerState<_FilmographyView> {
  static const _pageSize = 20;

  TitleFilters _filters = TitleFilters.none;
  CreditSort _sort = CreditSort.popular;

  late final _loader = PagedLoader<PersonCredit, PersonCredits>((page) async {
    final r = await guardApi(
      () => ref
          .read(apiProvider)
          .personCredits(
            widget.person.id,
            filters: _filters,
            sort: _sort,
            page: page,
            limit: _pageSize,
          ),
    );
    return (
      items: r.items,
      next: r.paging.hasMore ? r.paging.page + 1 : null,
      meta: r,
    );
  });

  @override
  void initState() {
    super.initState();
    _loader.refresh();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  void _update({TitleFilters? filters, CreditSort? sort}) {
    setState(() {
      _filters = filters ?? _filters;
      _sort = sort ?? _sort;
    });
    _loader.refresh();
  }

  static String _sortLabel(CreditSort s) => switch (s) {
    CreditSort.popular => 'Most popular',
    CreditSort.newest => 'Newest',
    CreditSort.oldest => 'Oldest',
  };

  Future<void> _pickSort() async {
    final picked = await showModalBottomSheet<CreditSort>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in CreditSort.values)
              ListTile(
                title: Text(_sortLabel(s)),
                trailing: s == _sort ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, s),
              ),
          ],
        ),
      ),
    );
    if (picked != null && picked != _sort) _update(sort: picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final p = widget.person;
    return ListenableBuilder(
      listenable: _loader,
      builder: (context, _) {
        final first = _loader.first;
        final total = first?.paging.total;
        return PagedListView<PersonCredit, PersonCredits>(
          loader: _loader,
          padding: const EdgeInsets.only(bottom: 24),
          itemGap: 0,
          itemBuilder: (_, credit) => _CreditTile(credit: credit),
          header: [
            _PersonHeader(person: p),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Text(
                'Filmography (${p.creditCount})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            FilterBar(
              filters: _filters,
              // The person's own genre counts cover every credit, so the
              // chips stay the same while you filter.
              genres: first?.genres ?? p.genres,
              set: FilterSet.years,
              onChanged: (f) => _update(filters: f),
              trailing: FilterChipButton(
                label: _sortLabel(_sort),
                onTap: _pickSort,
              ),
            ),
            if (!_filters.isEmpty && total != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  total == 1 ? '1 match' : '$total matches',
                  style: TextStyle(color: c.muted, fontSize: 13),
                ),
              ),
            const SizedBox(height: 4),
          ],
          empty: Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                Text(
                  'No credits match these filters.',
                  style: TextStyle(color: c.muted, fontSize: 15),
                ),
                if (!_filters.isEmpty)
                  TextButton(
                    onPressed: () => _update(filters: TitleFilters.none),
                    child: const Text('Clear filters'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
