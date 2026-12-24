import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../format.dart';
import '../../providers.dart';
import '../../router.dart';
import '../../widgets/common.dart';
import '../../widgets/report_mistake.dart';

final _titleProvider = FutureProvider.autoDispose
    .family<TitlePage, (MediaKind, int)>((ref, key) {
      final api = ref.watch(apiProvider);
      final (kind, id) = key;
      return guardApi(() => kind == MediaKind.tv ? api.tv(id) : api.movie(id));
    });

class TitleScreen extends ConsumerWidget {
  const TitleScreen({super.key, required this.kind, required this.id});

  final MediaKind kind;
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_titleProvider((kind, id)));
    return Scaffold(
      appBar: AppBar(
        title: Text(value.value?.title ?? ''),
        actions: [
          if (value.value case final t?)
            ReportMenu(
              kind: kind == MediaKind.tv ? ReportKind.tv : ReportKind.movie,
              id: t.id,
              name: t.title,
            ),
        ],
      ),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(_titleProvider((kind, id))),
        data: (t) => ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            ListTile(
              leading: Artwork(url: t.poster, size: 64),
              title: Text(
                t.stats.verdict,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              subtitle: Text(
                '${t.stats.alive} alive · ${t.stats.dead} dead · '
                '${t.stats.unknown} unknown',
              ),
            ),
            MissingDetailsNotice(
              warnings: t.warnings,
              onRetry: () => ref.invalidate(_titleProvider((kind, id))),
              busy: value.isLoading,
            ),
            if (t.overview.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(t.overview),
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Cast (${t.castTotal})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final c in t.cast)
              ListTile(
                leading: Artwork(
                  url: c.photo?.small,
                  icon: Icons.person,
                  size: 40,
                ),
                title: Text(c.name),
                subtitle: Text(
                  [
                    if (c.character.isNotEmpty) c.character,
                    ?castLine(c),
                  ].join(' · '),
                ),
                trailing: StatusChip(status: c.status),
                onTap: () =>
                    context.openDetail(routeFor(MediaKind.person, c.id)),
              ),
          ],
        ),
      ),
    );
  }
}
