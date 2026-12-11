import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../library/exercise.dart';
import '../vision_lab/vision_lab_screen.dart';

/// Ficha completa del ejercicio: nada de lo que hay en el YAML se oculta.
class ExerciseDetailScreen extends StatelessWidget {
  const ExerciseDetailScreen({super.key, required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final e = exercise;
    final theme = Theme.of(context);
    final vision = e.vision;
    final library = Services.of(context).library;
    String names(Iterable<String> ids) =>
        ids.map((id) => library.byId[id]?.name ?? id).join(', ');

    return Scaffold(
      appBar: AppBar(title: Text(e.name)),
      floatingActionButton: vision == null
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.videocam_outlined),
              label: const Text('Probar con cámara'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => VisionLabScreen(library: library, initialExerciseId: e.id),
              )),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          if (e.aliases.isNotEmpty) Text(e.aliases.join(' · '), style: theme.textTheme.bodySmall),
          _Section('Músculos', [
            'Principales: ${e.primary.map((m) => m.label).join(', ')}',
            if (e.secondary.isNotEmpty)
              'Secundarios (cuentan ½ serie): ${e.secondary.map((m) => m.label).join(', ')}',
            '${e.compound ? 'Multiarticular' : 'Aislamiento'}'
                '${e.unilateral ? ' · a un lado' : ''}',
          ]),
          _Section('Biomecánica', [
            for (final j in e.jointActions) '${j.joint}: ${j.action}',
            'Perfil de resistencia: ${e.resistanceProfile}',
          ]),
          _Section('Prescripción por defecto', [
            '${e.repMin}–${e.repMax} repeticiones, dejando ~${e.targetRir} en reserva (RIR).',
          ]),
          _Section('Preparación', e.technique.setup, numbered: true),
          _Section('Ejecución', e.technique.execution, numbered: true),
          _Section('Señales cortas', [e.technique.cues.join(' · ')]),
          Text('Errores comunes', style: theme.textTheme.titleMedium),
          for (final f in e.technique.faults)
            Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.description, style: theme.textTheme.titleSmall),
                    Text('Riesgo: ${f.risk}'),
                    Text('Corrección: ${f.correction}',
                        style: TextStyle(color: theme.colorScheme.primary)),
                  ],
                ),
              ),
            ),
          _Section('Visión', [
            if (vision == null)
              'La cámara todavía no analiza este ejercicio.'
            else ...[
              'Vista ${vision.view == CameraView.lateral ? 'lateral (de perfil)' : 'frontal'}.',
              'Mide: ${vision.rep.angle.landmarks}.',
              if (vision.provisional) 'Umbrales provisionales: aún sin calibrar con videos anotados.',
            ],
          ]),
          if (e.harder.isNotEmpty || e.easier.isNotEmpty)
            _Section('Variantes', [
              if (e.easier.isNotEmpty) 'Más fácil: ${names(e.easier)}',
              if (e.harder.isNotEmpty) 'Más difícil: ${names(e.harder)}',
            ]),
          _Section('Evidencia', [
            e.evidenceNote,
            for (final s in e.sources)
              '${s.verified ? '' : '[sin verificar] '}${s.text}',
          ]),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.lines, {this.numbered = false});

  final String title;
  final List<String> lines;
  final bool numbered;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            for (final (i, line) in lines.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(numbered ? '${i + 1}. $line' : line),
              ),
          ],
        ),
      );
}
