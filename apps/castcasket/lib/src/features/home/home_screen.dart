import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../brand.dart';
import '../../router.dart';
import '../auth/session.dart';
import '../browse/browse_screen.dart';
import '../picks/my_picks_screen.dart';

/// The centre (logo) tab. Signed in: your pick lists first, then the latest
/// deaths. Signed out: a sign-up banner, then the latest deaths.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).value;
    final recent = ref.watch(curatedListProvider(ListName.recentDeaths));
    final text = Theme.of(context).textTheme;

    Widget header(String title, {VoidCallback? onMore}) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
      child: Row(
        children: [
          Expanded(child: Text(title, style: text.titleMedium)),
          if (onMore != null)
            TextButton(onPressed: onMore, child: const Text('See all')),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(user == null ? 'CastCasket' : 'Hi, ${user.name}'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(curatedListProvider(ListName.recentDeaths));
          if (user != null) ref.invalidate(myPicksProvider);
        },
        child: ListView(
          children: [
            if (user == null)
              const SignUpBanner()
            else ...[
              header('Your picks', onMore: () => context.go('/picks')),
              const _PicksStrip(),
            ],
            header('Recent deaths', onMore: () => context.go('/browse')),
            ...recent.when(
              data: (list) => curatedListTiles(context, list, limit: 10),
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (_, _) => [
                ListTile(
                  title: const Text("Couldn't load recent deaths."),
                  trailing: TextButton(
                    onPressed: () => ref.invalidate(
                      curatedListProvider(ListName.recentDeaths),
                    ),
                    child: const Text('Retry'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                Brand.tagline,
                style: text.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Horizontal cards of your pick lists.
class _PicksStrip extends ConsumerWidget {
  const _PicksStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picks = ref.watch(myPicksProvider);
    return SizedBox(
      height: 96,
      child: picks.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text("Couldn't load your picks.")),
        data: (lists) => lists.isEmpty
            ? const Center(child: Text('No pick lists yet.'))
            : ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final l in lists)
                    SizedBox(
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
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${l.count} '
                                  '${l.count == 1 ? 'person' : 'people'}',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Call to action for signed-out users.
class SignUpBanner extends StatelessWidget {
  const SignUpBanner({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Make your picks',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              message ??
                  'Sign up to build pick lists and follow the casts you '
                      'care about.',
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => context.go('/account'),
                  child: const Text('Sign in'),
                ),
                const SizedBox(width: 4),
                FilledButton(
                  onPressed: () => context.go('/account?mode=signup'),
                  child: const Text('Sign up'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
