import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../library/exercise.dart';
import '../../library/figure.dart' show FigurePhase;
import '../../library/technique_guide.dart';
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
          const Positioned.fill(child: LightField(layout: 3)),
          ListView(
            padding: EdgeInsets.fromLTRB(Gz.gutter, MediaQuery.paddingOf(context).top + 64, Gz.gutter,
                (vision == null ? 32 : 120) + bottom),
            children: [
              // Escenario: la figura bajo un foco, sin marco.
              SizedBox(
                height: 330,
                child: Stack(children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, 0.45),
                          radius: 0.8,
                          colors: [Gz.training.withValues(alpha: 0.18), Gz.training.withValues(alpha: 0)],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(child: Hero(tag: 'figure-${e.id}', child: ExerciseFigure(exercise: e))),
                ]),
              ),
              const SizedBox(height: 8),
              Text(e.name,
                  style: const TextStyle(fontFamily: Gz.display, fontSize: 32, height: 1.12, fontWeight: FontWeight.w700, letterSpacing: 0)),
              if (e.aliases.isNotEmpty) Text(e.aliases.join(' · '), style: Gz.noteStyle.copyWith(fontSize: 13)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in e.primary) TintPill(m.label, color: Gz.training),
                for (final m in e.secondary) Pill('${m.label} · ½'),
              ]),
              const SizedBox(height: Gz.gap),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                icon: Icon(CupertinoIcons.clock, color: Gz.strength),
                label: const Text('Tu historial y récords'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ExerciseHistoryScreen(exercise: e),
                )),
              ),
              const SizedBox(height: Gz.gap),
              // Cuatro datos en una sola tira, separados por líneas finas.
              Reveal(
                index: i++,
                child: GzCard(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: IntrinsicHeight(
                    child: Row(children: [
                      _Fact(label: 'Rango', value: '${e.repMin}–${e.repMax}', unit: 'reps'),
                      const _Rule(),
                      _Fact(label: 'Reserva', value: '${e.targetRir}', unit: 'RIR'),
                      const _Rule(),
                      _Fact(label: 'Tipo', value: e.compound ? 'Multi' : 'Aislado', unit: e.unilateral ? '1 lado' : ''),
                      const _Rule(),
                      _Fact(
                        label: 'Cámara',
                        value: vision == null ? 'No' : (vision.view == CameraView.lateral ? 'Perfil' : 'Frente'),
                        unit: '',
                      ),
                    ]),
                  ),
                ),
              ),
              _Section('Biomecánica', [
                for (final j in e.jointActions) '${j.joint}: ${j.action}',
                'Perfil de resistencia: ${e.resistanceProfile}',
              ]),
              _Section('Preparación', e.technique.setup, numbered: true),
              const SizedBox(height: 20),
              const Text('PASO A PASO · UNA REPETICIÓN', style: Gz.kickerStyle),
              const SizedBox(height: 8),
              _PhaseTimeline(steps: phaseGuide(e)),
              _Section('Detalles de la ejecución', e.technique.execution, numbered: true),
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
                      Row(children: [
                        const Icon(CupertinoIcons.exclamationmark_circle, size: 18, color: Gz.warn),
                        const SizedBox(width: 8),
                        Expanded(child: Text(f.description, style: const TextStyle(fontWeight: FontWeight.w700))),
                      ]),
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
                        trailing: const Icon(CupertinoIcons.chevron_right),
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
              icon: CupertinoIcons.chevron_back,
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
                radius: 20,
                padding: const EdgeInsets.all(8),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  icon: const Icon(CupertinoIcons.videocam),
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
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(label, style: Gz.labelStyle.copyWith(fontSize: 12)),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: Gz.number(18))),
            if (unit.isNotEmpty) Text(unit, style: Gz.noteStyle.copyWith(fontSize: 11)),
          ],
        ),
      );
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) =>
      const VerticalDivider(width: 1, thickness: 1, color: Color(0x12FFFFFF), indent: 4, endIndent: 4);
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
                              Container(
                                width: 24,
                                height: 24,
                                margin: const EdgeInsets.only(right: 10),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: Gz.training.withValues(alpha: 0.16), shape: BoxShape.circle),
                                child: Text('${i + 1}',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Gz.training)),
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


/// Las fases de una repetición como línea de tiempo: color de la fase,
/// duración en la animación y qué hacer.
class _PhaseTimeline extends StatelessWidget {
  const _PhaseTimeline({required this.steps});

  final List<PhaseStep> steps;

  @override
  Widget build(BuildContext context) => GzCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(children: [
          for (final (i, st) in steps.indexed)
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Column(children: [
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(color: _color(st.phase), borderRadius: BorderRadius.circular(2)),
                  ),
                  if (i < steps.length - 1)
                    Expanded(child: Container(width: 1, margin: const EdgeInsets.symmetric(vertical: 4), color: Gz.edge)),
                ]),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        '${st.phase.label} · ${st.seconds.toStringAsFixed(1).replaceAll('.', ',')} s',
                        style: Gz.kickerStyle.copyWith(color: _color(st.phase)),
                      ),
                      const SizedBox(height: 4),
                      Text(st.text, style: const TextStyle(height: 1.4)),
                    ]),
                  ),
                ),
              ]),
            ),
        ]),
      );

  static Color _color(FigurePhase p) => switch (p) {
        FigurePhase.concentric => Gz.accent,
        FigurePhase.eccentric => Gz.recovery,
        FigurePhase.turn => Gz.kcal,
        FigurePhase.start => Gz.muted,
      };
}
