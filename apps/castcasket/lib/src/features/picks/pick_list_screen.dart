import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../router.dart';
import '../../widgets/common.dart';

final _pickListProvider = FutureProvider.autoDispose.family<PickList, String>(
  (ref, id) => guardApi(() => ref.watch(apiProvider).pickList(id)),
);

class PickListScreen extends ConsumerWidget {
  const PickListScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_pickListProvider(id));
    return Scaffold(
      appBar: AppBar(title: Text(value.value?.name ?? '')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(_pickListProvider(id)),
        data: (list) => RefreshIndicator(
          onRefresh: () => ref.refresh(_pickListProvider(id).future),
          child: ListView(
            children: [
              if (list.headline != null || list.stats != null)
                ListTile(
                  title: Text(
                    list.headline ?? list.stats!.verdict,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: list.stats == null
                      ? null
                      : Text(
                          '${list.stats!.alive} alive · '
                          '${list.stats!.dead} dead',
                        ),
                ),
              if (list.note != null && list.note!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(list.note!),
                ),
              const Divider(),
              for (final (i, p) in list.people.indexed)
                ListTile(
                  leading: Artwork(
                    url: p.photo?.small,
                    icon: Icons.person,
                    size: 40,
                  ),
                  title: Text('${i + 1}. ${p.name}'),
                  subtitle: Text(
                    [
                      if (p.died != null) 'Died ${p.died}',
                      if (p.age != null) 'age ${p.age}',
                      if (p.note != null && p.note!.isNotEmpty) p.note!,
                    ].join(' · '),
                  ),
                  trailing: StatusChip(status: p.status),
                  onTap: () => context.push(routeFor(MediaKind.person, p.id)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
