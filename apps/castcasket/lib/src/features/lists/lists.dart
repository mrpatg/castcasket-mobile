import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart';

/// One curated list. The home page shows the first few items of the same
/// fetch, so opening "See all" is instant.
final curatedListProvider = FutureProvider.family<CuratedList, ListName>(
  (ref, name) => guardApi(() => ref.watch(apiProvider).list(name, limit: 30)),
);

/// The site's short names for the lists.
extension ListNameLabel on ListName {
  String get label => switch (this) {
    ListName.recentLosses => 'Recently lost a cast member',
    ListName.recentDeaths => 'Recent cast deaths',
    ListName.mostGone => 'Most of the cast gone',
    ListName.lastOneStanding => 'Last one standing',
    ListName.stillHere => "Everyone's still here",
  };

  static ListName? fromSlug(String slug) {
    for (final n in ListName.values) {
      if (n.slug == slug) return n;
    }
    return null;
  }
}
