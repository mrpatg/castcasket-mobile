import 'package:cached_network_image/cached_network_image.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:material_ui/material_ui.dart';

class Artwork extends StatelessWidget {
  const Artwork({super.key, this.url, this.icon = Icons.movie, this.size = 56});

  final String? url;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size * 1.5,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(icon),
    );
    if (url == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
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
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = switch (status) {
      LifeStatus.alive => ('Alive', Colors.green),
      LifeStatus.dead => ('Dead', scheme.error),
      LifeStatus.unknown => ('Unknown', scheme.outline),
    };
    return Chip(
      label: Text(label),
      side: BorderSide(color: color),
      visualDensity: VisualDensity.compact,
    );
  }
}
