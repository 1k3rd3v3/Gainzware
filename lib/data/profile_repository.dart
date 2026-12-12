import 'dart:convert';

import 'package:drift/drift.dart';

import '../engine/engine.dart' as engine;
import '../library/exercise.dart' show Equipment;
import 'database.dart';

/// Dónde entrenas: cambia el equipo disponible y los pesos posibles.
enum TrainingLocation {
  home('Casa'),
  gym('Gimnasio');

  const TrainingLocation(this.label);
  final String label;
}

/// Perfil del atleta y su equipo, en tipos del dominio (no filas de SQL).
class AthleteProfile {
  AthleteProfile({
    required this.sex,
    required this.birthYear,
    required this.heightCm,
    this.targetGainPct = engine.defaultTargetGainPct,
    this.equipment = homeEquipment,
    this.handleKg = 2,
    Map<double, int>? plates,
    this.gymEquipment = const {},
    this.location = TrainingLocation.home,
  }) : plates = plates ?? homePlates;

  /// Equipo de casa actual (CLAUDE.md).
  static const homeEquipment = {Equipment.dumbbells, Equipment.flatBench, Equipment.step};
  static final homePlates = Map<double, int>.unmodifiable({2.0: 4, 1.0: 8, 0.5: 4});

  /// Equipo típico de un gimnasio comercial (sin máquinas, ADR 0008).
  static const typicalGymEquipment = {
    Equipment.dumbbells,
    Equipment.flatBench,
    Equipment.inclineBench,
    Equipment.step,
    Equipment.barbell,
    Equipment.squatRack,
    Equipment.pullUpBar,
  };

  final engine.Sex sex;
  final int birthYear;
  final double heightCm;
  final double targetGainPct;
  final Set<Equipment> equipment;
  final double handleKg;
  final Map<double, int> plates;

  /// Equipo del gimnasio (vacío = aún no tienes gimnasio).
  final Set<Equipment> gymEquipment;
  final TrainingLocation location;

  bool get atGym => location == TrainingLocation.gym;

  /// El equipo del lugar donde entrenas ahora: el plan y la biblioteca se
  /// adaptan a este.
  Set<Equipment> get activeEquipment => atGym ? gymEquipment : equipment;

  AthleteProfile copyWith({TrainingLocation? location, Set<Equipment>? gymEquipment, double? targetGainPct}) =>
      AthleteProfile(
        sex: sex,
        birthYear: birthYear,
        heightCm: heightCm,
        targetGainPct: targetGainPct ?? this.targetGainPct,
        equipment: equipment,
        handleKg: handleKg,
        plates: plates,
        gymEquipment: gymEquipment ?? this.gymEquipment,
        location: location ?? this.location,
      );

  int ageOn(DateTime date) => date.year - birthYear;
}

class ProfileRepository {
  ProfileRepository(this._db);

  final AppDatabase _db;

  Future<AthleteProfile?> load() async {
    final row = await _db.select(_db.userProfile).getSingleOrNull();
    return row == null ? null : fromRow(row);
  }

  Future<void> save(AthleteProfile p) =>
      _db.into(_db.userProfile).insertOnConflictUpdate(toCompanion(p));

  static AthleteProfile fromRow(ProfileRow r) => AthleteProfile(
        sex: engine.Sex.values.byName(r.sex),
        birthYear: r.birthYear,
        heightCm: r.heightCm,
        targetGainPct: r.targetGainPct,
        equipment: {
          for (final name in r.equipment.split(','))
            if (name.isNotEmpty) Equipment.values.byName(name),
        },
        handleKg: r.handleKg,
        plates: {
          for (final MapEntry(:key, :value)
              in (jsonDecode(r.platesJson) as Map<String, dynamic>).entries)
            double.parse(key): value as int,
        },
        gymEquipment: _equipment(r.gymEquipment),
        location: TrainingLocation.values.byName(r.location),
      );

  static Set<Equipment> _equipment(String csv) => {
        for (final name in csv.split(','))
          if (name.isNotEmpty) Equipment.values.byName(name),
      };

  static UserProfileCompanion toCompanion(AthleteProfile p) => UserProfileCompanion.insert(
        id: const Value(1),
        sex: p.sex.name,
        birthYear: p.birthYear,
        heightCm: p.heightCm,
        targetGainPct: p.targetGainPct,
        equipment: (p.equipment.map((e) => e.name).toList()..sort()).join(','),
        handleKg: p.handleKg,
        platesJson: jsonEncode({
          for (final MapEntry(:key, :value) in p.plates.entries) key.toString(): value,
        }),
        gymEquipment: Value((p.gymEquipment.map((e) => e.name).toList()..sort()).join(',')),
        location: Value(p.location.name),
      );
}
