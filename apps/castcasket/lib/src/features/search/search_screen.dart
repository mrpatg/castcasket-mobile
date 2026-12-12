import 'dart:async';

import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../router.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

final _searchProvider = FutureProvider.autoDispose.family<SearchPage?, String>((
  ref,
  q,
) async {
  if (q.trim().length < 2) return null;
  return guardApi(() => ref.watch(apiProvider).search(q.trim()));
});

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery = ''});

  /// From `/search?q=`, e.g. the home page's suggestions.
  final String initialQuery;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _text = TextEditingController(text: widget.initialQuery);
  late String _query = widget.initialQuery;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    // Debounce: the API allows 120 lookups per minute per IP.
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => setState(() => _query = v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final value = ref.watch(_searchProvider(_query));
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _text,
            autofocus: widget.initialQuery.isEmpty,
            textInputAction: TextInputAction.search,
            onChanged: _onChanged,
            onSubmitted: (v) => setState(() => _query = v),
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
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(_searchProvider(_query)),
        data: (page) {
          if (page == null) {
            return _Message('Type at least 2 letters.', color: c.muted);
          }
          if (page.results.isEmpty && page.people.isEmpty) {
            return _Message('No matches.', color: c.muted);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              Text(
                'Results for “${page.query.isEmpty ? _query : page.query}”',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (page.people.isNotEmpty) ...[
                const _Heading('People'),
                for (final p in page.people) ...[
                  _PersonCard(person: p),
                  const SizedBox(height: 8),
                ],
              ],
              if (page.results.isNotEmpty) ...[
                const _Heading('Movies and shows'),
                for (final r in page.results) ...[
                  _ResultCard(result: r),
                  const SizedBox(height: 10),
                ],
              ],
            ],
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
        onTap: () => context.push(routeFor(MediaKind.person, p.id)),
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
        onTap: () => context.push(routeFor(r.kind, r.id)),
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
