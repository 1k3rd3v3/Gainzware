import 'dart:convert';

import 'package:drift/drift.dart';

import '../engine/engine.dart' as engine;
import '../library/exercise.dart' show Equipment;
import 'database.dart';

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
  }) : plates = plates ?? homePlates;

  /// Equipo de casa actual (CLAUDE.md).
  static const homeEquipment = {Equipment.dumbbells, Equipment.flatBench, Equipment.step};
  static final homePlates = Map<double, int>.unmodifiable({2.0: 4, 1.0: 8, 0.5: 4});

  final engine.Sex sex;
  final int birthYear;
  final double heightCm;
  final double targetGainPct;
  final Set<Equipment> equipment;
  final double handleKg;
  final Map<double, int> plates;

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
      );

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
      );
}
