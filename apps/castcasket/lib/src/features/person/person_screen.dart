import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../router.dart';
import '../../widgets/common.dart';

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
      appBar: AppBar(title: Text(value.value?.name ?? '')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(_personProvider(id)),
        data: (p) => ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            ListTile(
              leading: Artwork(
                url: p.photo?.small,
                icon: Icons.person,
                size: 64,
              ),
              title: Text(
                p.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              subtitle: Text(
                [
                  if (p.born != null) 'Born ${p.born}',
                  if (p.died != null) 'Died ${p.died}',
                  if (p.age != null) 'age ${p.age}',
                ].join(' · '),
              ),
              trailing: StatusChip(status: p.status),
            ),
            if (p.biography.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  p.biography,
                  maxLines: 8,
                  overflow: TextOverflow.fade,
                ),
              ),
            const Divider(),
            for (final c in [...p.knownFor, ...p.recentCredits])
              ListTile(
                leading: Artwork(url: c.poster, size: 40),
                title: Text(
                  c.year == null ? c.title : '${c.title} (${c.year})',
                ),
                subtitle: c.character.isEmpty ? null : Text(c.character),
                onTap: () => context.push(routeFor(c.kind, c.id)),
              ),
          ],
        ),
      ),
    );
  }
}
