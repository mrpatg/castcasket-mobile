import 'dart:async';

import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../router.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/filter_bar.dart';
import '../../widgets/paged.dart';
import '../../widgets/site.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery = ''});

  /// From `/search?q=`, e.g. the home page's suggestions.
  final String initialQuery;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _text = TextEditingController(text: widget.initialQuery);
  late String _query = widget.initialQuery.trim();
  TitleFilters _filters = TitleFilters.none;
  Timer? _debounce;

  // Search pages come from `nextPage`: a filtered search reads several
  // TMDB pages per call. "Show more" (not endless scroll) keeps filtered
  // searches from burning through the 120 lookups a minute limit.
  late final _loader = PagedLoader<SearchResult, SearchPage>((page) async {
    final r = await guardApi(
      () => ref.read(apiProvider).search(_query, page: page, filters: _filters),
    );
    final next = r.nextPage ?? (r.page < r.totalPages ? r.page + 1 : null);
    return (items: r.results, next: r.hasMore ? next : null, meta: r);
  });

  bool get _ready => _query.length >= 2;

  @override
  void initState() {
    super.initState();
    if (_ready) _loader.refresh();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    _loader.dispose();
    super.dispose();
  }

  void _search(String v) {
    final q = v.trim();
    if (q == _query) return;
    setState(() => _query = q);
    if (_ready) _loader.refresh();
  }

  void _onChanged(String v) {
    // Debounce: the API allows 120 lookups per minute per IP.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(v));
  }

  void _setFilters(TitleFilters f) {
    if (f == _filters) return;
    setState(() => _filters = f);
    if (_ready) _loader.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            controller: _text,
            autofocus: false,
            textInputAction: TextInputAction.search,
            onChanged: _onChanged,
            onSubmitted: (v) {
              _debounce?.cancel();
              _search(v);
            },
            decoration: InputDecoration(
              hintText: 'Search movies and TV shows',
              prefixIcon: Icon(Icons.search, size: 20, color: c.muted),
              isDense: true,
              fillColor: c.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: c.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: c.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(color: c.primary, width: 1.5),
              ),
            ),
          ),
        ),
      ),
      body: !_ready
          ? _Message('Type at least 2 letters.', color: c.muted)
          : ListenableBuilder(
              listenable: _loader,
              builder: (context, _) {
                final first = _loader.first;
                final people = first?.people ?? const <PersonResult>[];
                // Older servers send no genre counts or filters.
                final supportsFilters =
                    first != null &&
                    (first.genres.isNotEmpty || !_filters.isEmpty);
                return PagedListView<SearchResult, SearchPage>(
                  loader: _loader,
                  endless: false,
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  itemBuilder: (_, r) => _ResultCard(result: r),
                  header: [
                    if (first != null) ...[
                      Text(
                        'Results for “${first.query.isEmpty ? _query : first.query}”',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (supportsFilters) ...[
                        const SizedBox(height: 12),
                        FilterBar(
                          filters: _filters,
                          genres: first.genres,
                          onChanged: _setFilters,
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ],
                    if (people.isNotEmpty) ...[
                      const _Heading('People'),
                      for (final p in people) ...[
                        _PersonCard(person: p),
                        const SizedBox(height: 8),
                      ],
                    ],
                    if (_loader.items.isNotEmpty)
                      const _Heading('Movies and shows'),
                  ],
                  empty: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Text(
                          _filters.isEmpty
                              ? (people.isEmpty
                                    ? 'No matches.'
                                    : 'No movies or shows match.')
                              : 'No movies or shows match these filters.',
                          style: TextStyle(color: c.muted, fontSize: 15),
                        ),
                        if (!_filters.isEmpty)
                          TextButton(
                            onPressed: () => _setFilters(TitleFilters.none),
                            child: const Text('Clear filters'),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(text, style: TextStyle(color: color, fontSize: 15)),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    ),
  );
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({required this.person});

  final PersonResult person;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final p = person;
    return Card(
      child: InkWell(
        onTap: () => context.openDetail(routeFor(MediaKind.person, p.id)),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Artwork(url: p.photo, icon: Icons.person, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (p.knownFor.isNotEmpty)
                      Text(
                        p.knownFor.take(2).join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final SearchResult result;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final r = result;
    final isTv = r.kind == MediaKind.tv;
    return Card(
      child: InkWell(
        onTap: () => context.openDetail(routeFor(r.kind, r.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Artwork(url: r.poster, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: isTv
                                ? c.primary.withValues(alpha: 0.14)
                                : c.field,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isTv ? 'TV' : 'MOVIE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: isTv ? c.primary : c.ink,
                            ),
                          ),
                        ),
                        if (r.year != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${r.year}',
                            style: TextStyle(color: c.muted, fontSize: 13),
                          ),
                        ],
                      ],
                    ),
                    if (r.tally case final t?) ...[
                      const SizedBox(height: 8),
                      CastBar(alive: t.alive, dead: t.dead, unknown: t.unknown),
                      const SizedBox(height: 4),
                      Text(
                        '${t.percentDead == null ? '' : '${t.percentDead}% gone · '}'
                        '${t.alive} alive, ${t.dead} dead',
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                    ],
                    if (r.overview.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        r.overview,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.muted,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
