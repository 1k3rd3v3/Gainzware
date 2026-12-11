import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/screen_controller.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../engine/engine.dart';
import '../../library/exercise.dart';

class ExerciseHistory {
  const ExerciseHistory({required this.sets, required this.records, required this.e1rm});

  final List<WorkSet> sets;
  final List<WorkSet> records;
  final List<(DateTime, double)> e1rm;
}

class ExerciseHistoryController extends ScreenController<ExerciseHistory> {
  ExerciseHistoryController(super.services, this.exercise);

  final Exercise exercise;

  @override
  Future<ExerciseHistory> load() async {
    final sets = await services.training.activeSets(exerciseId: exercise.id);
    return ExerciseHistory(
      sets: sets,
      records: recordFrontier(sets),
      e1rm: exercise.compound ? e1rmBySession(sets) : const [],
    );
  }
}

/// Tu historial con un ejercicio: e1RM por sesión, récords y todas las
/// sesiones, de la más reciente a la más antigua.
class ExerciseHistoryScreen extends StatelessWidget {
  const ExerciseHistoryScreen({super.key, required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final bodyweight = exercise.loading == Loading.bodyweight;
    String set(WorkSet w) => '${bodyweight ? '' : '${decimal(w.loadKg)} × '}${w.reps}';
    return Scaffold(
      appBar: AppBar(title: Text(exercise.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ControllerScope<ExerciseHistoryController>(
        create: (s) => ExerciseHistoryController(s, exercise),
        builder: (context, c) {
          final h = c.data!;
          if (h.sets.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Aún no hay series de este ejercicio.', style: TextStyle(color: Gz.muted)),
              ),
            );
          }
          final sessions = groupBySession(h.sets).reversed.toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(Gz.gutter, 8, Gz.gutter, 32),
            children: [
              if (h.e1rm.isNotEmpty) ...[
                GzCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Mejor e1RM por sesión', style: Gz.labelStyle),
                    const SizedBox(height: 6),
                    ValueUnit(decimal(h.e1rm.last.$2), 'kg', size: 36),
                    Text('${h.e1rm.length} sesiones · desde ${shortDate(h.e1rm.first.$1)}', style: Gz.noteStyle),
                    const SizedBox(height: 12),
                    Sparkline(values: [for (final p in h.e1rm) p.$2], height: 80, color: Gz.strength),
                  ]),
                ),
                const SizedBox(height: Gz.gap),
              ],
              GzCard(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Tus récords', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('Series que ninguna otra supera en peso y repeticiones a la vez.', style: Gz.noteStyle),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final r in h.records) Pill('${set(r)} · ${shortDate(r.performedAt)}'),
                  ]),
                ]),
              ),
              const SizedBox(height: 20),
              const Text('SESIONES', style: Gz.kickerStyle),
              const SizedBox(height: 8),
              for (final session in sessions)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Gz.edge))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 72, child: Text(shortDate(session.first.performedAt), style: Gz.labelStyle)),
                    Expanded(
                      child: Text(
                        session.map((w) => '${set(w)}${w.rir == null ? '' : ' @${w.rir}'}').join('   '),
                        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                      ),
                    ),
                  ]),
                ),
              const SizedBox(height: 8),
              const Text('@ = RIR anotado.', style: Gz.noteStyle),
            ],
          );
        },
      ),
    );
  }
}
