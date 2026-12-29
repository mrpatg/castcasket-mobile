import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import '../features/account/my_stats.dart';
import '../features/auth/session.dart';
import '../format.dart';
import '../router.dart';
import '../theme.dart';
import 'common.dart';

/// Page padding used by every screen, as on the site.
const kPagePadding = EdgeInsets.symmetric(horizontal: 16);

/// The coffin mark on a rounded primary tile.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Image.asset(
        Brand.logoAsset,
        color: c.onPrimary,
        colorBlendMode: BlendMode.srcIn,
        fit: BoxFit.cover,
      ),
    );
  }
}

/// "CastCasket" with "Casket" in the primary colour.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Cast'),
          TextSpan(
            text: 'Casket',
            style: TextStyle(color: c.primary),
          ),
        ],
      ),
      style: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: c.ink,
        letterSpacing: -0.2,
      ),
    );
  }
}

/// The site header: logo and wordmark, an optional search field, and a
/// sign-in pill (or your score and photo) that opens the Account tab.
class SiteAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const SiteAppBar({super.key, this.showSearch = true});

  /// The home page has its own big search box, so it hides this one.
  final bool showSearch;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = SiteColors.of(context);
    final user = ref.watch(sessionProvider).value;
    final canPop = context.canPop();
    final onAccountTab = GoRouterState.of(context).uri.path
        .startsWith('/account');
    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: canPop ? 0 : 16,
      leading: canPop ? const BackButton() : null,
      title: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            GestureDetector(
              onTap: () => context.go('/'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LogoMark(),
                  // Your score and a back button can leave no room for it.
                  if (box.maxWidth >= 200) ...[
                    const SizedBox(width: 8),
                    const Wordmark(),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (showSearch)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => box.maxWidth < 90
                      ? Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            tooltip: 'Search',
                            onPressed: () => context.go('/search'),
                            icon: Icon(Icons.search, color: c.muted),
                          ),
                        )
                      : _HeaderSearch(onTap: () => context.go('/search')),
                ),
              )
            else
              const Spacer(),
          ],
        ),
      ),
      actions: [
        if (!onAccountTab && user != null) const Center(child: ScorePill()),
        if (!onAccountTab)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: user == null
                ? OutlinedButton.icon(
                    onPressed: () => context.go('/account'),
                    icon: Icon(
                      Icons.person_outline,
                      size: 18,
                      color: c.primary,
                    ),
                    label: Text('Sign in', style: TextStyle(color: c.primary)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const StadiumBorder(),
                      backgroundColor: c.surface.withValues(alpha: 0.6),
                    ),
                  )
                : IconButton(
                    tooltip: 'Account',
                    onPressed: () => context.go('/account'),
                    icon: UserAvatar(user: user, radius: 15),
                  ),
          ),
      ],
    );
  }
}

class _HeaderSearch extends StatelessWidget {
  const _HeaderSearch({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Material(
      color: c.surface,
      shape: StadiumBorder(side: BorderSide(color: c.border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 34,
          child: Row(
            children: [
              const SizedBox(width: 12),
              Icon(Icons.search, size: 17, color: c.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Search movies and TV shows',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: c.muted, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alive / passed away / unknown share of a cast, as one rounded bar.
class CastBar extends StatelessWidget {
  const CastBar({
    super.key,
    required this.alive,
    required this.dead,
    required this.unknown,
    this.height = 9,
  });

  final int alive;
  final int dead;
  final int unknown;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final parts = [
      (alive, c.alive),
      (dead, c.dead),
      (unknown, c.unknown),
    ].where((p) => p.$1 > 0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: parts.isEmpty
            ? ColoredBox(color: c.unknown)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final p in parts)
                    Expanded(
                      flex: p.$1,
                      child: ColoredBox(color: p.$2),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Colour key for [CastBar].
class StatusLegend extends StatelessWidget {
  const StatusLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    Widget item(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(label, style: TextStyle(color: c.muted, fontSize: 14)),
      ],
    );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 22,
      runSpacing: 8,
      children: [
        item(c.alive, 'Alive'),
        item(c.dead, 'Passed away'),
        item(c.unknown, 'Unknown'),
      ],
    );
  }
}

/// Rounded chip used for search suggestions and list links.
class PillChip extends StatelessWidget {
  const PillChip({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kChipRadius),
        side: BorderSide(color: c.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(kChipRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Text(label, style: TextStyle(color: c.ink, fontSize: 14)),
        ),
      ),
    );
  }
}

/// "Recently lost a cast member ........ See all"
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.onSeeAll,
    this.seeAllLabel = 'See all',
  });

  final String title;
  final VoidCallback? onSeeAll;
  final String seeAllLabel;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 8, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                textStyle: const TextStyle(
                  fontFamily: 'Open Sans',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                foregroundColor: c.primary,
              ),
              child: Text(seeAllLabel),
            ),
        ],
      ),
    );
  }
}

/// A movie or show with its cast bar, as on the site's list pages.
class TitleCard extends StatelessWidget {
  const TitleCard({super.key, required this.title});

  final ListTitle title;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final t = title;
    final small = TextStyle(fontSize: 13, color: c.muted, height: 1.35);
    final latest = t.latestDeath;
    final survivor = t.lastSurvivor;
    return Card(
      child: InkWell(
        onTap: () => context.openDetail(routeFor(t.kind, t.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Artwork(url: t.poster, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(kindAndYears(t.kind, t.year, t.endYear), style: small),
                    const SizedBox(height: 8),
                    CastBar(alive: t.alive, dead: t.dead, unknown: t.unknown),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        children: [
                          if (t.percentDead != null)
                            TextSpan(
                              text: '${t.percentDead}% gone',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                          TextSpan(
                            text:
                                '${t.percentDead != null ? ' · ' : ''}'
                                '${t.alive} alive, ${t.dead} dead',
                          ),
                        ],
                      ),
                      style: small,
                    ),
                    if (survivor != null)
                      Text('Last one standing: ${survivor.name}', style: small)
                    else if (latest != null)
                      Text(
                        'Latest: ${latest.name}'
                        '${latest.died == null ? '' : ', ${formatSavedDate(latest.died!)}'}',
                        style: small,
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

/// Someone who died, their latest role, and how many others they had.
class DeathCard extends StatelessWidget {
  const DeathCard({super.key, required this.death});

  final ListDeath death;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final d = death;
    final latest = d.latest;
    final body = TextStyle(fontSize: 14, color: c.muted, height: 1.4);
    return Card(
      child: InkWell(
        onTap: () =>
            context.openDetail(d.path ?? routeFor(MediaKind.person, d.id)),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: c.dead),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Artwork(url: d.photo, icon: Icons.person, size: 56),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '† ${d.name}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Died ${formatDate(d.died, precision: d.diedPrecision)}'
                              '${d.age == null ? '' : ', aged ${d.age}'}',
                              style: body.copyWith(color: c.ink),
                            ),
                            if (latest != null)
                              GestureDetector(
                                onTap: latest.id == 0
                                    ? null
                                    : () => context.openDetail(
                                        routeFor(latest.kind, latest.id),
                                      ),
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: latest.title,
                                        style: TextStyle(
                                          color: c.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (latest.character != null)
                                        TextSpan(
                                          text: ' as ${latest.character}',
                                        ),
                                      TextSpan(text: moreCredits(d)),
                                    ],
                                  ),
                                  style: body,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cards for every item of a curated list (titles or deaths).
List<Widget> curatedListCards(CuratedList list, {int? limit}) => [
  for (final t in list.titles.take(limit ?? list.titles.length)) ...[
    TitleCard(title: t),
    const SizedBox(height: 10),
  ],
  for (final d in list.deaths.take(limit ?? list.deaths.length)) ...[
    DeathCard(death: d),
    const SizedBox(height: 10),
  ],
];
