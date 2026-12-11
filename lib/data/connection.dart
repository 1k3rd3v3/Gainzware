/// Cómo se abre la base de datos cifrada y dónde vive su llave.
/// Decisión y riesgos: docs/decisions/0002-base-de-datos-local-cifrada.md
library;

import 'dart:io';
import 'dart:math';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart';

import 'database.dart';

const databaseKeyName = 'gainzware.database_key.v1';
const databaseFileName = 'gainzware.db';

/// 32 bytes en hexadecimal = 64 caracteres [0-9a-f].
final _hexKey = RegExp(r'^[0-9a-f]{64}$');

/// Almacén de secretos. En el teléfono es el Android Keystore; en los tests,
/// un mapa en memoria.
abstract interface class SecretStore {
  Future<String?> read(String name);
  Future<void> write(String name, String value);
}

/// Secretos en memoria: para tests y para cuando el Keystore no existe.
class MemorySecretStore implements SecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String name) async => values[name];

  @override
  Future<void> write(String name, String value) async => values[name] = value;
}

class SecureStorageSecretStore implements SecretStore {
  const SecureStorageSecretStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String name) => _storage.read(key: name);

  @override
  Future<void> write(String name, String value) =>
      _storage.write(key: name, value: value);
}

/// La base existe pero su llave desapareció (p. ej. se borraron los datos
/// del Keystore). No se crea una base nueva encima: eso destruiría la vieja.
class DatabaseKeyLostException implements Exception {
  const DatabaseKeyLostException();

  @override
  String toString() =>
      'DatabaseKeyLostException: la base de datos existe pero su llave de '
      'cifrado no está en el almacén seguro. Restaura desde una exportación.';
}

String generateDatabaseKey([Random? random]) {
  final r = random ?? Random.secure();
  return [for (var i = 0; i < 32; i++) r.nextInt(256).toRadixString(16).padLeft(2, '0')]
      .join();
}

Future<String> obtainDatabaseKey(
  SecretStore store, {
  required bool databaseFileExists,
}) async {
  final existing = await store.read(databaseKeyName);
  if (existing != null) {
    if (!_hexKey.hasMatch(existing)) {
      throw StateError('La llave guardada está corrupta');
    }
    return existing;
  }
  if (databaseFileExists) throw const DatabaseKeyLostException();

  final key = generateDatabaseKey();
  await store.write(databaseKeyName, key);
  // Releer: si el almacén falló en silencio, mejor saberlo antes de cifrar
  // datos con una llave que no podremos recuperar.
  if (await store.read(databaseKeyName) != key) {
    throw StateError('No se pudo guardar la llave en el almacén seguro');
  }
  return key;
}

/// Se ejecuta en cada conexión, antes de cualquier consulta.
void configureConnection(CommonDatabase db, String keyHex) {
  if (!_hexKey.hasMatch(keyHex)) {
    throw ArgumentError('La llave debe tener 64 caracteres hexadecimales');
  }
  // La llave va PRIMERO: sobre un archivo cifrado, cualquier consulta previa
  // falla porque SQLite no puede leerlo.
  // Interpolar es seguro: el regex garantiza que solo hay [0-9a-f].
  db.execute("PRAGMA key = '$keyHex';");

  // Con SQLite normal, `PRAGMA key` se ignora EN SILENCIO y todo quedaría
  // sin cifrar. Esta función solo existe en SQLite3 Multiple Ciphers: si el
  // motor equivocado se coló en el build, fallamos aquí.
  db.select('SELECT sqlite3mc_version();');

  // Con una llave incorrecta, la primera lectura del esquema falla.
  db.select('SELECT count(*) FROM sqlite_master;');

  db.execute('PRAGMA journal_mode = WAL;');
  // FULL: una transacción confirmada sobrevive a un corte de energía.
  db.execute('PRAGMA synchronous = FULL;');
  db.execute('PRAGMA foreign_keys = ON;');
}

Future<AppDatabase> openAppDatabase({
  SecretStore store = const SecureStorageSecretStore(),
}) async {
  // Directorio privado de la app: otras apps no pueden leerlo.
  final dir = await getApplicationSupportDirectory();
  final path = '${dir.path}/$databaseFileName';
  final key = await obtainDatabaseKey(
    store,
    databaseFileExists: File(path).existsSync(),
  );
  return AppDatabase(
    driftDatabase(
      name: 'gainzware',
      native: DriftNativeOptions(
        databasePath: () async => path,
        setup: (db) => configureConnection(db, key),
      ),
    ),
  );
}
