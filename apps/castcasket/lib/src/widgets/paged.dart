import 'package:app_core/app_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// One fetched page: its items, the page to ask for next (null at the end)
/// and the whole response, for genre counts, totals and so on.
typedef PageResult<T, M> = ({List<T> items, int? next, M meta});

/// Loads pages one after another and keeps every item loaded so far.
///
/// Works with numbered pages (lists, credits: next = page + 1 while
/// `hasMore`) and with search, whose next page comes from `nextPage`.
/// Responses from servers without paging fields give one page.
class PagedLoader<T, M> extends ChangeNotifier {
  PagedLoader(this._fetch, {this.firstPage = 1});

  final Future<PageResult<T, M>> Function(int page) _fetch;
  final int firstPage;

  final List<T> items = [];

  /// The first page's response (null until it arrives).
  M? first;

  /// The latest page's response.
  M? latest;
  Object? error;
  bool loading = false;
  int? _next;
  int _generation = 0;
  bool _disposed = false;

  bool get hasMore => _next != null;
  bool get started => first != null || loading || error != null;

  /// Uses an already fetched first page (e.g. Home's preview) instead of
  /// asking again.
  void seed(PageResult<T, M> page) {
    _generation++;
    items
      ..clear()
      ..addAll(page.items);
    first = page.meta;
    latest = page.meta;
    _next = page.next;
    error = null;
    loading = false;
    _notify();
  }

  /// Drops everything and loads the first page again.
  Future<void> refresh() {
    _generation++;
    items.clear();
    first = null;
    latest = null;
    error = null;
    loading = false;
    _next = firstPage;
    return loadMore();
  }

  Future<void> loadMore() async {
    final page = _next;
    if (loading || page == null) return;
    final generation = _generation;
    loading = true;
    error = null;
    _notify();
    try {
      final r = await _fetch(page);
      if (generation != _generation) return;
      items.addAll(r.items);
      first ??= r.meta;
      latest = r.meta;
      // Guard against a server that repeats a page.
      _next = (r.next != null && r.next! > page) ? r.next : null;
    } catch (e) {
      if (generation == _generation) error = e;
    } finally {
      if (generation == _generation) {
        loading = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// A scrolling list of everything a [PagedLoader] has loaded, with a
/// header, pull to refresh, and either endless scroll or a "Show more"
/// button at the end.
class PagedListView<T, M> extends StatefulWidget {
  const PagedListView({
    super.key,
    required this.loader,
    required this.itemBuilder,
    this.header = const [],
    this.empty,
    this.endless = true,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 32),
    this.itemGap = 10,
  });

  final PagedLoader<T, M> loader;
  final Widget Function(BuildContext, T) itemBuilder;

  /// Widgets above the items (title, filter bar). They scroll with the list.
  final List<Widget> header;

  /// Shown instead of the items when the first page is empty.
  final Widget? empty;

  /// Load the next page when the end comes into view; otherwise show a
  /// "Show more" button.
  final bool endless;
  final EdgeInsets padding;
  final double itemGap;

  @override
  State<PagedListView<T, M>> createState() => _PagedListViewState<T, M>();
}

class _PagedListViewState<T, M> extends State<PagedListView<T, M>> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    final l = widget.loader;
    if (!widget.endless || !l.hasMore || l.loading || l.error != null) return;
    if (_scroll.position.extentAfter < 600) l.loadMore();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.loader,
      builder: (context, _) {
        final l = widget.loader;
        final c = SiteColors.of(context);
        final firstLoad = l.items.isEmpty && l.first == null;
        // After a page lands, fill the screen if it is still short.
        if (widget.endless && l.hasMore && !l.loading && l.error == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _scroll.hasClients) _onScroll();
          });
        }
        Widget footer;
        if (l.error != null) {
          footer = firstLoad
              ? SizedBox(
                  height: 320,
                  child: ErrorView(error: l.error!, onRetry: l.loadMore),
                )
              : Center(
                  child: TextButton.icon(
                    onPressed: l.loadMore,
                    icon: const Icon(Icons.refresh),
                    label: const Text("Couldn't load more. Try again"),
                  ),
                );
        } else if (l.loading) {
          footer = SizedBox(
            height: firstLoad ? 240 : 72,
            child: const Center(child: CircularProgressIndicator()),
          );
        } else if (l.hasMore && !widget.endless) {
          footer = Center(
            child: OutlinedButton(
              onPressed: l.loadMore,
              child: const Text('Show more'),
            ),
          );
        } else if (l.items.isEmpty && l.first != null) {
          footer =
              widget.empty ??
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    'Nothing here.',
                    style: TextStyle(color: c.muted),
                  ),
                ),
              );
        } else {
          footer = const SizedBox.shrink();
        }
        return RefreshIndicator(
          onRefresh: l.refresh,
          child: ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: widget.padding,
            children: [
              ...widget.header,
              for (final item in l.items) ...[
                widget.itemBuilder(context, item),
                SizedBox(height: widget.itemGap),
              ],
              footer,
            ],
          ),
        );
      },
    );
  }
}
