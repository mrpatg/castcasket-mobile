import 'package:cached_network_image/cached_network_image.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../format.dart';
import '../../providers.dart';
import '../../theme.dart';
import '../../widgets/site.dart';
import '../auth/session.dart';

/// Your score, or null when signed out. Loaded again when you come back to
/// the app, since follows and picks are changed on the website for now.
final myTallyProvider = FutureProvider<Tally?>((ref) async {
  final userId = ref.watch(sessionProvider.select((s) => s.value?.id));
  if (userId == null) return null;
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);
  return guardApi(ref.watch(apiProvider).myTally);
});

/// Your photo, or your initial while it loads or when there is none.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.radius = 20});

  final AuthUser user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final name = user.name.trim();
    final initial = CircleAvatar(
      radius: radius,
      backgroundColor: c.field,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: TextStyle(
          color: c.primary,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.93,
        ),
      ),
    );
    final image = user.image;
    if (image == null || !image.startsWith('https://')) return initial;
    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: image,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        placeholder: (_, _) => initial,
        errorWidget: (_, _, _) => initial,
      ),
    );
  }
}

/// The score in the header: alive in green, dead in violet. Takes no space
/// until something is counted.
class ScorePill extends ConsumerWidget {
  const ScorePill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = SiteColors.of(context);
    final tally = ref.watch(myTallyProvider).value;
    if (tally == null || tally.isEmpty) return const SizedBox.shrink();
    Widget count(int n, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          formatCount(n, short: true),
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      label: 'Your tally: ${tally.alive} alive, ${tally.dead} dead',
      excludeSemantics: true,
      onTap: () => context.go('/account'),
      child: Material(
        color: c.surface,
        shape: StadiumBorder(side: BorderSide(color: c.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => context.go('/account'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                count(tally.alive, c.alive),
                const SizedBox(width: 8),
                count(tally.dead, c.dead),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Your tally" on the Account tab: the score and what it is made of.
class TallyCard extends StatelessWidget {
  const TallyCard({super.key, required this.tally});

  final Tally tally;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final t = tally;
    final muted = TextStyle(color: c.muted, fontSize: 14, height: 1.4);
    Widget big(int n, String label, Color color) => Text.rich(
      TextSpan(
        text: formatCount(n),
        children: [
          TextSpan(
            text: ' $label',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
      style: TextStyle(color: color, fontSize: 30, fontWeight: FontWeight.w700),
    );
    Widget part(String what, TallyPart p, [String after = '']) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        '$what: ${formatCount(p.alive)} alive, '
        '${formatCount(p.dead)} dead$after',
        style: muted,
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your tally',
              style: TextStyle(color: c.muted, fontWeight: FontWeight.w600),
            ),
            if (t.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Follow people, movies and shows, or make a pick list, on '
                  'castcasket.com to start your tally.',
                  style: muted,
                ),
              )
            else ...[
              Wrap(
                spacing: 20,
                children: [
                  big(t.alive, 'alive', c.alive),
                  big(t.dead, 'dead', c.dead),
                ],
              ),
              const SizedBox(height: 8),
              CastBar(alive: t.alive, dead: t.dead, unknown: 0),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  children: [
                    if (t.percentDead != null)
                      TextSpan(
                        text: '${t.percentDead}% gone. ',
                        style: TextStyle(
                          color: c.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    TextSpan(text: t.label),
                  ],
                ),
                style: muted,
              ),
              if (t.people.count > 0)
                part(
                  '${formatCount(t.people.count)} '
                  '${t.people.count == 1 ? 'person' : 'people'} you follow',
                  t.people,
                ),
              if (t.titles.count > 0)
                part(
                  'Casts of ${formatCount(t.titles.count)} '
                  '${t.titles.count == 1 ? 'movie or show' : 'movies and shows'}',
                  t.titles,
                  t.titlesChecked < t.titles.count
                      ? ' (still counting some)'
                      : '',
                ),
              if (t.picks.alive + t.picks.dead > 0) part('Your picks', t.picks),
            ],
          ],
        ),
      ),
    );
  }
}
