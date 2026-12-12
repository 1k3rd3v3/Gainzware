import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../data/plan_repository.dart' show dayKey;

/// Constancia como matriz técnica (ADR 0018): una columna por semana, una
/// celda cuadrada por día, más intensa cuantas más series duras hiciste.
/// Bordes de 1 px, como un mapa de calor de instrumento.
class ConsistencyMatrix extends StatelessWidget {
  const ConsistencyMatrix({super.key, required this.daySets, required this.now, this.weeks = 16, this.streak});

  /// Series duras por día (`dayKey`).
  final Map<String, int> daySets;
  final DateTime now;
  final int weeks;

  /// Semanas seguidas cumpliendo el plan (null = no mostrar).
  final int? streak;

  /// Cortes de intensidad, en series duras del día. Para leer de un vistazo.
  static const levels = [1, 10, 18];

  @override
  Widget build(BuildContext context) {
    final monday = startOfWeek(now);
    final start = DateTime(monday.year, monday.month, monday.day - 7 * (weeks - 1));
    var trained = 0;
    final cols = [
      for (var w = 0; w < weeks; w++)
        [
          for (var d = 0; d < 7; d++)
            () {
              final date = DateTime(start.year, start.month, start.day + 7 * w + d);
              final n = daySets[dayKey(date)] ?? 0;
              if (n > 0) trained++;
              return (n, date.isAfter(now), dayKey(date) == dayKey(now));
            }(),
        ],
    ];
    Color fill(int n) {
      final a = Gz.accent;
      if (n == 0) return const Color(0x0AFFFFFF);
      if (n < levels[1]) return a.withValues(alpha: 0.35);
      if (n < levels[2]) return a.withValues(alpha: 0.65);
      return a;
    }

    return GzCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('CONSTANCIA · SERIES DURAS POR DÍA', style: Gz.kickerStyle)),
            Text('$trained días', style: Gz.monoStyle),
          ]),
          const SizedBox(height: 12),
          Semantics(
            label: '$trained días entrenados en las últimas $weeks semanas'
                '${streak == null ? '' : '; racha de $streak semanas'}',
            excludeSemantics: true,
            child: LayoutBuilder(builder: (context, box) {
              const gap = 3.0;
              final cell = ((box.maxWidth - gap * (weeks - 1)) / weeks).clamp(6.0, 18.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final col in cols)
                    Column(children: [
                      for (final (n, future, today) in col)
                        Container(
                          width: cell,
                          height: cell,
                          margin: const EdgeInsets.only(bottom: gap),
                          decoration: BoxDecoration(
                            color: future ? Colors.transparent : fill(n),
                            borderRadius: BorderRadius.circular(2),
                            border: Border.all(
                              color: today ? Gz.text : (future ? const Color(0x0DFFFFFF) : const Color(0x14FFFFFF)),
                            ),
                          ),
                        ),
                    ]),
                ],
              );
            }),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Text(shortDate(start), style: Gz.monoStyle.copyWith(fontSize: 10.5)),
            const Spacer(),
            for (final (label, n) in [('0', 0), ('<10', 1), ('<18', 10), ('18+', 18)]) ...[
              Container(
                width: 9,
                height: 9,
                margin: const EdgeInsets.only(left: 6, right: 3),
                decoration: BoxDecoration(color: fill(n), borderRadius: BorderRadius.circular(2), border: Border.all(color: const Color(0x14FFFFFF))),
              ),
              Text(label, style: Gz.monoStyle.copyWith(fontSize: 10.5)),
            ],
          ]),
        ],
      ),
    );
  }
}

/// Cabecera de telemetría de Hoy: cuatro lecturas compactas en una franja.
class TelemetryStrip extends StatelessWidget {
  const TelemetryStrip({super.key, required this.cells});

  /// (etiqueta, valor, unidad o nota, color del valor).
  final List<(String, String, String, Color)> cells;

  @override
  Widget build(BuildContext context) => GzCard(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: IntrinsicHeight(
          child: Row(children: [
            for (final (i, (label, value, unit, color)) in cells.indexed) ...[
              if (i > 0) const VerticalDivider(width: 1, thickness: 1, color: Color(0x14FFFFFF)),
              Expanded(
                child: Semantics(
                  label: '$label: $value $unit',
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(label, style: Gz.kickerStyle.copyWith(fontSize: 9.5), maxLines: 1),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(value, style: Gz.number(22, color: color)),
                      ),
                      const SizedBox(height: 2),
                      Text(unit, style: Gz.monoStyle.copyWith(fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                ),
              ),
            ],
          ]),
        ),
      );
}
