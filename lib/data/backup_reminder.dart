import 'connection.dart';

/// Recuerda exportar: el teléfono lo administra un tercero y podría
/// borrarse a distancia, así que "0 pérdidas" exige una copia fuera de él
/// (CLAUDE.md). El aviso es local; no sube nada a ningún sitio.
class BackupReminder {
  const BackupReminder(this._secrets);

  final SecretStore _secrets;

  static const _key = 'gainzware.last_export_at.v1';

  /// Una semana: con 3–4 sesiones por semana, perder más de 7 días sería
  /// perder varias sesiones y pesajes. Criterio práctico, no científico.
  static const remindAfter = Duration(days: 7);

  Future<DateTime?> lastExport() async {
    try {
      final v = await _secrets.read(_key);
      return v == null ? null : DateTime.tryParse(v)?.toLocal();
    } catch (_) {
      return null; // sin almacén disponible: no se puede saber
    }
  }

  Future<void> markExported(DateTime at) => _secrets.write(_key, at.toUtc().toIso8601String());

  /// Hay que avisar si hay datos y nunca se exportó, o si pasó una semana.
  static bool isDue({required DateTime? last, required DateTime now, required bool hasData}) =>
      hasData && (last == null || now.difference(last) >= remindAfter);
}
