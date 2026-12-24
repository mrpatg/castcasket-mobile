import 'package:cached_network_image/cached_network_image.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class Artwork extends StatelessWidget {
  const Artwork({super.key, this.url, this.icon = Icons.movie, this.size = 56});

  final String? url;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final fallback = Container(
      width: size,
      height: size * 1.5,
      decoration: BoxDecoration(
        color: c.field,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: c.muted),
    );
    if (url == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CachedNetworkImage(
        imageUrl: url!,
        width: size,
        height: size * 1.5,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => fallback,
      ),
    );
  }
}

/// Coloured chip for a person's life status.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final LifeStatus status;

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    final (label, color) = switch (status) {
      LifeStatus.alive => ('Alive', c.alive),
      LifeStatus.dead => ('Passed away', c.dead),
      LifeStatus.unknown => ('Unknown', c.muted),
    };
    return Chip(
      label: Text(label, style: TextStyle(color: color)),
      backgroundColor: c.surface,
      side: BorderSide(color: color),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// Says that some alive/dead details are missing and why (the API's
/// `warnings`), so nobody reads "Unknown" as the final answer. The missing
/// details fill in on later requests, hence the button. Takes no space
/// without warnings.
class MissingDetailsNotice extends StatelessWidget {
  const MissingDetailsNotice({
    super.key,
    required this.warnings,
    required this.onRetry,
    this.busy = false,
  });

  final List<String> warnings;
  final VoidCallback onRetry;

  /// True while checking again.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    if (warnings.isEmpty) return const SizedBox.shrink();
    final c = SiteColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 18, color: c.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      warnings.join('\n'),
                      style: TextStyle(color: c.muted, height: 1.4),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy ? null : onRetry,
                  child: Text(busy ? 'Checking…' : 'Check again'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
