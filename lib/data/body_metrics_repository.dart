import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';

/// Pose de una foto de progreso: siempre las mismas para poder compararlas.
enum PhotoPose {
  front('De frente'),
  side('De perfil'),
  back('De espaldas');

  const PhotoPose(this.label);
  final String label;
}

/// Medidas en cm (null = no medida ese día).
class Measurement {
  Measurement({required this.measuredAt, this.waistCm, this.armCm, this.chestCm, this.thighCm, this.id}) {
    if ([waistCm, armCm, chestCm, thighCm].every((v) => v == null)) {
      throw ArgumentError('Anota al menos una medida');
    }
  }

  final String? id;
  final DateTime measuredAt;
  final double? waistCm;
  final double? armCm;
  final double? chestCm;
  final double? thighCm;
}

/// Una foto sin la imagen (la imagen se pide aparte: pesa).
class PhotoInfo {
  const PhotoInfo({required this.id, required this.takenAt, required this.pose});

  final String id;
  final DateTime takenAt;
  final PhotoPose pose;
}

/// Medidas y fotos de progreso. Viven en la base cifrada; la pantalla que
/// las muestra pide huella o PIN antes (CLAUDE.md, privacidad).
class BodyMetricsRepository {
  BodyMetricsRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Future<void> addMeasurement(Measurement m) => _db.into(_db.bodyMeasurements).insert(
        BodyMeasurementsCompanion.insert(
          id: _uuid.v4(),
          measuredAt: m.measuredAt.toUtc(),
          waistCm: Value(m.waistCm),
          armCm: Value(m.armCm),
          chestCm: Value(m.chestCm),
          thighCm: Value(m.thighCm),
        ),
      );

  /// De la más antigua a la más reciente.
  Future<List<Measurement>> measurements() async {
    final rows = await (_db.select(_db.bodyMeasurements)..orderBy([(m) => OrderingTerm.asc(m.measuredAt)])).get();
    return [
      for (final r in rows)
        Measurement(
          id: r.id,
          measuredAt: r.measuredAt.toLocal(),
          waistCm: r.waistCm,
          armCm: r.armCm,
          chestCm: r.chestCm,
          thighCm: r.thighCm,
        ),
    ];
  }

  /// Guarda una foto YA limpia (sin EXIF) en PNG.
  Future<String> addPhoto({required PhotoPose pose, required Uint8List png, required DateTime takenAt}) async {
    final id = _uuid.v4();
    await _db.into(_db.progressPhotos).insert(
          ProgressPhotosCompanion.insert(id: id, takenAt: takenAt.toUtc(), pose: pose.name, png: png),
        );
    return id;
  }

  /// Fotos de la más reciente a la más antigua, sin cargar las imágenes.
  Future<List<PhotoInfo>> photos() async {
    final q = _db.selectOnly(_db.progressPhotos)
      ..addColumns([_db.progressPhotos.id, _db.progressPhotos.takenAt, _db.progressPhotos.pose])
      ..orderBy([OrderingTerm.desc(_db.progressPhotos.takenAt)]);
    return [
      for (final r in await q.get())
        PhotoInfo(
          id: r.read(_db.progressPhotos.id)!,
          takenAt: r.read(_db.progressPhotos.takenAt)!.toLocal(),
          pose: PhotoPose.values.byName(r.read(_db.progressPhotos.pose)!),
        ),
    ];
  }

  Future<Uint8List?> photoBytes(String id) async =>
      (await (_db.select(_db.progressPhotos)..where((p) => p.id.equals(id))).getSingleOrNull())?.png;

  /// Borra una foto de verdad (no es un registro de entrenamiento: es tuya
  /// y puedes quitarla).
  Future<void> deletePhoto(String id) => (_db.delete(_db.progressPhotos)..where((p) => p.id.equals(id))).go();
}
