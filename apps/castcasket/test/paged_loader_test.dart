import 'dart:async';

import 'package:castcasket/src/widgets/paged.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loads pages until next is null', () async {
    final asked = <int>[];
    final l = PagedLoader<int, String>((page) async {
      asked.add(page);
      return (
        items: [page * 10, page * 10 + 1],
        next: page < 3 ? page + 1 : null,
        meta: 'p$page',
      );
    });
    await l.refresh();
    expect(l.items, [10, 11]);
    expect(l.hasMore, isTrue);
    await l.loadMore();
    await l.loadMore();
    await l.loadMore(); // no-op at the end
    expect(asked, [1, 2, 3]);
    expect(l.items.length, 6);
    expect(l.first, 'p1');
    expect(l.latest, 'p3');
    expect(l.hasMore, isFalse);
  });

  test('follows a next page that skips ahead (search nextPage)', () async {
    final asked = <int>[];
    final l = PagedLoader<int, void>((page) async {
      asked.add(page);
      return (items: [page], next: page == 1 ? 4 : null, meta: null);
    });
    await l.refresh();
    await l.loadMore();
    expect(asked, [1, 4]);
  });

  test('stops when a server repeats the same page', () async {
    final l = PagedLoader<int, void>(
      (page) async => (items: [page], next: page, meta: null),
    );
    await l.refresh();
    expect(l.hasMore, isFalse);
  });

  test('a refresh drops a slower, older response', () async {
    final slow = Completer<PageResult<String, void>>();
    var calls = 0;
    final l = PagedLoader<String, void>((page) {
      calls++;
      return calls == 1
          ? slow.future
          : Future.value((items: ['new'], next: null, meta: null));
    });
    final first = l.refresh();
    await l.refresh();
    slow.complete((items: ['old'], next: null, meta: null));
    await first;
    expect(l.items, ['new']);
  });

  test('keeps the error and retries the same page', () async {
    var fail = true;
    final l = PagedLoader<int, void>((page) async {
      if (fail) throw Exception('offline');
      return (items: [page], next: null, meta: null);
    });
    await l.refresh();
    expect(l.error, isNotNull);
    fail = false;
    await l.loadMore();
    expect(l.error, isNull);
    expect(l.items, [1]);
  });

  test('seed uses a page fetched elsewhere', () async {
    final l = PagedLoader<int, String>(
      (page) async => (items: [page], next: null, meta: 'p$page'),
    );
    l.seed((items: [1], next: 2, meta: 'cached'));
    expect(l.first, 'cached');
    await l.loadMore();
    expect(l.items, [1, 2]);
  });
}
