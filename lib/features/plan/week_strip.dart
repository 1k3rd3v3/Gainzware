import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/theme.dart';
import 'plan_snapshot.dart';

/// La semana en 7 celdas iguales: hecho (punto de acento), hoy (borde),
/// previsto (aro), faltó (raya roja) o descanso.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.days, this.showRoutine = false});

  final List<PlanDay> days;

  /// Muestra la rutina prevista (abreviada) bajo cada día.
  final bool showRoutine;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (final (i, d) in days.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: _DayCell(day: d, showRoutine: showRoutine)),
          ],
        ],
      );
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.showRoutine});

  final PlanDay day;
  final bool showRoutine;

  @override
  Widget build(BuildContext context) {
    final status = day.status;
    final routine = day.routine?.name;
    final isToday = status == DayStatus.today;
    final Widget mark = switch (status) {
      DayStatus.done => _dot(Gz.accent),
      DayStatus.today || DayStatus.planned => Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Gz.muted, width: 1.5)),
        ),
      DayStatus.missed => Container(width: 9, height: 2, color: Gz.warn),
      DayStatus.rest => const SizedBox(height: 7),
    };
    return Semantics(
      label: '${weekdayNames[day.date.weekday - 1]} ${day.date.day}: ${switch (status) {
        DayStatus.done => 'entrenado',
        DayStatus.today => 'hoy${routine == null ? '' : ', $routine'}',
        DayStatus.planned => 'previsto${routine == null ? '' : ', $routine'}',
        DayStatus.missed => 'no entrenado',
        DayStatus.rest => 'descanso',
      }}',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: Gz.medium,
        height: showRoutine ? 88 : 72,
        decoration: BoxDecoration(
          color: isToday ? Gz.surfaceHigh : Gz.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isToday ? Gz.accent : Gz.edge),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(weekdayLetters[day.date.weekday - 1],
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Gz.muted)),
            const SizedBox(height: 2),
            Text('${day.date.day}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                )),
            const SizedBox(height: 5),
            SizedBox(height: 7, child: Center(child: mark)),
            if (showRoutine) ...[
              const SizedBox(height: 4),
              Text(routine == null ? '' : shortRoutineName(routine),
                  maxLines: 1, overflow: TextOverflow.clip, style: const TextStyle(fontSize: 10, color: Gz.muted)),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _dot(Color c) =>
      Container(width: 7, height: 7, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}

/// Abreviatura que cabe en la celda sin confundir rutinas:
/// "Cuerpo completo A" → "Cue A", "Pierna B" → "Pie B", "Empuje" → "Empuje".
String shortRoutineName(String name) {
  final parts = name.split(' ');
  final first = parts.first;
  if (parts.length > 1 && parts.last.length == 1) {
    return '${first.substring(0, first.length < 3 ? first.length : 3)} ${parts.last}';
  }
  return first.length <= 6 ? first : first.substring(0, 6);
}
