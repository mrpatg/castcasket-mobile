import 'package:castcasket_api/castcasket_api.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// What a [FilterBar] offers. Lists take every filter except on
/// recent-deaths; person credits take kind, genre and years.
enum FilterSet {
  /// Kind and genre only.
  basic,

  /// Kind, genre and years.
  years,

  /// Kind, genre, years and share of the cast dead.
  all,
}

/// One row of chips under a list or search: movies/shows, a genre picker
/// fed by the response's genre counts (so it never offers an empty genre),
/// and a "More filters" sheet for years and share of cast dead.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.filters,
    required this.genres,
    required this.onChanged,
    this.set = FilterSet.all,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    this.trailing,
  });

  final TitleFilters filters;
  final List<GenreCount> genres;
  final ValueChanged<TitleFilters> onChanged;
  final FilterSet set;
  final EdgeInsets padding;

  /// Extra chip at the end, e.g. the filmography sort.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final f = filters;
    final genreName = f.genre == null
        ? null
        : genres
                  .where((g) => g.slug == f.genre)
                  .map((g) => g.name)
                  .firstOrNull ??
              f.genre;
    final extra = switch (set) {
      FilterSet.basic => 0,
      FilterSet.years => [f.yearMin, f.yearMax].where((v) => v != null).length,
      FilterSet.all => f.extraCount,
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          _Choice(
            label: 'All',
            selected: f.kind == null,
            onTap: () => onChanged(f.copyWith(kind: () => null)),
          ),
          _Choice(
            label: 'Movies',
            selected: f.kind == TitleKind.movie,
            onTap: () => onChanged(f.copyWith(kind: () => TitleKind.movie)),
          ),
          _Choice(
            label: 'Shows',
            selected: f.kind == TitleKind.tv,
            onTap: () => onChanged(f.copyWith(kind: () => TitleKind.tv)),
          ),
          if (genres.isNotEmpty || f.genre != null)
            _Choice(
              label: genreName ?? 'Genre',
              selected: f.genre != null,
              icon: Icons.arrow_drop_down,
              onTap: () async {
                final picked = await showGenrePicker(
                  context,
                  genres: genres,
                  selected: f.genre,
                );
                if (picked != null) {
                  onChanged(
                    f.copyWith(genre: () => picked.isEmpty ? null : picked),
                  );
                }
              },
            ),
          if (set != FilterSet.basic)
            _Choice(
              label: extra == 0 ? 'More filters' : 'More filters ($extra)',
              selected: extra > 0,
              icon: Icons.tune,
              onTap: () async {
                final next = await showModalBottomSheet<TitleFilters>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => _MoreFiltersSheet(
                    filters: f,
                    showDead: set == FilterSet.all,
                  ),
                );
                if (next != null) onChanged(next);
              },
            ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Bottom sheet listing [genres] with counts. Returns the picked slug, ''
/// for "Any genre", or null when dismissed.
Future<String?> showGenrePicker(
  BuildContext context, {
  required List<GenreCount> genres,
  String? selected,
}) => showModalBottomSheet<String>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) {
    final c = SiteColors.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, controller) => ListView(
        controller: controller,
        children: [
          ListTile(
            title: const Text('Any genre'),
            trailing: selected == null
                ? Icon(Icons.check, color: c.primary)
                : null,
            onTap: () => Navigator.pop(context, ''),
          ),
          for (final g in genres)
            ListTile(
              title: Text(g.name),
              subtitle: Text(
                '${g.count}',
                style: TextStyle(color: c.muted, fontSize: 13),
              ),
              trailing: g.slug == selected
                  ? Icon(Icons.check, color: c.primary)
                  : null,
              onTap: () => Navigator.pop(context, g.slug),
            ),
        ],
      ),
    );
  },
);

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? c.primary.withValues(alpha: 0.14) : c.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.primary : c.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 6, icon == null ? 12 : 8, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? c.primary : c.ink,
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 4),
                  Icon(icon, size: 18, color: selected ? c.primary : c.muted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A pill-shaped chip that matches the filter chips, for sort menus.
class FilterChipButton extends StatelessWidget {
  const FilterChipButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.swap_vert,
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      _Choice(label: label, selected: false, onTap: onTap, icon: icon);
}

class _MoreFiltersSheet extends StatefulWidget {
  const _MoreFiltersSheet({required this.filters, required this.showDead});

  final TitleFilters filters;
  final bool showDead;

  @override
  State<_MoreFiltersSheet> createState() => _MoreFiltersSheetState();
}

class _MoreFiltersSheetState extends State<_MoreFiltersSheet> {
  static const _minYear = 1870;
  static final _maxYear = DateTime.now().year + 1;

  late RangeValues _years = RangeValues(
    (widget.filters.yearMin ?? _minYear).toDouble(),
    (widget.filters.yearMax ?? _maxYear).toDouble(),
  );
  late RangeValues _dead = RangeValues(
    (widget.filters.deadMin ?? 0).toDouble(),
    (widget.filters.deadMax ?? 100).toDouble(),
  );

  TitleFilters _result() {
    int? edge(double v, int open) => v.round() == open ? null : v.round();
    return widget.filters.copyWith(
      yearMin: () => edge(_years.start, _minYear),
      yearMax: () => edge(_years.end, _maxYear),
      deadMin: widget.showDead ? () => edge(_dead.start, 0) : null,
      deadMax: widget.showDead ? () => edge(_dead.end, 100) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final label = TextStyle(color: c.muted, fontSize: 14);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'More filters',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            Text('Year (first year for shows)', style: label),
            Text(
              '${_years.start.round()} – ${_years.end.round()}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            RangeSlider(
              values: _years,
              min: _minYear.toDouble(),
              max: _maxYear.toDouble(),
              divisions: _maxYear - _minYear,
              onChanged: (v) => setState(() => _years = v),
            ),
            if (widget.showDead) ...[
              const SizedBox(height: 12),
              Text('Share of the cast who have died', style: label),
              Text(
                '${_dead.start.round()}% – ${_dead.end.round()}%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              RangeSlider(
                values: _dead,
                max: 100,
                divisions: 20,
                onChanged: (v) => setState(() => _dead = v),
              ),
              Text(
                'Titles never looked up have no count yet and are left out '
                'when this is set.',
                style: label.copyWith(fontSize: 13),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    _years = RangeValues(
                      _minYear.toDouble(),
                      _maxYear.toDouble(),
                    );
                    _dead = const RangeValues(0, 100);
                  }),
                  child: const Text('Reset'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.pop(context, _result()),
                  child: const Text('Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
