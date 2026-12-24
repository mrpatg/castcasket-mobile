import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router.dart';
import '../../theme.dart';
import '../../widgets/site.dart';
import '../auth/session.dart';
import '../collections/collections.dart';
import '../lists/lists.dart';
import '../picks/my_picks_screen.dart';
import '../update/update_card.dart';
import 'examples.dart';

/// The Home (logo) tab, laid out like the site's home page: headline and
/// search, then your picks (signed in) or a sign-up card, then the latest
/// lists.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Items shown per section before "See all".
  static const _preview = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).value;
    return Scaffold(
      appBar: const SiteAppBar(showSearch: false),
      body: RefreshIndicator(
        onRefresh: () async {
          if (user != null) ref.invalidate(myPicksProvider);
          ref.invalidate(featuredCollectionsProvider);
          await Future.wait([
            ref.refresh(curatedListProvider(ListName.recentLosses).future),
            ref.refresh(curatedListProvider(ListName.recentDeaths).future),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            const UpdateCard(),
            const _Hero(),
            const SizedBox(height: 28),
            const StatusLegend(),
            if (user == null) ...[
              const SizedBox(height: 24),
              const SignUpBanner(),
            ] else ...[
              SectionHeader(
                title: 'Your picks',
                onSeeAll: () => context.go('/picks'),
              ),
              const _PicksStrip(),
            ],
            // Pinned above the lists while live, as on the site.
            const FeaturedCollections(),
            _Section(name: ListName.recentLosses, limit: _preview),
            _Section(name: ListName.recentDeaths, limit: _preview),
            const SizedBox(height: 28),
            const _ListLinks(),
            const SizedBox(height: 24),
            const _Attribution(),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    void search(String q) {
      if (q.trim().isEmpty) return;
      context.go(Uri(path: '/search', queryParameters: {'q': q}).toString());
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 0),
      child: Column(
        children: [
          Text(
            'CASTCASKET',
            style: TextStyle(
              color: c.primary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Who from the cast is still alive?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w700,
              height: 1.15,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Search a movie or TV show to see its cast, who has died, '
            'and how the cast has aged.',
            textAlign: TextAlign.center,
            style: TextStyle(color: c.muted, fontSize: 16, height: 1.45),
          ),
          const SizedBox(height: 24),
          _HeroSearch(onSearch: search),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 8,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 2),
                child: Text('Try', style: TextStyle(color: c.muted)),
              ),
              for (final e in homeExamples(DateTime.now()))
                PillChip(
                  label: e.title,
                  onTap: () => context.openDetail(routeFor(e.kind, e.id)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroSearch extends StatefulWidget {
  const _HeroSearch({required this.onSearch});

  final ValueChanged<String> onSearch;

  @override
  State<_HeroSearch> createState() => _HeroSearchState();
}

class _HeroSearchState extends State<_HeroSearch> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: c.primary, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: c.muted, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _text,
              textInputAction: TextInputAction.search,
              onSubmitted: widget.onSearch,
              style: const TextStyle(fontSize: 17),
              decoration: const InputDecoration(
                hintText: 'Search movies and TV shows',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          FilledButton(
            onPressed: () => widget.onSearch(_text.text),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }
}

/// The first few items of a list, with "See all".
class _Section extends ConsumerWidget {
  const _Section({required this.name, required this.limit});

  final ListName name;
  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(curatedListProvider(name));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: name.label,
          onSeeAll: () => context.openDetail('/lists/${name.slug}'),
        ),
        Padding(
          padding: kPagePadding,
          child: switch (value) {
            AsyncData(:final value) => Column(
              children: curatedListCards(value, limit: limit),
            ),
            AsyncError(:final error) => ErrorView(
              error: error,
              onRetry: () => ref.invalidate(curatedListProvider(name)),
            ),
            _ => const SizedBox(
              height: 160,
              child: Center(child: CircularProgressIndicator()),
            ),
          },
        ),
      ],
    );
  }
}

/// Links to every list, as at the bottom of the site's home page.
class _ListLinks extends StatelessWidget {
  const _ListLinks();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: kPagePadding,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final n in ListName.values)
            PillChip(
              label: n.label,
              onTap: () => context.openDetail('/lists/${n.slug}'),
            ),
        ],
      ),
    );
  }
}

/// Call to action for signed-out users, on Home and the Picks tab.
class SignUpBanner extends StatelessWidget {
  const SignUpBanner({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Padding(
      padding: kPagePadding,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Make your picks',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                message ??
                    'Save favorites and build shareable lineups of up to 20 '
                        'cast members.',
                style: TextStyle(color: c.muted, height: 1.4),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => context.go('/account?mode=signup'),
                      child: const Text('Create an account'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => context.go('/account'),
                    child: const Text('Sign in'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Your pick lists as a row of cards.
class _PicksStrip extends ConsumerWidget {
  const _PicksStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = SiteColors.of(context);
    final picks = ref.watch(myPicksProvider);
    Widget note(String text) => Padding(
      padding: kPagePadding,
      child: Text(text, style: TextStyle(color: c.muted)),
    );
    return SizedBox(
      height: 92,
      child: picks.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: note("Couldn't load your picks.")),
        data: (lists) => lists.isEmpty
            ? Align(
                alignment: Alignment.centerLeft,
                child: note('No pick lists yet.'),
              )
            : ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: kPagePadding,
                itemCount: lists.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final l = lists[i];
                  return SizedBox(
                    width: 180,
                    child: Card(
                      child: InkWell(
                        onTap: () => context.openDetail('/pick/${l.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                l.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${l.count} '
                                '${l.count == 1 ? 'person' : 'people'}',
                                style: TextStyle(color: c.muted, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Padding(
      padding: kPagePadding,
      child: Text(
        'Cast and titles from TMDB; birth and death dates from Wikidata. '
        'This product uses the TMDB API but is not endorsed or certified '
        'by TMDB.',
        textAlign: TextAlign.center,
        style: TextStyle(color: c.muted, fontSize: 12, height: 1.4),
      ),
    );
  }
}
