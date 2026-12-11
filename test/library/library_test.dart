import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart' as engine;
import 'package:gainzware/library/asset_loader.dart';
import 'package:gainzware/library/exercise.dart';
import 'package:gainzware/library/exercise_library.dart';

/// Equipo real de casa (ver CLAUDE.md).
const homeEquipment = {Equipment.dumbbells, Equipment.flatBench, Equipment.step};
const handleKg = 2.0;
final plates = {2.0: 4, 1.0: 8, 0.5: 4};

ExerciseLibrary loadFromDisk() {
  final files = Directory('assets/exercises')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.yaml'));
  return ExerciseLibrary([
    for (final f in files) ExerciseLibrary.parseYaml(f.readAsStringSync(), source: f.path),
  ]);
}

/// Ficha mínima válida para probar el lector; [patch] cambia una parte.
const defaultFigure =
    'figure: {support: floor, contact: [feet], concentric: toTurn, rest: {elbow: 160}, turn: {elbow: 60}}';

String yaml({String extra = '', String vision = '', String figure = defaultFigure}) => '''
id: test_ex
name: Ejercicio de prueba
loading: pair
pattern: elbowFlexion
compound: false
unilateral: false
muscles: {primary: [biceps]}
biomechanics:
  joint_actions: [{joint: codo, action: flexión}]
  resistance_profile: Media.
prescription: {rep_range: [8, 12], target_rir: 1}
technique:
  setup: [a]
  execution: [b]
  cues: [c]
  common_faults:
    - {id: partial_rom, description: d, risk: r, correction: c}
evidence_note: n
$figure
$extra
$vision
''';

void main() {
  group('contenido de la biblioteca', () {
    final library = loadFromDisk();

    test('todas las fichas son válidas y el archivo se llama como su id', () {
      expect(library.all.length, greaterThanOrEqualTo(20));
      for (final f in Directory('assets/exercises').listSync().whereType<File>()) {
        final id = f.uri.pathSegments.last.replaceAll('.yaml', '');
        expect(library.byId.containsKey(id), isTrue, reason: f.path);
      }
    });

    test('con el equipo de casa se entrena cada músculo como principal', () {
      final available = library.availableWith(homeEquipment);
      for (final muscle in engine.Muscle.values) {
        expect(
          available.any((e) => e.primary.contains(muscle)),
          isTrue,
          reason: 'Ningún ejercicio en casa para ${muscle.label}',
        );
      }
    });

    test('hay ejercicios listos para visión, todos marcados como provisionales', () {
      final withVision = library.all.where((e) => e.vision != null).toList();
      expect(withVision.length, greaterThanOrEqualTo(7));
      // Hasta calibrar con videos anotados, ningún umbral es definitivo.
      expect(withVision.every((e) => e.vision!.provisional), isTrue);
    });

    test('las citas de la biblioteca siguen sin verificar (pendiente)', () {
      // Cuando verifiques una cita en PubMed, cambia verified a true y este
      // test te obligará a actualizarlo: así el estado nunca queda oculto.
      final unverified =
          library.all.expand((e) => e.sources).where((s) => !s.verified).length;
      final total = library.all.expand((e) => e.sources).length;
      expect(unverified, total);
    });

    test('cada ficha produce perfil y prescripción válidos para el motor', () {
      for (final e in library.all) {
        expect(e.toProfile().id, e.id);
        expect(e.prescription().repMin, e.repMin);
        e.ladder(handleKg: handleKg, plates: plates);
      }
    });
  });

  group('de la biblioteca al motor', () {
    final library = loadFromDisk();

    test('goblet (una mancuerna) puede llegar a 20 kg; curl (par) a 11', () {
      expect(
        library.byId['db_goblet_squat']!.ladder(handleKg: handleKg, plates: plates).loadsKg.last,
        20,
      );
      expect(
        library.byId['db_curl']!.ladder(handleKg: handleKg, plates: plates).loadsKg.last,
        11,
      );
    });

    test('flexiones al tope del rango → sumar repeticiones (no hay peso extra)', () {
      final pushUp = library.byId['push_up']!;
      final now = DateTime(2026, 12, 10, 18);
      final history = [
        for (var i = 0; i < 3; i++)
          engine.WorkSet(
            sessionId: 's1',
            exerciseId: 'push_up',
            loadKg: 0,
            reps: 25,
            rir: 2,
            performedAt: now.add(Duration(minutes: i * 3)),
          ),
      ];
      final r = engine.nextTarget(
        prescription: pushUp.prescription(),
        history: history,
        ladder: pushUp.ladder(handleKg: handleKg, plates: plates),
      );
      expect(r.value.action, engine.ProgressionAction.extendRepRange);
      expect(r.value.targetReps, 26);
    });

    test('el volumen semanal usa los perfiles de la biblioteca', () {
      final monday = DateTime(2026, 12, 7);
      final volume = engine.hardSetsPerMuscle(
        sets: [
          for (var i = 0; i < 3; i++)
            engine.WorkSet(
              sessionId: 's',
              exerciseId: 'db_one_arm_row',
              loadKg: 12,
              reps: 10,
              rir: 2,
              performedAt: monday.add(Duration(days: 1, minutes: i)),
            ),
        ],
        exercises: library.profiles,
        from: monday,
        to: monday.add(const Duration(days: 7)),
      );
      expect(volume[engine.Muscle.lats], 3);
      expect(volume[engine.Muscle.biceps], 1.5);
    });
  });

  group('el lector es estricto', () {
    Exercise parse(String text) => ExerciseLibrary.parseYaml(text, source: 'test.yaml');

    test('una ficha mínima válida se lee', () {
      expect(parse(yaml()).id, 'test_ex');
    });

    test('una clave mal escrita no se ignora', () {
      expect(
        () => parse(yaml(extra: 'evidense: x')),
        throwsA(isA<LibraryFormatException>()
            .having((e) => e.message, 'mensaje', contains('evidense'))),
      );
    });

    test('un músculo inexistente muestra las opciones válidas', () {
      expect(
        () => parse(yaml().replaceFirst('[biceps]', '[bicep]')),
        throwsA(isA<LibraryFormatException>()
            .having((e) => e.message, 'mensaje', contains('biceps'))),
      );
    });

    test('un fallo de visión debe existir en la técnica', () {
      expect(
        () => parse(yaml(vision: '''
vision:
  camera_view: lateral
  rep: {angle: elbow, rest_deg: 160, turn_deg: 55, concentric: toTurn}
  faults:
    - {id: no_existe, phase: turn, angle: elbow, when: above, deg: 75, message: m}
  thresholds_provisional: true
''')),
        throwsA(isA<LibraryFormatException>()),
      );
    });

    test('inicio y giro de la repetición demasiado parecidos se rechazan', () {
      expect(
        () => parse(yaml(vision: '''
vision:
  camera_view: lateral
  rep: {angle: elbow, rest_deg: 160, turn_deg: 150, concentric: toTurn}
  thresholds_provisional: true
''')),
        throwsA(isA<LibraryFormatException>()),
      );
    });

    test('un rango de repeticiones invertido se rechaza', () {
      expect(
        () => parse(yaml().replaceFirst('[8, 12]', '[12, 8]')),
        throwsA(isA<LibraryFormatException>()),
      );
    });

    test('una variante que no existe rompe la biblioteca', () {
      final e = parse(yaml(extra: 'harder: [fantasma]'));
      expect(() => ExerciseLibrary([e]), throwsA(isA<LibraryFormatException>()));
    });
  });

  testWidgets('la app empaqueta y carga la biblioteca desde sus assets', (_) async {
    final library = await loadExerciseLibrary();
    expect(library.all.length, loadFromDisk().all.length);
  });
}
