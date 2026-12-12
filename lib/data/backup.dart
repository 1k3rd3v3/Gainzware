/// Exportación cifrada y restauración de todos los datos.
/// Decisión, formato y riesgos: docs/decisions/0003-exportacion-cifrada.md
library;

import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';

import 'connection.dart' show SecretStore;
import 'database.dart';

// ---------------------------------------------------------------------------
// Código de recuperación
// ---------------------------------------------------------------------------

const recoveryCodeName = 'gainzware.recovery_code.v1';

/// 15 bytes = 120 bits = 24 caracteres Base32.
const _recoveryBytes = 15;

/// Base32 de Crockford: sin I, L, O ni U, para que no se confundan al copiar.
const _crockford = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// Convierte bytes en un código legible: `7K2M-QX9P-...` (6 grupos de 4).
String encodeRecoveryCode(List<int> bytes) {
  if (bytes.length != _recoveryBytes) {
    throw ArgumentError('Se esperaban $_recoveryBytes bytes');
  }
  final chars = StringBuffer();
  var buffer = 0;
  var bits = 0;
  for (final byte in bytes) {
    buffer = (buffer << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      chars.write(_crockford[(buffer >> bits) & 31]);
    }
    buffer &= (1 << bits) - 1; // descarta los bits ya escritos
  }
  final code = chars.toString();
  return [for (var i = 0; i < code.length; i += 4) code.substring(i, i + 4)]
      .join('-');
}

/// Lee un código tecleado por el usuario. Tolera minúsculas, espacios,
/// guiones y las confusiones típicas O→0, I/L→1.
Uint8List parseRecoveryCode(String input) {
  final normalized = input
      .toUpperCase()
      .replaceAll(RegExp(r'[\s-]'), '')
      .replaceAll('O', '0')
      .replaceAll(RegExp('[IL]'), '1');
  if (normalized.length != 24) {
    throw const FormatException(
        'El código debe tener 24 caracteres (6 grupos de 4)');
  }
  final bytes = <int>[];
  var buffer = 0;
  var bits = 0;
  for (final char in normalized.split('')) {
    final value = _crockford.indexOf(char);
    if (value < 0) throw FormatException('Carácter inválido en el código: $char');
    buffer = (buffer << 5) | value;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      bytes.add((buffer >> bits) & 0xff);
      buffer &= (1 << bits) - 1;
    }
  }
  return Uint8List.fromList(bytes);
}

/// Devuelve el código guardado o crea uno. Si [created] es `true`, la UI
/// DEBE mostrarlo para que el usuario lo anote: es la única forma de
/// restaurar si el teléfono se pierde.
Future<({String code, bool created})> obtainRecoveryCode(
  SecretStore store, [
  Random? random,
]) async {
  final existing = await store.read(recoveryCodeName);
  if (existing != null) {
    parseRecoveryCode(existing); // valida que no esté corrupto
    return (code: existing, created: false);
  }
  final r = random ?? Random.secure();
  final code = encodeRecoveryCode([for (var i = 0; i < _recoveryBytes; i++) r.nextInt(256)]);
  await store.write(recoveryCodeName, code);
  if (await store.read(recoveryCodeName) != code) {
    throw StateError('No se pudo guardar el código de recuperación');
  }
  return (code: code, created: true);
}

// ---------------------------------------------------------------------------
// Formato del archivo
// ---------------------------------------------------------------------------

const _magic = [0x47, 0x5A, 0x57, 0x42]; // "GZWB"
const _formatVersion = 1;
const _saltLength = 16;
const _nonceLength = 12;
const _macLength = 16;
const _headerLength = 4 + 1 + _saltLength + _nonceLength;

/// Código incorrecto, o el archivo fue alterado o está dañado. AES-GCM no
/// distingue entre estos casos, a propósito: no le da pistas a un atacante.
class BackupAuthenticationException implements Exception {
  const BackupAuthenticationException();

  @override
  String toString() => 'BackupAuthenticationException: código de recuperación '
      'incorrecto, o el archivo fue modificado o está dañado.';
}

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

class RestoreReport {
  const RestoreReport({
    required this.inserted,
    required this.alreadyPresent,
    required this.conflictingSetEvents,
  });

  /// Filas nuevas que entraron a la base.
  final int inserted;

  /// Filas que ya existían (restaurar dos veces no duplica nada).
  final int alreadyPresent;

  /// Correcciones del archivo que chocaron con una corrección local de la
  /// misma serie. Se conserva la local; estas no se importaron.
  final List<String> conflictingSetEvents;
}

// Fechas como texto ISO-8601 (UTC): el archivo descifrado se puede leer.
const _serializer = ValueSerializer.defaults(serializeDateTimeValuesAsString: true);

/// Perfil desde una exportación. Las anteriores al esquema 4 no traen el
/// gimnasio: se completan con "en casa, sin gimnasio".
ProfileRow profileRowFromJson(Map<String, dynamic> json) => ProfileRow.fromJson(
      {'gymEquipment': '', 'location': 'home', ...json},
      serializer: _serializer,
    );

/// Perfil a JSON, igual que en la exportación (para tests y diagnóstico).
Map<String, dynamic> profileRowToJson(ProfileRow row) => row.toJson(serializer: _serializer);

final _aes = AesGcm.with256bits();
final _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

Future<SecretKey> _deriveKey(String recoveryCode, List<int> salt) => _hkdf.deriveKey(
      secretKey: SecretKey(parseRecoveryCode(recoveryCode)),
      nonce: salt,
      info: utf8.encode('gainzware-export-v1'),
    );

class BackupService {
  BackupService(this._db, {Random? random, DateTime Function()? clock})
      : _random = random ?? Random.secure(),
        _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final Random _random;
  final DateTime Function() _clock;

  Future<Uint8List> export(String recoveryCode) async {
    final payload = await _db.transaction(() async => {
          'app': 'gainzware',
          'schemaVersion': _db.schemaVersion,
          'exportedAt': _clock().toUtc().toIso8601String(),
          'sessions': [
            for (final r in await _db.select(_db.sessions).get())
              r.toJson(serializer: _serializer),
          ],
          'setEvents': [
            for (final r in await _db.select(_db.setEvents).get())
              r.toJson(serializer: _serializer),
          ],
          'weightEntries': [
            for (final r in await _db.select(_db.weightEntries).get())
              r.toJson(serializer: _serializer),
          ],
          'intakeEntries': [
            for (final r in await _db.select(_db.intakeEntries).get())
              r.toJson(serializer: _serializer),
          ],
          'profile': (await _db.select(_db.userProfile).getSingleOrNull())
              ?.toJson(serializer: _serializer),
          'plan': (await _db.select(_db.trainingPlan).getSingleOrNull())
              ?.toJson(serializer: _serializer),
          'checkins': [
            for (final r in await _db.select(_db.checkins).get())
              r.toJson(serializer: _serializer),
          ],
          // Las fotos NO van: pesarían megas. Las medidas sí (son pocas cifras).
          'measurements': [
            for (final r in await _db.select(_db.bodyMeasurements).get())
              r.toJson(serializer: _serializer),
          ],
          'feedback': [
            for (final r in await _db.select(_db.muscleFeedbackEntries).get())
              r.toJson(serializer: _serializer),
          ],
        });

    // Comprimir ANTES de cifrar: lo cifrado parece ruido y no se comprime.
    final plaintext = gzip.encode(utf8.encode(jsonEncode(payload)));

    final salt = [for (var i = 0; i < _saltLength; i++) _random.nextInt(256)];
    final nonce = [for (var i = 0; i < _nonceLength; i++) _random.nextInt(256)];
    final header = [..._magic, _formatVersion, ...salt, ...nonce];

    final box = await _aes.encrypt(
      plaintext,
      secretKey: await _deriveKey(recoveryCode, salt),
      nonce: nonce,
      aad: header, // la cabecera queda autenticada: alterarla se detecta
    );
    return Uint8List.fromList([...header, ...box.cipherText, ...box.mac.bytes]);
  }

  Future<RestoreReport> restore(Uint8List file, String recoveryCode) async {
    final payload = await _decrypt(file, recoveryCode);

    if (payload['app'] != 'gainzware') {
      throw const BackupFormatException('No es una exportación de Gainzware');
    }
    final version = payload['schemaVersion'];
    if (version is! int || version > _db.schemaVersion) {
      throw BackupFormatException(
        'La exportación es de una versión más nueva de la app (esquema $version).',
      );
    }

    // Una exportación de una versión anterior puede no tener todas las
    // tablas (p. ej. `checkins` llegó en el esquema 3): falta = vacía.
    List<Map<String, dynamic>> rows(String name) =>
        ((payload[name] as List?) ?? const []).cast<Map<String, dynamic>>();

    return _db.transaction(() async {
      var inserted = 0;
      var present = 0;
      final conflicts = <String>[];

      // Sesiones primero: las series las referencian.
      final sessionIds = {for (final r in await _db.select(_db.sessions).get()) r.id};
      for (final json in rows('sessions')) {
        final row = SessionRow.fromJson(json, serializer: _serializer);
        if (sessionIds.contains(row.id)) {
          present++;
        } else {
          await _db.into(_db.sessions).insert(row);
          inserted++;
        }
      }

      // Eventos de series en el orden en que se escribieron: así cada
      // corrección encuentra ya insertada la versión que reemplaza.
      final existing = await _db.select(_db.setEvents).get();
      final eventIds = {for (final e in existing) e.id};
      final replacedBy = {
        for (final e in existing)
          if (e.supersedes != null) e.supersedes!: e.id,
      };
      final skipped = <String>{};
      final events = rows('setEvents')
          .map((j) => SetEventRow.fromJson(j, serializer: _serializer))
          .toList()
        ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

      for (final e in events) {
        if (eventIds.contains(e.id)) {
          present++;
          continue;
        }
        final target = e.supersedes;
        if (target != null) {
          // Choca con una corrección local de la misma versión, o depende
          // de un evento que ya se descartó por conflicto.
          final other = replacedBy[target];
          if (skipped.contains(target) || (other != null && other != e.id)) {
            skipped.add(e.id);
            conflicts.add(e.id);
            continue;
          }
          replacedBy[target] = e.id;
        }
        await _db.into(_db.setEvents).insert(e);
        eventIds.add(e.id);
        inserted++;
      }

      final weightIds = <String>{};
      final externalIds = <String>{};
      for (final w in await _db.select(_db.weightEntries).get()) {
        weightIds.add(w.id);
        if (w.externalId != null) externalIds.add(w.externalId!);
      }
      for (final json in rows('weightEntries')) {
        final row = WeightRow.fromJson(json, serializer: _serializer);
        final duplicate = weightIds.contains(row.id) ||
            (row.externalId != null && externalIds.contains(row.externalId));
        if (duplicate) {
          present++;
        } else {
          await _db.into(_db.weightEntries).insert(row);
          inserted++;
        }
      }

      final intakeIds = {for (final r in await _db.select(_db.intakeEntries).get()) r.id};
      for (final json in rows('intakeEntries')) {
        final row = IntakeRow.fromJson(json, serializer: _serializer);
        if (intakeIds.contains(row.id)) {
          present++;
        } else {
          await _db.into(_db.intakeEntries).insert(row);
          inserted++;
        }
      }

      // Perfil (desde el esquema 2). Si ya hay uno local, se conserva el local.
      final profileJson = payload['profile'];
      if (profileJson is Map<String, dynamic>) {
        if (await _db.select(_db.userProfile).getSingleOrNull() == null) {
          await _db.into(_db.userProfile).insert(
                profileRowFromJson(profileJson),
              );
          inserted++;
        } else {
          present++;
        }
      }

      // Plan (desde el esquema 3). Si ya hay uno local, se conserva el local.
      final planJson = payload['plan'];
      if (planJson is Map<String, dynamic>) {
        if (await _db.select(_db.trainingPlan).getSingleOrNull() == null) {
          // Exportaciones anteriores al esquema 6 no traen la personalización.
          await _db.into(_db.trainingPlan).insert(
                PlanRow.fromJson({
                  'priorities': '',
                  'sessionMinutes': defaultSessionMinutes,
                  'joints': '',
                  'favorites': '',
                  'banned': '',
                  'recoveryProfile': '',
                  ...planJson,
                }, serializer: _serializer),
              );
          inserted++;
        } else {
          present++;
        }
      }

      // Disposición diaria: un registro por día; gana el local si ya existe.
      final checkinDays = {for (final r in await _db.select(_db.checkins).get()) r.day};
      for (final json in rows('checkins')) {
        final row = CheckinRow.fromJson(json, serializer: _serializer);
        if (checkinDays.contains(row.day)) {
          present++;
        } else {
          await _db.into(_db.checkins).insert(row);
          inserted++;
        }
      }

      // Medidas: por id, igual que las series (restaurar dos veces no duplica).
      final measurementIds = {for (final r in await _db.select(_db.bodyMeasurements).get()) r.id};
      for (final json in rows('measurements')) {
        final row = MeasurementRow.fromJson(json, serializer: _serializer);
        if (measurementIds.contains(row.id)) {
          present++;
        } else {
          await _db.into(_db.bodyMeasurements).insert(row);
          inserted++;
        }
      }

      // Feedback por músculo: una fila por sesión y músculo; gana el local.
      final sessionsNow = {for (final r in await _db.select(_db.sessions).get()) r.id};
      final feedbackKeys = {
        for (final r in await _db.select(_db.muscleFeedbackEntries).get()) '${r.sessionId}/${r.muscle}',
      };
      for (final json in rows('feedback')) {
        final row = FeedbackRow.fromJson(json, serializer: _serializer);
        if (feedbackKeys.contains('${row.sessionId}/${row.muscle}') || !sessionsNow.contains(row.sessionId)) {
          present++;
        } else {
          await _db.into(_db.muscleFeedbackEntries).insert(row);
          inserted++;
        }
      }

      return RestoreReport(
        inserted: inserted,
        alreadyPresent: present,
        conflictingSetEvents: conflicts,
      );
    });
  }

  Future<Map<String, dynamic>> _decrypt(Uint8List file, String recoveryCode) async {
    if (file.length < _headerLength + _macLength ||
        !_listEquals(file.sublist(0, 4), _magic)) {
      throw const BackupFormatException('El archivo no es una exportación de Gainzware');
    }
    if (file[4] != _formatVersion) {
      throw BackupFormatException('Formato de exportación no soportado: v${file[4]}');
    }
    final salt = file.sublist(5, 5 + _saltLength);
    final nonce = file.sublist(5 + _saltLength, _headerLength);
    final cipherText = file.sublist(_headerLength, file.length - _macLength);
    final mac = Mac(file.sublist(file.length - _macLength));

    final List<int> plaintext;
    try {
      plaintext = await _aes.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: mac),
        secretKey: await _deriveKey(recoveryCode, salt),
        aad: file.sublist(0, _headerLength),
      );
    } on SecretBoxAuthenticationError {
      throw const BackupAuthenticationException();
    }
    return jsonDecode(utf8.decode(gzip.decode(plaintext))) as Map<String, dynamic>;
  }
}

bool _listEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
