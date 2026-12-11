/// Lectura estricta de YAML, compartida por ejercicios y divisiones.
library;

class LibraryFormatException implements Exception {
  const LibraryFormatException(this.message);

  final String message;

  @override
  String toString() => 'LibraryFormatException: $message';
}

/// Lector estricto de un objeto YAML: falla con la ruta exacta si falta un
/// campo, tiene el tipo equivocado o hay claves desconocidas (erratas).
class YamlFields {
  YamlFields(Object? value, this.path) : _map = _asMap(value, path);

  final Map<String, Object?> _map;
  final String path;
  final _read = <String>{};

  static Map<String, Object?> _asMap(Object? value, String path) {
    if (value is Map) return value.map((k, v) => MapEntry(k.toString(), v));
    throw LibraryFormatException('$path: se esperaba un objeto');
  }

  Object? _get(String key) {
    _read.add(key);
    return _map[key];
  }

  Never _fail(String key, String expected) =>
      throw LibraryFormatException('$path.$key: $expected');

  String string(String key) {
    final v = _get(key);
    if (v is String && v.trim().isNotEmpty) return v.trim();
    _fail(key, 'se esperaba texto no vacío');
  }

  int integer(String key) {
    final v = _get(key);
    if (v is int) return v;
    _fail(key, 'se esperaba un número entero');
  }

  int degrees(String key) {
    final v = integer(key);
    if (v < 0 || v > 180) _fail(key, 'los grados deben estar entre 0 y 180');
    return v;
  }

  /// Entero opcional dentro de [min]–[max] (null si la clave no está).
  int? optInteger(String key, {required int min, required int max}) {
    final v = _get(key);
    if (v == null) return null;
    if (v is! int) _fail(key, 'se esperaba un número entero');
    if (v < min || v > max) _fail(key, 'debe estar entre $min y $max');
    return v;
  }

  bool boolean(String key) {
    final v = _get(key);
    if (v is bool) return v;
    _fail(key, 'se esperaba true o false');
  }

  List<Object?> list(String key, {bool optional = false}) {
    final v = _get(key);
    if (v == null && optional) return const [];
    if (v is List) return v;
    _fail(key, 'se esperaba una lista');
  }

  List<String> strings(String key, {bool optional = false}) {
    final items = list(key, optional: optional);
    if (!optional && items.isEmpty) _fail(key, 'la lista no puede estar vacía');
    return [
      for (final item in items)
        if (item is String && item.trim().isNotEmpty)
          item.trim()
        else
          _fail(key, 'cada elemento debe ser texto no vacío'),
    ];
  }

  T enumValue<T extends Enum>(String key, List<T> values) =>
      _byName(values, string(key), '$path.$key');

  Set<T> enumSet<T extends Enum>(String key, List<T> values, {bool optional = false}) {
    final names = strings(key, optional: optional);
    final set = {for (final n in names) _byName(values, n, '$path.$key')};
    if (set.length != names.length) _fail(key, 'valores repetidos');
    return set;
  }

  /// La clave está presente (sin marcarla como leída).
  bool has(String key) => _map.containsKey(key);

  YamlFields child(String key) => YamlFields(_get(key), '$path.$key');

  YamlFields? optChild(String key) {
    final v = _get(key);
    return v == null ? null : YamlFields(v, '$path.$key');
  }

  void done() {
    final unknown = _map.keys.toSet().difference(_read);
    if (unknown.isNotEmpty) {
      throw LibraryFormatException(
          '$path: claves desconocidas $unknown (¿error de escritura?)');
    }
  }
}

T _byName<T extends Enum>(List<T> values, String name, String path) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw LibraryFormatException(
      '$path: "$name" no es válido; opciones: ${values.map((v) => v.name).join(', ')}');
}
