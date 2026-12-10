import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

void main() {
  final monday = DateTime(2026, 12, 7);
  final exercises = {
    'db_bench': ExerciseProfile(
      id: 'db_bench',
      primary: {Muscle.chest},
      secondary: {Muscle.triceps, Muscle.frontDelts},
      isCompound: true,
    ),
    'db_row': ExerciseProfile(
      id: 'db_row',
      primary: {Muscle.lats, Muscle.upperBack},
      secondary: {Muscle.biceps},
      isCompound: true,
    ),
  };

  WorkSet s(String exercise, int? rir, {int day = 1, bool warmup = false}) =>
      WorkSet(
        sessionId: 'w$day',
        exerciseId: exercise,
        loadKg: 20,
        reps: 10,
        rir: rir,
        performedAt: monday.add(Duration(days: day, hours: 18)),
        isWarmup: warmup,
      );

  test('cuenta series duras: principal 1, secundario 0.5', () {
    final sets = [
      for (var i = 0; i < 4; i++) s('db_bench', 2),
      s('db_bench', 2, warmup: true), // calentamiento: no cuenta
      s('db_bench', 6), // RIR 6: demasiado lejos del fallo
      for (var i = 0; i < 3; i++) s('db_row', null), // sin RIR: cuenta
      s('db_row', 1, day: 8), // semana siguiente: fuera de rango
    ];
    final v = hardSetsPerMuscle(
      sets: sets,
      exercises: exercises,
      from: monday,
      to: monday.add(const Duration(days: 7)),
    );
    expect(v[Muscle.chest], 4);
    expect(v[Muscle.triceps], 2);
    expect(v[Muscle.frontDelts], 2);
    expect(v[Muscle.lats], 3);
    expect(v[Muscle.biceps], 1.5);
  });

  test('un ejercicio sin perfil es un error, no se ignora en silencio', () {
    expect(
      () => hardSetsPerMuscle(
        sets: [s('desconocido', 2)],
        exercises: exercises,
        from: monday,
        to: monday.add(const Duration(days: 7)),
      ),
      throwsArgumentError,
    );
  });

  test('evaluación contra el rango 10–20', () {
    expect(assessWeeklyVolume(Muscle.chest, 8).value, VolumeStatus.belowRange);
    expect(assessWeeklyVolume(Muscle.chest, 10).value, VolumeStatus.inRange);
    expect(assessWeeklyVolume(Muscle.chest, 20).value, VolumeStatus.inRange);
    expect(assessWeeklyVolume(Muscle.chest, 22).value, VolumeStatus.aboveRange);
  });

  test('un músculo no puede ser principal y secundario a la vez', () {
    expect(
      () => ExerciseProfile(
        id: 'x',
        primary: {Muscle.chest},
        secondary: {Muscle.chest},
        isCompound: true,
      ),
      throwsArgumentError,
    );
  });
}
