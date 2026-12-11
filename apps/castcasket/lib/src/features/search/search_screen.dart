import 'dart:async';

import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../router.dart';
import '../../widgets/common.dart';

final _searchProvider = FutureProvider.autoDispose.family<SearchPage?, String>((
  ref,
  q,
) async {
  if (q.trim().length < 2) return null;
  return guardApi(() => ref.watch(apiProvider).search(q.trim()));
});

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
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
    final value = ref.watch(_searchProvider(_query));
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Movies, shows, people',
            border: InputBorder.none,
          ),
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
        ),
      ),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(_searchProvider(_query)),
        data: (page) {
          if (page == null) {
            return const Center(child: Text('Type at least 2 letters.'));
          }
          if (page.results.isEmpty && page.people.isEmpty) {
            return const Center(child: Text('No matches.'));
          }
          return ListView(
            children: [
              for (final p in page.people)
                ListTile(
                  leading: Artwork(url: p.photo, icon: Icons.person, size: 40),
                  title: Text(p.name),
                  subtitle: Text(p.knownFor.take(2).join(', ')),
                  onTap: () => context.push(routeFor(MediaKind.person, p.id)),
                ),
              for (final r in page.results)
                ListTile(
                  leading: Artwork(url: r.poster, size: 40),
                  title: Text(
                    r.year == null ? r.title : '${r.title} (${r.year})',
                  ),
                  subtitle: Text(r.kind == MediaKind.tv ? 'TV show' : 'Movie'),
                  onTap: () => context.push(routeFor(r.kind, r.id)),
                ),
            ],
          );
        },
      ),
    );
  }
}
