// Small helpers for lenient JSON parsing.
typedef Json = Map<String, dynamic>;

int? asInt(Object? v) => v is num ? v.toInt() : null;
String? asString(Object? v) => v is String ? v : null;
DateTime? asDate(Object? v) => v is String ? DateTime.tryParse(v) : null;
List<T> asList<T>(Object? v, T Function(Json) f) =>
    v is List ? v.whereType<Map<String, dynamic>>().map(f).toList() : <T>[];
List<String> asStrings(Object? v) =>
    v is List ? v.whereType<String>().toList() : const [];
bool asBool(Object? v) => v == true;
