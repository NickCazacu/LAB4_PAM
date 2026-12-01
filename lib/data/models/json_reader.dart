import '../../core/error/exceptions.dart';

/// Small helpers that read typed values from a decoded JSON map and throw a
/// clear [ParsingException] when a required field is missing or has the
/// wrong type.
extension JsonReader on Map<String, dynamic> {
  T require<T>(String key) {
    final value = this[key];
    if (value is T) return value;
    throw ParsingException(
      'Field "$key" should be $T but was ${value.runtimeType}',
    );
  }

  T? optional<T>(String key) {
    final value = this[key];
    return value is T ? value : null;
  }

  String string(String key, [String fallback = '']) =>
      optional<String>(key) ?? fallback;

  Map<String, dynamic> object(String key) => require<Map<String, dynamic>>(key);

  List<T> list<T>(String key, T Function(Map<String, dynamic>) fromJson) =>
      (optional<List<dynamic>>(key) ?? const [])
          .map((e) => fromJson(asJsonObject(e)))
          .toList();
}

Map<String, dynamic> asJsonObject(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw ParsingException('Expected a JSON object but got ${value.runtimeType}');
}

List<dynamic> asJsonList(Object? value) {
  if (value is List<dynamic>) return value;
  throw ParsingException('Expected a JSON array but got ${value.runtimeType}');
}
