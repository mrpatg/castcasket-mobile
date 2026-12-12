import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../../widgets/site.dart';
import 'lists.dart';

/// A whole curated list ("See all").
class ListScreen extends ConsumerWidget {
  const ListScreen({super.key, required this.name});

  final ListName name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = SiteColors.of(context);
    final value = ref.watch(curatedListProvider(name));
    return Scaffold(
      appBar: const SiteAppBar(),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(curatedListProvider(name)),
        data: (list) => RefreshIndicator(
          onRefresh: () => ref.refresh(curatedListProvider(name).future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              Text(
                list.heading.isEmpty ? name.label : list.heading,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              if (list.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  list.description,
                  style: TextStyle(color: c.muted, fontSize: 15, height: 1.4),
                ),
              ],
              const SizedBox(height: 16),
              for (final t in list.titles) ...[
                TitleCard(title: t),
                const SizedBox(height: 10),
              ],
              for (final d in list.deaths) ...[
                DeathCard(death: d),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
