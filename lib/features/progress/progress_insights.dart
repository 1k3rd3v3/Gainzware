import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../engine/engine.dart';
import '../train/explanation_tile.dart';
import 'progress_screen.dart' show StrengthRow;

/// Pestañas en píldora para cambiar de área dentro de una pantalla.
class SectionTabs<T> extends StatelessWidget {
  const SectionTabs({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0x0DFFFFFF),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Gz.cardEdge),
        ),
        child: Row(children: [
          for (final v in values)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(v),
                  child: AnimatedContainer(
                    duration: Gz.fast,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == selected ? Gz.text : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      label(v),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: v == selected ? Gz.bg : Gz.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

Color _formColor(TrainingForm s) => switch (s) {
      TrainingForm.fresh => Gz.recovery,
      TrainingForm.productive => Gz.weight,
      TrainingForm.loaded => Gz.kcal,
      TrainingForm.overloaded => Gz.warn,
    };

// ── Forma y fatiga ─────────────────────────────────────────────────────────

/// Modelo de forma y fatiga: el número protagonista es la forma relativa, y
/// debajo las dos curvas que la producen.
class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.days, required this.form});

  final List<LoadDay> days;
  final Recommendation<TrainingForm>? form;

  @override
  Widget build(BuildContext context) {
    final f = form;
    final shown = [for (final d in days) if (d.fitness > 0) d];
    // Mismo día que usa formToday: cómo llegas hoy (valores de ayer).
    final last = shown.length < 2 ? null : shown[shown.length - 2];
    final origin = shown.isEmpty ? DateTime.now() : shown.first.day;
    double x(LoadDay d) => daysBetween(origin, d.day);
    return GzCard(
      marked: true,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('FORMA Y FATIGA · 12 SEMANAS', style: Gz.kickerStyle)),
            if (f != null) TintPill(f.value.label, color: _formColor(f.value)),
          ]),
          const SizedBox(height: 8),
          if (f == null || last == null)
            const Text(
              'Entrena unas semanas y verás aquí tu forma: lo que has construido '
              'menos la fatiga que arrastras.',
              style: Gz.noteStyle,
            )
          else ...[
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${last.formPct >= 0 ? '+' : ''}${last.formPct.toStringAsFixed(0)}',
                        style: Gz.number(52, color: _formColor(f.value))),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 10),
                      child: Text('% forma', style: Gz.number(16, color: Gz.muted)),
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                _Legend('Fitness ${decimal(last.fitness)}', Gz.strength),
                const SizedBox(height: 4),
                _Legend('Fatiga ${decimal(last.fatigue)}', Gz.recovery),
              ]),
            ]),
            Text(f.value.meaning, style: Gz.noteStyle),
            const SizedBox(height: 12),
            LineChart(
              height: 150,
              lines: [
                ChartLine(points: [for (final d in shown) Offset(x(d), d.fitness)], color: Gz.strength, fill: true),
                ChartLine(points: [for (final d in shown) Offset(x(d), d.fatigue)], color: Gz.recovery, width: 2),
              ],
              xLabels: (shortDate(shown.first.day), 'hoy'),
              yFormat: (v) => v.toStringAsFixed(1),
              // Desde 0: con la escala ajustada, las oscilaciones normales
              // entre días de entreno y de descanso parecerían enormes.
              zeroLine: true,
              semanticLabel: 'Fitness ${decimal(last.fitness)} y fatiga ${decimal(last.fatigue)} series duras al día',
            ),
            ExplanationTile(explanation: f.why, title: '¿Cómo se calcula?'),
          ],
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 3, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Gz.muted)),
      ]);
}

// ── Mapa muscular ──────────────────────────────────────────────────────────

enum _MapMode { fatigue, volume }

/// Mapa del cuerpo con dos lecturas: carga reciente (qué está fresco para
/// entrenar) y volumen de la semana frente a tu objetivo.
class BodyMapCard extends StatefulWidget {
  const BodyMapCard({super.key, required this.fatigue, required this.volume, required this.targets});

  final Map<Muscle, double> fatigue;
  final Map<Muscle, double> volume;
  final Map<Muscle, MuscleTarget>? targets;

  @override
  State<BodyMapCard> createState() => _BodyMapCardState();
}

class _BodyMapCardState extends State<BodyMapCard> {
  _MapMode _mode = _MapMode.fatigue;
  Muscle? _selected;

  double _goal(Muscle m) {
    final t = widget.targets?[m];
    if (t == null) return weeklySetsMin;
    return t.priority == MusclePriority.minimum ? 4 : t.sets;
  }

  String _goalText(Muscle m) {
    final t = widget.targets?[m];
    if (t == null || t.priority == MusclePriority.minimum) return '';
    return ' de ${t.sets.toInt()} (${t.priority.label})';
  }

  Color _priorityColor(Muscle m) => switch (widget.targets?[m]?.priority) {
        MusclePriority.maintain => Gz.recovery,
        MusclePriority.minimum => Gz.muted,
        _ => Gz.training,
      };

  @override
  Widget build(BuildContext context) {
    final fatigueMode = _mode == _MapMode.fatigue;
    final values = fatigueMode
        ? widget.fatigue
        : {for (final m in Muscle.values) m: ((widget.volume[m] ?? 0) / _goal(m)).clamp(0.0, 1.0)};
    final sel = _selected;
    return GzCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('MAPA MUSCULAR', style: Gz.kickerStyle)),
            SegmentedButton<_MapMode>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: const [
                ButtonSegment(value: _MapMode.fatigue, label: Text('Carga')),
                ButtonSegment(value: _MapMode.volume, label: Text('Volumen')),
              ],
              selected: {_mode},
              onSelectionChanged: (v) => setState(() => _mode = v.first),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            fatigueMode
                ? 'Carga reciente: más intenso = más cargado; tenue = recuperado. Toca un músculo.'
                : 'Series de esta semana frente a tu objetivo: lleno = objetivo cumplido. Toca un músculo.',
            style: Gz.noteStyle,
          ),
          const SizedBox(height: 12),
          BodyMap(
            values: values,
            colorOf: fatigueMode ? (_) => Gz.training : _priorityColor,
            selected: sel,
            onTap: (m) => setState(() => _selected = m == _selected ? null : m),
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: Gz.fast,
            child: sel == null
                ? const SizedBox(key: ValueKey('none'), height: 0)
                : Container(
                    key: ValueKey(sel),
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0x0DFFFFFF), borderRadius: BorderRadius.circular(14)),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '${_cap(sel.label)}  ', style: const TextStyle(fontWeight: FontWeight.w800)),
                      TextSpan(
                        text: '${decimal(widget.volume[sel] ?? 0)} series esta semana'
                            '${_goalText(sel)}'
                            ' · carga reciente ${((widget.fatigue[sel] ?? 0) * 100).round()} %',
                        style: Gz.noteStyle.copyWith(color: Gz.text),
                      ),
                    ])),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Esta semana ────────────────────────────────────────────────────────────

class WeekStatsRow extends StatelessWidget {
  const WeekStatsRow({super.key, required this.sessions, required this.hardSets, required this.records});

  final int sessions;
  final int hardSets;
  final int records;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: _Stat('Sesiones', '$sessions', 'esta semana', Gz.training)),
        const SizedBox(width: 10),
        Expanded(child: _Stat('Series duras', '$hardSets', 'esta semana', Gz.training)),
        const SizedBox(width: 10),
        Expanded(child: _Stat('Récords', '$records', 'en 30 días', Gz.strength)),
      ]);
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.note, this.color);
  final String label, value, note;
  final Color color;

  @override
  Widget build(BuildContext context) => GzCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        semanticLabel: '$label: $value $note',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: Gz.labelStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 6),
          Text(value, style: Gz.number(28, color: color)),
          Text(note, style: Gz.noteStyle, maxLines: 1),
        ]),
      );
}

// ── Tendencia con previsión ───────────────────────────────────────────────

/// Datos reales (puntos), la recta ajustada hasta hoy y la previsión
/// punteada con su franja del 95 %.
class ForecastChart extends StatelessWidget {
  const ForecastChart({super.key, required this.forecast, required this.color, required this.unit, this.height = 170});

  final Forecast forecast;
  final Color color;
  final String unit;
  final double height;

  @override
  Widget build(BuildContext context) {
    final f = forecast;
    final nowX = f.atX - daysBetween(DateTime(f.at.year, f.at.month, f.at.day - forecastDays), f.at);
    final steps = [for (var i = 0; i <= 8; i++) nowX + (f.atX - nowX) * i / 8];
    return LineChart(
      height: height,
      nowX: nowX,
      lines: [
        ChartLine(points: [for (final (x, y) in f.points) Offset(x, y)], color: color.withValues(alpha: 0.55), width: 1.5, dots: true),
        ChartLine(points: [Offset(0, f.fit.predict(0)), Offset(nowX, f.fit.predict(nowX))], color: color, fill: true),
        ChartLine(points: [Offset(nowX, f.fit.predict(nowX)), Offset(f.atX, f.value)], color: color, dashed: true),
      ],
      bands: [
        ChartBand(
          xs: steps,
          lows: [for (final x in steps) f.fit.predict(x) - f.fit.predictionHalfWidth(x)],
          highs: [for (final x in steps) f.fit.predict(x) + f.fit.predictionHalfWidth(x)],
          color: color,
        ),
      ],
      xLabels: (shortDate(f.origin), shortDate(f.at)),
      semanticLabel: 'Previsión: ${decimal(f.value)} $unit el ${shortDate(f.at)}, '
          'entre ${decimal(f.low)} y ${decimal(f.high)}',
    );
  }
}

/// Fuerza: elige un ejercicio y ve su e1RM, su ritmo y hacia dónde va.
class StrengthChartCard extends StatefulWidget {
  const StrengthChartCard({
    super.key,
    required this.rows,
    required this.history,
    required this.forecasts,
    required this.now,
  });

  final List<StrengthRow> rows;
  final Map<String, List<(DateTime, double)>> history;
  final Map<String, Recommendation<Forecast>> forecasts;
  final DateTime now;

  @override
  State<StrengthChartCard> createState() => _StrengthChartCardState();
}

class _StrengthChartCardState extends State<StrengthChartCard> {
  String? _id;

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    if (rows.isEmpty) {
      return const GzCard(
        padding: EdgeInsets.all(20),
        child: Text('Registra series de ≤10 repeticiones en multiarticulares y verás tu tendencia de fuerza.',
            style: Gz.noteStyle),
      );
    }
    // Por defecto, el ejercicio con previsión más reciente.
    final id = _id ?? rows.firstWhere((r) => widget.forecasts.containsKey(r.exercise.id), orElse: () => rows.first).exercise.id;
    final row = rows.firstWhere((r) => r.exercise.id == id);
    final f = widget.forecasts[id];
    final points = widget.history[id] ?? const [];
    final origin = points.isEmpty ? widget.now : points.first.$1;
    return GzCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('FUERZA · e1RM Y PREVISIÓN A 4 SEMANAS', style: Gz.kickerStyle),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(r.exercise.name, maxLines: 1),
                      selected: r.exercise.id == id,
                      onSelected: (_) => setState(() => _id = r.exercise.id),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.bottomLeft,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(decimal(row.now.kg), style: Gz.number(44, color: Gz.strength)),
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text('kg e1RM${row.now.isLowerBound ? ' (mínimo)' : ''}', style: Gz.number(14, color: Gz.muted)),
                  ),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            if (f != null)
              TintPill(
                '${f.value.weeklyChangePct >= 0 ? '+' : ''}${decimal(f.value.weeklyChangePct)} %/sem',
                color: f.value.weeklyChangePct >= 0 ? Gz.strength : Gz.warn,
              ),
          ]),
          if (f != null) ...[
            Text(
              'En 4 semanas: ${decimal(f.value.value)} kg (entre ${decimal(f.value.low)} y ${decimal(f.value.high)}). '
              'Constancia de la tendencia: R² ${f.value.fit.r2.toStringAsFixed(2)}.',
              style: Gz.noteStyle,
            ),
            const SizedBox(height: 12),
            ForecastChart(forecast: f.value, color: Gz.strength, unit: 'kg'),
            ExplanationTile(explanation: f.why, title: '¿Cómo se calcula la previsión?'),
          ] else ...[
            const Text('Con 4 sesiones en al menos 2 semanas aparece la tendencia y su previsión.', style: Gz.noteStyle),
            const SizedBox(height: 12),
            LineChart(
              height: 140,
              lines: [
                ChartLine(
                  points: [for (final (d, v) in points) Offset(daysBetween(origin, d), v)],
                  color: Gz.strength,
                  dots: true,
                  fill: true,
                ),
              ],
              xLabels: points.isEmpty ? ('', '') : (shortDate(points.first.$1), shortDate(points.last.$1)),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

// ── Mapa de calor del volumen ──────────────────────────────────────────────

/// Músculos × últimas 8 semanas: cada celda, las series duras de esa semana
/// coloreadas según lo cerca que estén de tu objetivo.
class VolumeHeatmapCard extends StatelessWidget {
  const VolumeHeatmapCard({
    super.key,
    required this.history,
    required this.totals,
    required this.targets,
    required this.now,
  });

  final List<Map<Muscle, double>> history;

  /// Series duras reales de cada semana (no la suma por músculo).
  final List<int> totals;
  final Map<Muscle, MuscleTarget>? targets;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final monday = startOfWeek(now);
    double goal(Muscle m) {
      final t = targets?[m];
      if (t == null) return weeklySetsMin;
      return t.priority == MusclePriority.minimum ? 4 : t.sets;
    }

    Color color(Muscle m) => switch (targets?[m]?.priority) {
          MusclePriority.maintain => Gz.recovery,
          MusclePriority.minimum => Gz.muted,
          _ => Gz.training,
        };
    final weeks = history.length;
    final maxTotal = totals.fold(1, (a, b) => a > b ? a : b);
    return GzCard(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Text('VOLUMEN · SERIES DURAS POR SEMANA', style: Gz.kickerStyle),
          ),
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Text('Más lleno = más cerca de tu objetivo. Borde blanco = objetivo cumplido.', style: Gz.noteStyle),
          ),
          const SizedBox(height: 12),
          // Total semanal en barras, alineado con las columnas.
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const SizedBox(
              width: 92,
              child: Text('Total series', style: TextStyle(fontSize: 11.5, color: Gz.muted, fontWeight: FontWeight.w600)),
            ),
            for (final t in totals)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(children: [
                    Text('$t', style: const TextStyle(fontSize: 9.5, color: Gz.dim, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Container(
                      height: 28 * (t / maxTotal) + 2,
                      decoration: BoxDecoration(color: Gz.training.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(3)),
                    ),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 6),
          for (final m in Muscle.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Row(children: [
                SizedBox(
                  width: 92,
                  child: Text(_cap(m.label), style: const TextStyle(fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                for (final w in history)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: () {
                        final v = w[m] ?? 0;
                        final ratio = (v / goal(m)).clamp(0.0, 1.0);
                        return Tooltip(
                          message: '${_cap(m.label)}: ${decimal(v)} series',
                          child: Container(
                            height: 18,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Color.lerp(const Color(0x0FFFFFFF), color(m), v == 0 ? 0 : 0.15 + 0.85 * ratio),
                              borderRadius: BorderRadius.circular(4),
                              border: ratio >= 1 ? Border.all(color: const Color(0xB3FFFFFF), width: 1) : null,
                            ),
                            child: v == 0
                                ? null
                                : Text(
                                    v.round().toString(),
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: ratio > 0.55 ? Gz.bg : Gz.text,
                                    ),
                                  ),
                          ),
                        );
                      }(),
                    ),
                  ),
              ]),
            ),
          const SizedBox(height: 6),
          Row(children: [
            const SizedBox(width: 92),
            Expanded(
              child: Text(
                shortDate(DateTime(monday.year, monday.month, monday.day - 7 * (weeks - 1))),
                style: const TextStyle(fontSize: 10, color: Gz.dim),
              ),
            ),
            const Text('esta semana', style: TextStyle(fontSize: 10, color: Gz.dim)),
          ]),
        ],
      ),
    );
  }
}
