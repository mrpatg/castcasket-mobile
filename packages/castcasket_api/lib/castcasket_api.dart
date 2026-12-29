/// Typed client for the CastCasket public API (https://castcasket.com/openapi.json).
///
/// Pure Dart (no Flutter), so it is testable on its own and reusable from
/// CLIs or other apps. Models are lenient: unknown fields are ignored, since
/// v1 may add fields at any time.
library;

export 'src/castcasket_api.dart';
export 'src/collections.dart';
export 'src/filters.dart';
export 'src/models.dart';
export 'src/reports.dart';
export 'src/tally.dart';
