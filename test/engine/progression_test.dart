import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

void main() {
  final now = DateTime(2026, 12, 10, 18);
  final p = Prescription(
    exerciseId: 'db_bench',
    repMin: 8,
    repMax: 12,
    targetRir: 2,
    sets: 3,
  );
  final ladder = LoadLadder([18, 20, 22, 24]);

  /// Una sesión de varias series con el mismo peso y RIR.
  List<WorkSet> session(String id, double load, List<int> reps, int? rir,
          int daysAgo) =>
      [
        for (var i = 0; i < reps.length; i++)
          WorkSet(
            sessionId: id,
            exerciseId: 'db_bench',
            loadKg: load,
            reps: reps[i],
            rir: rir,
            performedAt: now.subtract(Duration(days: daysAgo, minutes: -i * 3)),
          ),
      ];

  Recommendation<NextTarget> run(List<WorkSet> history, [LoadLadder? l]) =>
      nextTarget(prescription: p, history: history, ladder: l ?? ladder);

  test('sin historial → calibrar', () {
    final r = run(const []);
    expect(r.value.action, ProgressionAction.calibrate);
    expect(r.why.ruleId, 'progression.calibrate');
  });

  test('dentro del rango → una repetición más sobre la serie más baja', () {
    final r = run(session('s1', 20, [10, 9, 9], 2, 0));
    expect(r.value.action, ProgressionAction.addReps);
    expect(r.value.loadKg, 20);
    expect(r.value.targetReps, 10);
  });

  test('tope del rango con RIR objetivo → sube peso y predice reps', () {
    // e1RM = 20 × (1 + 14/30) = 29.33; con 22 kg: 10 reps al fallo − RIR 2 = 8.
    final r = run(session('s1', 20, [12, 12, 12], 2, 0));
    expect(r.value.action, ProgressionAction.increaseLoad);
    expect(r.value.loadKg, 22);
    expect(r.value.targetReps, 8);
    expect(r.why.inputs['salto_pct'], 10);
  });

  test('salto demasiado grande (10 → 12.5 kg) → extender rango', () {
    // e1RM = 14.67; con 12.5 kg: 5.2 reps al fallo − 2 = 3 < 8.
    final r = run(session('s1', 10, [12, 12, 12], 2, 0), LoadLadder([10, 12.5]));
    expect(r.value.action, ProgressionAction.extendRepRange);
    expect(r.value.loadKg, 10);
    expect(r.value.targetReps, 13);
    expect(r.why.ruleId, 'progression.extend_jump_too_big');
  });

  test('sin peso mayor disponible → extender rango', () {
    final r = run(session('s1', 20, [12, 12, 12], 2, 0), LoadLadder([20]));
    expect(r.value.action, ProgressionAction.extendRepRange);
    expect(r.value.targetReps, 13);
    expect(r.why.ruleId, 'progression.extend_no_heavier_load');
  });

  test('tope del rango pero al fallo → consolidar antes de subir', () {
    final r = run(session('s1', 20, [12, 12, 12], 0, 0));
    expect(r.value.action, ProgressionAction.hold);
    expect(r.value.targetReps, 12);
    expect(r.why.ruleId, 'progression.hold_effort_too_high');
  });

  test('series incompletas → no sube aunque llegue al tope', () {
    final r = run(session('s1', 20, [12, 12], 2, 0));
    expect(r.value.action, ProgressionAction.addReps);
    expect(r.value.targetReps, 12);
    expect(r.why.summary, contains('completa las 3 series'));
  });

  test('un mal día → repetir el mismo peso', () {
    final r = run([
      ...session('s1', 20, [9, 9, 8], 2, 3),
      ...session('s2', 20, [7, 6, 6], 0, 0),
    ]);
    expect(r.value.action, ProgressionAction.hold);
    expect(r.value.loadKg, 20);
    expect(r.why.ruleId, 'progression.hold_after_bad_session');
  });

  test('dos sesiones seguidas bajo el rango → bajar al peso anterior', () {
    final r = run([
      ...session('s1', 20, [7, 6, 6], 0, 3),
      ...session('s2', 20, [7, 6, 6], 0, 0),
    ]);
    expect(r.value.action, ProgressionAction.decreaseLoad);
    expect(r.value.loadKg, 18);
    expect(r.value.targetReps, 8);
  });

  test('bajo el rango sin peso menor → mantener y sugerir variante', () {
    final r = run([
      ...session('s1', 20, [7, 6, 6], 0, 3),
      ...session('s2', 20, [7, 6, 6], 0, 0),
    ], LoadLadder([20, 22]));
    expect(r.value.action, ProgressionAction.hold);
    expect(r.why.ruleId, 'progression.hold_no_lighter_load');
  });

  test('los calentamientos no afectan la decisión', () {
    final r = run([
      WorkSet(
        sessionId: 's1',
        exerciseId: 'db_bench',
        loadKg: 10,
        reps: 5,
        performedAt: now.subtract(const Duration(minutes: 10)),
        isWarmup: true,
      ),
      ...session('s1', 20, [10, 9, 9], 2, 0),
    ]);
    expect(r.value.loadKg, 20);
    expect(r.value.targetReps, 10);
  });

  group('mancuernas ajustables', () {
    // Maneral de 2 kg; 4 discos de 0.5, 4 de 1.25 y 4 de 2.5.
    final plates = {0.5: 4, 1.25: 4, 2.5: 4};

    test('par de mancuernas: un par de cada disco por mancuerna', () {
      final l = LoadLadder.fromAdjustableDumbbells(handleKg: 2, plates: plates);
      expect(l.loadsKg, [2, 3, 4.5, 5.5, 7, 8, 9.5, 10.5]);
    });

    test('una sola mancuerna: todos los discos disponibles', () {
      final l = LoadLadder.fromAdjustableDumbbells(
        handleKg: 2,
        plates: plates,
        dumbbells: 1,
      );
      expect(l.loadsKg.first, 2);
      expect(l.loadsKg.last, 19); // 2 + 0.5×4 + 1.25×4 + 2.5×4
    });

    group('equipo real de casa (maneral 2 kg; 4×2, 8×1, 4×0.5 kg)', () {
      final home = {2.0: 4, 1.0: 8, 0.5: 4};

      test('par: 2 a 11 kg por mancuerna, de 1 en 1', () {
        final l = LoadLadder.fromAdjustableDumbbells(handleKg: 2, plates: home);
        expect(l.loadsKg, [for (var kg = 2; kg <= 11; kg++) kg.toDouble()]);
      });

      test('una sola: 2 a 20 kg (no 22: el segundo maneral no suma)', () {
        final l = LoadLadder.fromAdjustableDumbbells(
          handleKg: 2,
          plates: home,
          dumbbells: 1,
        );
        expect(l.loadsKg, [for (var kg = 2; kg <= 20; kg++) kg.toDouble()]);
      });

      test('8 → 9 kg (+12.5 %) es demasiado: primero 13 reps, luego sí sube', () {
        final l = LoadLadder.fromAdjustableDumbbells(handleKg: 2, plates: home);
        final first = run(session('s1', 8, [12, 12, 12], 2, 3), l);
        expect(first.value.action, ProgressionAction.extendRepRange);
        expect(first.value.targetReps, 13);

        final second = run([
          ...session('s1', 8, [12, 12, 12], 2, 3),
          ...session('s2', 8, [13, 13, 13], 2, 0),
        ], l);
        expect(second.value.action, ProgressionAction.increaseLoad);
        expect(second.value.loadKg, 9);
        expect(second.value.targetReps, 8);
      });
    });

    test('un disco sin pareja no se usa', () {
      final l = LoadLadder.fromAdjustableDumbbells(handleKg: 2, plates: {5.0: 3});
      expect(l.loadsKg, [2]); // 3 discos no alcanzan para 2 pares
    });
  });

  test('prescripción inválida se rechaza', () {
    expect(
      () => Prescription(exerciseId: 'x', repMin: 12, repMax: 8, targetRir: 2, sets: 3),
      throwsArgumentError,
    );
  });
}
