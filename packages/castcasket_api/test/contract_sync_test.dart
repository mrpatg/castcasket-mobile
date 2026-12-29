// Keeps contract/api-contract.json honest: it must list exactly the endpoints
// the client calls and exactly the response fields the models read. The
// website's CI checks its OpenAPI spec against that file, so if it drifts
// from the code, breaking changes slip through (or false alarms fire).
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:castcasket_api/castcasket_api.dart';
import 'package:test/test.dart';

/// How each contract operation's response is parsed, mirroring
/// lib/src/castcasket_api.dart. Add an entry when you add an operation.
final Map<String, void Function(Json)> parsers = {
  'search': SearchPage.fromJson,
  'movie': TitlePage.fromJson,
  'tv': TitlePage.fromJson,
  'season': TitlePage.fromJson,
  'person': PersonPage.fromJson,
  'list-titles': CuratedList.fromJson,
  'list-deaths': CuratedList.fromJson,
  'person-credits': PersonCredits.fromJson,
  'genres': (j) => (j['items'] as List)
      .whereType<Map<String, dynamic>>()
      .map(Genre.fromJson)
      .toList(),
  'collections': CollectionPage.fromJson,
  'collection': Collection.fromJson,
  'report': ReportResult.fromJson,
  'me-stats': Tally.fromStats,
  'me-picks': (j) => (j['items'] as List)
      .whereType<Map<String, dynamic>>()
      .map(PickListSummary.fromJson)
      .toList(),
  'pick-list': PickList.fromJson,
  'sign-in': AuthResult.fromJson,
  'sign-up': AuthResult.fromJson,
  'sign-in-google': AuthResult.fromJson,
  'sign-out': (_) {},
  'get-session': (j) =>
      j['user'] is Map ? AuthUser.fromJson(j['user'] as Json) : null,
};

/// A JSON map that records every key read from it (and from maps inside it)
/// as a contract-style path such as `cast[].photo.small`.
class RecordingMap extends MapView<String, dynamic> {
  RecordingMap(Map<String, dynamic> source, this.reads, [this.prefix = ''])
    : super(_wrapAll(source, reads, prefix));

  final Set<String> reads;
  final String prefix;

  static Map<String, dynamic> _wrapAll(
    Map<String, dynamic> m,
    Set<String> reads,
    String prefix,
  ) => {
    for (final e in m.entries)
      e.key: switch (e.value) {
        final Map<String, dynamic> v => RecordingMap(
          v,
          reads,
          '$prefix${e.key}.',
        ),
        final List<dynamic> v => [
          for (final x in v)
            x is Map<String, dynamic>
                ? RecordingMap(x, reads, '$prefix${e.key}[].')
                : x,
        ],
        final v => v,
      },
  };

  @override
  dynamic operator [](Object? key) {
    reads.add('$prefix$key');
    return super[key];
  }
}

Map<String, dynamic> loadContract() {
  final file = File('../../contract/api-contract.json');
  final c = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final shapes = (c['shapes'] as Map<String, dynamic>?) ?? {};
  for (final op in (c['operations'] as List).cast<Map<String, dynamic>>()) {
    final response = Map<String, dynamic>.from(op['response'] as Map);
    final use = response.remove(r'$use');
    if (use != null) {
      final shape = shapes[use] as Map<String, dynamic>;
      response.addAll(shape['response'] as Map<String, dynamic>);
    }
    op['response'] = response;
  }
  return c;
}

/// Builds a sample response containing every field the contract lists.
Map<String, dynamic> sampleFor(Map<String, dynamic> fields) {
  final root = <String, dynamic>{};
  // Deepest paths first, so `cast[].id` creates the list of objects before
  // the plain `cast: array` entry would fill it with strings.
  final entries = fields.entries.toList()
    ..sort((a, b) => b.key.split('.').length - a.key.split('.').length);
  for (final MapEntry(key: path, value: type as String) in entries) {
    final types = type.replaceAll('?', '').split('|');
    final segs = path.split('.');
    var node = root;
    for (var i = 0; i < segs.length; i++) {
      final seg = segs[i];
      final last = i == segs.length - 1;
      if (seg.endsWith('[]')) {
        final name = seg.substring(0, seg.length - 2);
        final list = node.putIfAbsent(name, () => [<String, dynamic>{}]);
        node = (list as List).first as Map<String, dynamic>;
      } else if (last) {
        node.putIfAbsent(seg, () => _leaf(types));
      } else {
        node = node.putIfAbsent(seg, () => <String, dynamic>{}) as Json;
      }
    }
  }
  return root;
}

Object _leaf(List<String> types) => switch (types.first) {
  'string' => 'x',
  'integer' => 1,
  'number' => 1.5,
  'boolean' => true,
  'object' => <String, dynamic>{},
  'array' => ['x'],
  final t => throw ArgumentError('unknown type $t'),
};

void main() {
  final contract = loadContract();
  final ops = (contract['operations'] as List).cast<Map<String, dynamic>>();

  test('every contract operation has a parser here', () {
    expect(ops.map((o) => o['id']).toSet(), parsers.keys.toSet());
  });

  test('the contract lists exactly the endpoints the client calls', () {
    final src = File('lib/src/castcasket_api.dart').readAsStringSync();
    final called = RegExp(r"'(/api/[^']+)'")
        .allMatches(src)
        .map(
          (m) => m[1]!.replaceAll(RegExp(r'\$\{[^}]+\}|\$\w+(\.\w+)*'), '{}'),
        )
        .toSet();
    final listed = ops
        .map((o) => (o['path'] as String).replaceAll(RegExp(r'\{\w+\}'), '{}'))
        .toSet();
    expect(listed, called);
  });

  for (final op in ops) {
    final id = op['id'] as String;
    test('$id: models read exactly the fields the contract lists', () {
      final fields = op['response'] as Map<String, dynamic>;
      final reads = <String>{};
      parsers[id]!(RecordingMap(sampleFor(fields), reads));
      expect(
        reads.difference(fields.keys.toSet()),
        isEmpty,
        reason:
            'The models read these fields but the contract does not list them',
      );
      expect(
        fields.keys.toSet().difference(reads),
        isEmpty,
        reason:
            'The contract lists these fields but the models never read them',
      );
    });
  }
}
