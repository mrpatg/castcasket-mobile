import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../format.dart';
import '../../providers.dart';
import '../../router.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/paged.dart';
import '../../widgets/site.dart';

/// Live collections pinned to Home. Empty (so Home shows nothing) when none
/// are featured, or when the server has no collections endpoint.
final featuredCollectionsProvider =
    FutureProvider.autoDispose<List<CollectionSummary>>((ref) async {
      try {
        final page = await ref.watch(apiProvider).collections(limit: 6);
        return page.items.where((c) => c.featured).toList();
      } catch (_) {
        return const [];
      }
    });

final _collectionProvider = FutureProvider.autoDispose
    .family<Collection, String>(
      (ref, slug) => guardApi(() => ref.watch(apiProvider).collection(slug)),
    );

/// Slug from a collection path (`/collections/holiday-classics`).
String collectionRoute(CollectionSummary c) =>
    '/collections/${c.slug.isNotEmpty ? c.slug : c.path.split('/').last}';

/// Home's "Featured collections" section; nothing at all while there are
/// none.
class FeaturedCollections extends ConsumerWidget {
  const FeaturedCollections({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(featuredCollectionsProvider).value ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: items.length == 1
              ? 'Featured collection'
              : 'Featured collections',
          seeAllLabel: 'All collections',
          onSeeAll: () => context.openDetail('/collections'),
        ),
        Padding(
          padding: kPagePadding,
          child: Column(
            children: [
              for (final c in items) ...[
                CollectionCard(collection: c),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A collection with up to four images, its name, description and counts.
class CollectionCard extends StatelessWidget {
  const CollectionCard({super.key, required this.collection});

  final CollectionSummary collection;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final col = collection;
    final small = TextStyle(fontSize: 13, color: c.muted, height: 1.35);
    return Card(
      child: InkWell(
        onTap: () => context.openDetail(collectionRoute(col)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (col.images.isNotEmpty) ...[
                Row(
                  children: [
                    for (final url in col.images.take(4)) ...[
                      Expanded(child: _Thumb(url: url)),
                      const SizedBox(width: 6),
                    ],
                    for (var i = col.images.length; i < 4; i++) ...[
                      const Expanded(child: SizedBox()),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Text(
                col.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (col.description?.isNotEmpty ?? false) ...[
                const SizedBox(height: 2),
                Text(
                  col.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: small,
                ),
              ],
              const SizedBox(height: 4),
              Text(collectionCounts(col), style: small),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 2 / 3,
    child: LayoutBuilder(
      builder: (_, box) => Artwork(url: url, size: box.maxWidth),
    ),
  );
}

/// "3 people · 2 movies · 1 show", plus when it ended for archived ones.
String collectionCounts(CollectionSummary c) {
  String n(int v, String one, String many) => '$v ${v == 1 ? one : many}';
  final parts = [
    if (c.counts.people > 0) n(c.counts.people, 'person', 'people'),
    if (c.counts.movies > 0) n(c.counts.movies, 'movie', 'movies'),
    if (c.counts.shows > 0) n(c.counts.shows, 'show', 'shows'),
  ];
  final ended = c.state != CollectionState.live && c.endsAt != null;
  if (ended) parts.add('Ended ${formatDate(_isoDay(c.endsAt!))}');
  return parts.join(' · ');
}

String _isoDay(DateTime d) => d.toIso8601String().substring(0, 10);

/// Live collections or the archive, loading more as you scroll.
class CollectionsBody extends ConsumerStatefulWidget {
  const CollectionsBody({super.key});

  @override
  ConsumerState<CollectionsBody> createState() => _CollectionsBodyState();
}

class _CollectionsBodyState extends ConsumerState<CollectionsBody> {
  CollectionView _view = CollectionView.live;

  late final _loader = PagedLoader<CollectionSummary, CollectionPage>((
    page,
  ) async {
    final r = await guardApi(
      () => ref.read(apiProvider).collections(view: _view, page: page),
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

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return PagedListView<CollectionSummary, CollectionPage>(
      loader: _loader,
      itemBuilder: (_, col) => CollectionCard(collection: col),
      header: [
        Center(
          child: SegmentedButton<CollectionView>(
            segments: const [
              ButtonSegment(value: CollectionView.live, label: Text('Live')),
              ButtonSegment(
                value: CollectionView.archive,
                label: Text('Archive'),
              ),
            ],
            selected: {_view},
            showSelectedIcon: false,
            onSelectionChanged: (s) {
              setState(() => _view = s.first);
              _loader.refresh();
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
      empty: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text(
            _view == CollectionView.live
                ? 'No collections right now. Check back soon.'
                : 'Nothing in the archive yet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: c.muted, fontSize: 15),
          ),
        ),
      ),
    );
  }
}

/// `/collections`: every collection.
class CollectionsScreen extends StatelessWidget {
  const CollectionsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(appBar: SiteAppBar(), body: CollectionsBody());
}

/// `/collections/{slug}`: its people with status and its titles with
/// cast tallies, in collection order.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = SiteColors.of(context);
    final value = ref.watch(_collectionProvider(slug));
    return Scaffold(
      appBar: const SiteAppBar(),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(_collectionProvider(slug)),
        data: (col) => RefreshIndicator(
          onRefresh: () => ref.refresh(_collectionProvider(slug).future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              Text(
                col.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              if (col.description?.isNotEmpty ?? false) ...[
                const SizedBox(height: 6),
                Text(
                  col.description!,
                  style: TextStyle(color: c.muted, fontSize: 15, height: 1.4),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                collectionCounts(col),
                style: TextStyle(color: c.muted, fontSize: 13),
              ),
              if (col.people.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  col.headline.isNotEmpty ? col.headline : 'People',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (col.stats case final s?) ...[
                  const SizedBox(height: 8),
                  CastBar(alive: s.alive, dead: s.dead, unknown: s.unknown),
                ],
                const SizedBox(height: 8),
                for (final p in col.people)
                  Card(
                    child: ListTile(
                      leading: Artwork(
                        url: p.photo?.small,
                        icon: Icons.person,
                        size: 40,
                      ),
                      title: Text(p.name),
                      subtitle: Text(
                        [
                          if (p.died != null) 'Died ${formatDate(p.died!)}',
                          if (p.age != null)
                            p.status == LifeStatus.dead
                                ? 'aged ${p.age}'
                                : 'age ${p.age}',
                          if (p.note?.isNotEmpty ?? false) p.note!,
                        ].join(' · '),
                      ),
                      trailing: StatusChip(status: p.status),
                      onTap: () =>
                          context.openDetail(routeFor(MediaKind.person, p.id)),
                    ),
                  ),
              ],
              if (col.titles.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'Movies and shows',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final t in col.titles) ...[
                  if (t.tally case final tally?)
                    TitleCard(title: tally)
                  else
                    Card(
                      child: ListTile(
                        leading: Artwork(url: t.poster, size: 40),
                        title: Text(
                          t.year == null ? t.name : '${t.name} (${t.year})',
                        ),
                        subtitle: const Text('Cast not checked yet'),
                        onTap: () => context.openDetail(routeFor(t.kind, t.id)),
                      ),
                    ),
                  if (t.note?.isNotEmpty ?? false)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
                      child: Text(
                        t.note!,
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                    ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
