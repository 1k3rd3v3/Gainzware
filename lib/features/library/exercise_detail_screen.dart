import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../library/exercise.dart';
import '../progress/exercise_history_screen.dart';
import '../vision_lab/vision_lab_screen.dart';

/// Ficha completa del ejercicio: la figura animada arriba y, debajo, todo lo
/// que dice el YAML (nada se oculta).
class ExerciseDetailScreen extends StatelessWidget {
  const ExerciseDetailScreen({super.key, required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final e = exercise;
    final vision = e.vision;
    final library = Services.of(context).library;
    final bottom = MediaQuery.paddingOf(context).bottom;
    var i = 0;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientGlow(alignment: Alignment(0.4, -1.2))),
          ListView(
            padding: EdgeInsets.fromLTRB(Gz.gutter, MediaQuery.paddingOf(context).top + 64, Gz.gutter,
                (vision == null ? 32 : 120) + bottom),
            children: [
              GzCard(
                padding: EdgeInsets.zero,
                child: SizedBox(
                  height: 320,
                  child: Hero(tag: 'figure-${e.id}', child: ExerciseFigure(exercise: e)),
                ),
              ),
              const SizedBox(height: 16),
              Text(e.name, style: const TextStyle(fontSize: 26, height: 1.2, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
              if (e.aliases.isNotEmpty) Text(e.aliases.join(' · '), style: Gz.noteStyle.copyWith(fontSize: 13)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in e.primary) Pill(m.label, accent: true),
                for (final m in e.secondary) Pill('${m.label} · ½'),
              ]),
              const SizedBox(height: Gz.gap),
              OutlinedButton.icon(
                icon: const Icon(Icons.history),
                label: const Text('Tu historial y récords'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ExerciseHistoryScreen(exercise: e),
                )),
              ),
              const SizedBox(height: Gz.gap),
              Reveal(
                index: i++,
                child: BentoRow(square: false, children: [
                  _Fact(label: 'Rango', value: '${e.repMin}–${e.repMax}', unit: 'reps'),
                  _Fact(label: 'Reserva', value: '${e.targetRir}', unit: 'RIR'),
                ]),
              ),
              const SizedBox(height: Gz.gap),
              Reveal(
                index: i++,
                child: BentoRow(square: false, children: [
                  _Fact(label: 'Tipo', value: e.compound ? 'Multi' : 'Aislado', unit: e.unilateral ? 'a un lado' : ''),
                  _Fact(
                    label: 'Cámara',
                    value: vision == null ? 'No' : (vision.view == CameraView.lateral ? 'Perfil' : 'Frente'),
                    unit: '',
                  ),
                ]),
              ),
              _Section('Biomecánica', [
                for (final j in e.jointActions) '${j.joint}: ${j.action}',
                'Perfil de resistencia: ${e.resistanceProfile}',
              ]),
              _Section('Preparación', e.technique.setup, numbered: true),
              _Section('Ejecución', e.technique.execution, numbered: true),
              const SizedBox(height: Gz.gap),
              const Text('SEÑALES CORTAS', style: Gz.kickerStyle),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final c in e.technique.cues) Pill(c)]),
              const SizedBox(height: 20),
              const Text('ERRORES COMUNES', style: Gz.kickerStyle),
              for (final f in e.technique.faults) ...[
                const SizedBox(height: 8),
                GzCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.description, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('Riesgo: ${f.risk}', style: const TextStyle(color: Gz.muted, height: 1.35)),
                      const SizedBox(height: 4),
                      Text('Corrección: ${f.correction}', style: const TextStyle(height: 1.35)),
                    ],
                  ),
                ),
              ],
              _Section('Visión', [
                if (vision == null)
                  'La cámara todavía no analiza este ejercicio.'
                else ...[
                  'Vista ${vision.view == CameraView.lateral ? 'lateral (de perfil)' : 'frontal'}.',
                  'Mide: ${vision.rep.angle.landmarks}, de ${vision.rep.restDeg}° a ${vision.rep.turnDeg}°.',
                  if (vision.provisional) 'Umbrales provisionales: aún sin calibrar con videos anotados.',
                ],
                'La figura es una guía aproximada generada desde la ficha, no una medición.',
              ]),
              if (e.harder.isNotEmpty || e.easier.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text('VARIANTES', style: Gz.kickerStyle),
                const SizedBox(height: 8),
                for (final (label, ids) in [('Más fácil', e.easier), ('Más difícil', e.harder)])
                  for (final id in ids)
                    if (library.byId[id] case final v?)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(v.name),
                        subtitle: Text(label),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ExerciseDetailScreen(exercise: v),
                        )),
                      ),
              ],
              _Section('Evidencia', [
                e.evidenceNote,
                for (final s in e.sources) '${s.verified ? '' : '[sin verificar] '}${s.text}',
              ]),
            ],
          ),
          // Volver queda fijo arriba aunque la ficha se desplace.
          Positioned(
            left: Gz.gutter,
            top: MediaQuery.paddingOf(context).top + 8,
            child: CircleIconButton(
              icon: Icons.arrow_back,
              tooltip: 'Volver',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          if (vision != null)
            Positioned(
              left: Gz.gutter,
              right: Gz.gutter,
              bottom: 20 + bottom,
              child: Glass(
                radius: 36,
                padding: const EdgeInsets.all(8),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Probar con cámara'),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => VisionLabScreen(library: library, initialExerciseId: e.id),
                  )),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, required this.unit});

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) => GzCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Gz.labelStyle),
            const SizedBox(height: 6),
            ValueUnit(value, unit, size: 24),
          ],
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.lines, {this.numbered = false});

  final String title;
  final List<String> lines;
  final bool numbered;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title.toUpperCase(), style: Gz.kickerStyle),
            const SizedBox(height: 8),
            GzCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, line) in lines.indexed)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                      child: numbered
                          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              SizedBox(
                                width: 24,
                                child: Text('${i + 1}',
                                    style: const TextStyle(fontWeight: FontWeight.w800, color: Gz.accent)),
                              ),
                              Expanded(child: Text(line, style: const TextStyle(height: 1.4))),
                            ])
                          : Text(line, style: const TextStyle(height: 1.4)),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}
