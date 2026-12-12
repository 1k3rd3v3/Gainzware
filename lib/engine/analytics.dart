/// Estadísticas del progreso (ADR 0015): tendencias con previsión, modelo de
/// forma y fatiga, fatiga por músculo e historial de volumen.
/// Fundamento: docs/science/estadisticas.md
library;

import 'dart:math' as math;

import 'evidence.dart';
import 'explanation.dart';
import 'models.dart';
import 'records.dart';
import 'stats.dart';
import 'volume.dart';

// ── Regresión lineal con intervalo de predicción ───────────────────────────

/// Recta de mínimos cuadrados y su incertidumbre.
class LinearFit {
  const LinearFit({
    required this.slope,
    required this.intercept,
    required this.residualSe,
    required this.r2,
    required this.n,
    required this.meanX,
    required this.sxx,
  });

  final double slope;
  final double intercept;

  /// Error típico de los residuos: cuánto se separan los puntos de la recta.
  final double residualSe;

  /// Proporción de la variación que explica la recta (0–1).
  final double r2;
  final int n;
  final double meanX;
  final double sxx;

  double predict(double x) => intercept + slope * x;

  /// Media anchura del intervalo de predicción al 95 % en [x]: crece con el
  /// ruido de tus datos y cuanto más lejos predices.
  double predictionHalfWidth(double x) {
    if (n < 3) return double.infinity;
    final dx = x - meanX;
    return tCritical95(n - 2) * residualSe * math.sqrt(1 + 1 / n + dx * dx / sxx);
  }
}

/// Valor t de Student bilateral al 95 % para [df] grados de libertad. Para
/// pocos datos la t es grande: el intervalo se ensancha con honestidad.
double tCritical95(int df) {
  const table = [12.71, 4.30, 3.18, 2.78, 2.57, 2.45, 2.36, 2.31, 2.26, 2.23];
  if (df < 1) return double.infinity;
  if (df <= table.length) return table[df - 1];
  if (df <= 20) return 2.09;
  if (df <= 30) return 2.04;
  return 1.96;
}

LinearFit? linearFit(List<double> xs, List<double> ys) {
  if (xs.length != ys.length) throw ArgumentError('xs e ys deben tener la misma longitud');
  if (xs.length < 2) return null;
  final mx = mean(xs), my = mean(ys);
  var sxx = 0.0, sxy = 0.0, syy = 0.0;
  for (var i = 0; i < xs.length; i++) {
    final dx = xs[i] - mx, dy = ys[i] - my;
    sxx += dx * dx;
    sxy += dx * dy;
    syy += dy * dy;
  }
  if (sxx == 0) return null;
  final slope = sxy / sxx;
  final intercept = my - slope * mx;
  var sse = 0.0;
  for (var i = 0; i < xs.length; i++) {
    final r = ys[i] - (intercept + slope * xs[i]);
    sse += r * r;
  }
  final n = xs.length;
  return LinearFit(
    slope: slope,
    intercept: intercept,
    residualSe: n > 2 ? math.sqrt(sse / (n - 2)) : 0,
    r2: syy == 0 ? 1 : 1 - sse / syy,
    n: n,
    meanX: mx,
    sxx: sxx,
  );
}

// ── Tendencia con previsión ────────────────────────────────────────────────

/// Ventana de datos para la tendencia: 8 semanas recientes. Más atrás, la
/// progresión de un principiante deja de ser lineal.
const int trendWindowDays = 56;

/// Horizonte de la previsión: 4 semanas (un bloque, más o menos). Predecir
/// más lejos con una recta es poco fiable.
const int forecastDays = 28;

/// Mínimo de sesiones y de días cubiertos para trazar una tendencia.
const int minTrendPoints = 4;
const int minTrendSpanDays = 14;

class Forecast {
  const Forecast({
    required this.fit,
    required this.origin,
    required this.points,
    required this.weeklyChangePct,
    required this.at,
    required this.value,
    required this.low,
    required this.high,
  });

  final LinearFit fit;

  /// Día 0 del eje x (los x son días desde aquí).
  final DateTime origin;

  /// Los datos usados: (días desde [origin], valor).
  final List<(double, double)> points;

  /// Cambio semanal en % del valor actual de la recta.
  final double weeklyChangePct;

  /// Fecha prevista y su valor con el intervalo al 95 %.
  final DateTime at;
  final double value;
  final double low;
  final double high;

  double get atX => daysBetween(origin, at);
}

/// Tendencia lineal de [series] (fecha, valor) en las últimas
/// [trendWindowDays] y previsión a [forecastDays]. null si no hay datos
/// suficientes. [unit] y [what] solo sirven para la explicación.
Recommendation<Forecast>? trendForecast({
  required List<(DateTime, double)> series,
  required DateTime now,
  required String what,
  required String unit,
  int windowDays = trendWindowDays,
  int horizonDays = forecastDays,
  List<Evidence> evidence = const [Sources.engine],
}) {
  final from = now.subtract(Duration(days: windowDays));
  final recent = [for (final p in series) if (!p.$1.isBefore(from) && !p.$1.isAfter(now)) p]
    ..sort((a, b) => a.$1.compareTo(b.$1));
  if (recent.length < minTrendPoints) return null;
  final origin = recent.first.$1;
  if (daysBetween(origin, recent.last.$1) < minTrendSpanDays) return null;
  final pts = [for (final (d, v) in recent) (daysBetween(origin, d), v)];
  final fit = linearFit([for (final p in pts) p.$1], [for (final p in pts) p.$2]);
  if (fit == null) return null;
  final nowX = daysBetween(origin, now);
  final current = fit.predict(nowX);
  if (current <= 0) return null;
  final at = DateTime(now.year, now.month, now.day + horizonDays);
  final atX = daysBetween(origin, at);
  final value = fit.predict(atX);
  final half = fit.predictionHalfWidth(atX);
  final weekly = fit.slope * 7 / current * 100;
  String f(double v) => v.toStringAsFixed(v.abs() >= 100 ? 0 : 1);
  return Recommendation(
    Forecast(
      fit: fit,
      origin: origin,
      points: pts,
      weeklyChangePct: weekly,
      at: at,
      value: value,
      low: value - half,
      high: value + half,
    ),
    Explanation(
      ruleId: 'trend.forecast',
      summary: '$what: ${weekly >= 0 ? '+' : ''}${weekly.toStringAsFixed(1)} % por semana '
          '(${recent.length} datos en ${(daysBetween(origin, recent.last.$1) / 7).toStringAsFixed(0)} semanas). '
          'Si sigue igual, en $horizonDays días: ${f(value)} $unit '
          '(95 %: ${f(value - half)}–${f(value + half)}). '
          'Es una extrapolación: sirve de guía, no de promesa.',
      inputs: {
        'datos': recent.length,
        'pendiente_por_dia': double.parse(fit.slope.toStringAsFixed(4)),
        'r2': double.parse(fit.r2.toStringAsFixed(2)),
        'error_tipico': double.parse(fit.residualSe.toStringAsFixed(2)),
      },
      evidence: evidence,
    ),
  );
}

/// Previsión del e1RM de un ejercicio multiarticular.
Recommendation<Forecast>? strengthForecast({
  required Iterable<WorkSet> history,
  required DateTime now,
  required String exerciseName,
}) =>
    trendForecast(
      series: e1rmBySession(history),
      now: now,
      what: '$exerciseName (e1RM)',
      unit: 'kg',
      evidence: const [Sources.epley1985, Sources.engine],
    );

// ── Forma y fatiga (modelo de impulso-respuesta) ───────────────────────────

/// Constantes de tiempo del modelo de Banister: la "forma" (fitness) se
/// construye y se pierde despacio; la fatiga sube y baja deprisa. 42 y 7
/// días son los valores clásicos del modelo de carga en resistencia
/// (Banister 1975; Coggan): para la fuerza no hay constantes validadas.
const int fitnessTauDays = 42;
const int fatigueTauDays = 7;

/// Una serie dura más cerca del fallo carga más: RIR 0 = 1.0 … RIR 4 = 0.6.
double setLoad(WorkSet s) {
  final rir = (s.rir ?? 2).clamp(0, hardSetMaxRir);
  return 1 - 0.1 * rir;
}

class LoadDay {
  const LoadDay({required this.day, required this.load, required this.fitness, required this.fatigue});

  final DateTime day;

  /// Carga del día: series duras ponderadas por esfuerzo.
  final double load;
  final double fitness;
  final double fatigue;

  /// Forma = fitness − fatiga. Positiva: fresco; muy negativa: muy cargado.
  double get form => fitness - fatigue;

  /// Forma relativa a tu fitness (%): comparable entre semanas.
  double get formPct => fitness <= 0 ? 0 : form / fitness * 100;
}

enum TrainingForm {
  fresh('Fresco', 'Recuperado; si dura semanas, estás entrenando por debajo de tu capacidad'),
  productive('Productivo', 'Carga y recuperación en equilibrio'),
  loaded('Cargado', 'Acumulas fatiga: normal al final de un bloque'),
  overloaded('Muy cargado', 'La fatiga supera con claridad a tu forma: vigila el rendimiento y la descarga');

  const TrainingForm(this.label, this.meaning);
  final String label;
  final String meaning;
}

/// Cortes de la forma relativa (%), suposición del motor. Con 3 sesiones
/// por semana constantes la forma oscila entre ~−20 % (el día después de
/// entrenar) y ~+10 %: esa banda es "productivo".
const double freshAbovePct = 15;
const double loadedBelowPct = -25;
const double overloadedBelowPct = -45;

/// Días con los que se calcula la carga de partida.
const int seedDays = 28;

TrainingForm formStateOf(double formPct) => formPct > freshAbovePct
    ? TrainingForm.fresh
    : formPct >= loadedBelowPct
        ? TrainingForm.productive
        : formPct >= overloadedBelowPct
            ? TrainingForm.loaded
            : TrainingForm.overloaded;

/// Fitness y fatiga día a día desde [from] hasta [now] (medias móviles
/// exponenciales de la carga diaria con [fitnessTauDays] y [fatigueTauDays]).
///
/// Las dos medias arrancan el primer día con datos con la carga media de
/// tus primeras [seedDays] jornadas, no en cero. Si no, el fitness (lento)
/// tardaría meses en "alcanzar" a la fatiga y cualquiera que empieza
/// parecería sobrecargado: un sesgo de arranque conocido del modelo.
List<LoadDay> loadHistory({
  required Iterable<WorkSet> history,
  required DateTime from,
  required DateTime now,
}) {
  final perDay = <DateTime, double>{};
  for (final s in history) {
    if (s.isWarmup || s.reps == 0 || (s.rir ?? 0) > hardSetMaxRir) continue;
    if (s.performedAt.isAfter(now)) continue;
    final d = DateTime(s.performedAt.year, s.performedAt.month, s.performedAt.day);
    perDay[d] = (perDay[d] ?? 0) + setLoad(s);
  }
  final fromDay = DateTime(from.year, from.month, from.day);
  final out = <LoadDay>[];
  if (perDay.isEmpty) {
    for (var d = fromDay; !d.isAfter(now); d = DateTime(d.year, d.month, d.day + 1)) {
      out.add(LoadDay(day: d, load: 0, fitness: 0, fatigue: 0));
    }
    return out;
  }
  final first = perDay.keys.reduce((a, b) => a.isBefore(b) ? a : b);
  var seed = 0.0;
  for (var i = 0; i < seedDays; i++) {
    seed += perDay[DateTime(first.year, first.month, first.day + i)] ?? 0;
  }
  seed /= seedDays;
  final kFit = 1 - math.exp(-1 / fitnessTauDays), kFat = 1 - math.exp(-1 / fatigueTauDays);
  var fit = seed, fat = seed;
  final start = first.isBefore(fromDay) ? first : fromDay;
  for (var d = start; !d.isAfter(now); d = DateTime(d.year, d.month, d.day + 1)) {
    final load = perDay[d] ?? 0;
    final started = !d.isBefore(first);
    if (started) {
      fit += kFit * (load - fit);
      fat += kFat * (load - fat);
    }
    if (!d.isBefore(fromDay)) {
      out.add(LoadDay(day: d, load: load, fitness: started ? fit : 0, fatigue: started ? fat : 0));
    }
  }
  return out;
}

/// Cómo llegas hoy: la forma con los valores de ayer (la sesión de hoy
/// todavía no cuenta), como en el modelo original.
Recommendation<TrainingForm>? formToday(List<LoadDay> days) {
  if (days.length < 2) return null;
  final t = days[days.length - 2];
  if (t.fitness < 0.5) return null;
  final state = formStateOf(t.formPct);
  return Recommendation(
    state,
    Explanation(
      ruleId: 'form.${state.name}',
      summary: 'Forma ${t.formPct >= 0 ? '+' : ''}${t.formPct.toStringAsFixed(0)} %: ${state.label.toLowerCase()}. '
          '${state.meaning}. Fitness ${t.fitness.toStringAsFixed(1)} y fatiga '
          '${t.fatigue.toStringAsFixed(1)} series duras/día (medias de $fitnessTauDays y $fatigueTauDays días).',
      inputs: {
        'fitness': double.parse(t.fitness.toStringAsFixed(2)),
        'fatiga': double.parse(t.fatigue.toStringAsFixed(2)),
        'forma_pct': double.parse(t.formPct.toStringAsFixed(1)),
      },
      evidence: const [Sources.banister1975, Sources.engine],
    ),
  );
}

// ── Fatiga por músculo (mapa corporal) ─────────────────────────────────────

/// La fatiga local de un músculo baja a la mitad cada [muscleHalfLifeHours]:
/// tras ~72 h queda poco más de un 10 %. La síntesis de proteína y la
/// recuperación del rendimiento tras una sesión dura rondan 48–72 h.
const double muscleHalfLifeHours = 24;

/// Series duras recientes (ya decaídas) con las que un músculo se considera
/// "cargado del todo". Suposición del motor.
const double muscleFullLoadSets = 6;

/// 0 = recuperado, 1 = muy cargado, por músculo, a fecha de [now].
Map<Muscle, double> muscleFatigue({
  required Iterable<WorkSet> history,
  required Map<String, ExerciseProfile> exercises,
  required DateTime now,
}) {
  final out = {for (final m in Muscle.values) m: 0.0};
  for (final s in history) {
    if (s.isWarmup || s.reps == 0 || (s.rir ?? 0) > hardSetMaxRir) continue;
    if (s.performedAt.isAfter(now)) continue;
    final hours = now.difference(s.performedAt).inMinutes / 60;
    if (hours > 24 * 7) continue;
    final decay = math.pow(0.5, hours / muscleHalfLifeHours).toDouble() * setLoad(s);
    final p = exercises[s.exerciseId];
    if (p == null) continue;
    for (final m in p.primary) {
      out[m] = out[m]! + decay;
    }
    for (final m in p.secondary) {
      out[m] = out[m]! + decay * secondaryMuscleWeight;
    }
  }
  return {for (final e in out.entries) e.key: (e.value / muscleFullLoadSets).clamp(0.0, 1.0)};
}

// ── Historial de volumen y récords ────────────────────────────────────────

/// Series duras por músculo de cada una de las [weeks] últimas semanas
/// (lunes a domingo), de la más antigua a la actual.
List<Map<Muscle, double>> weeklyVolumeHistory({
  required Iterable<WorkSet> history,
  required Map<String, ExerciseProfile> exercises,
  required DateTime now,
  int weeks = 8,
}) {
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - DateTime.monday));
  final sets = [for (final s in history) if (exercises.containsKey(s.exerciseId)) s];
  return [
    for (var w = weeks - 1; w >= 0; w--)
      hardSetsPerMuscle(
        sets: sets,
        exercises: exercises,
        from: DateTime(monday.year, monday.month, monday.day - 7 * w),
        to: DateTime(monday.year, monday.month, monday.day - 7 * w + 7),
      ),
  ];
}

/// Series duras reales (sin repartir entre músculos) de cada una de las
/// [weeks] últimas semanas, de la más antigua a la actual.
List<int> weeklyHardSetCounts({required Iterable<WorkSet> history, required DateTime now, int weeks = 8}) {
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - DateTime.monday));
  return [
    for (var w = weeks - 1; w >= 0; w--)
      () {
        final from = DateTime(monday.year, monday.month, monday.day - 7 * w);
        final to = DateTime(from.year, from.month, from.day + 7);
        return history
            .where((s) =>
                !s.isWarmup &&
                s.reps > 0 &&
                (s.rir ?? 0) <= hardSetMaxRir &&
                !s.performedAt.isBefore(from) &&
                s.performedAt.isBefore(to))
            .length;
      }(),
  ];
}

/// Récords (más peso o más repeticiones que nunca con ese peso) desde
/// [since]. La primera serie de cada ejercicio no cuenta: es el punto de
/// partida, no un récord.
int recordsSince(Iterable<WorkSet> history, DateTime since) {
  final byExercise = <String, List<WorkSet>>{};
  for (final s in history) {
    if (s.isWarmup || s.reps == 0) continue;
    (byExercise[s.exerciseId] ??= []).add(s);
  }
  var n = 0;
  for (final sets in byExercise.values) {
    sets.sort((a, b) => a.performedAt.compareTo(b.performedAt));
    for (var i = 1; i < sets.length; i++) {
      if (sets[i].performedAt.isBefore(since)) continue;
      if (isPersonalRecord(sets[i], sets.take(i)).value) n++;
    }
  }
  return n;
}

// ── Constancia ─────────────────────────────────────────────────────────────

/// Series duras de cada día (clave AAAA-MM-DD local), para la matriz de
/// constancia.
Map<String, int> hardSetsByDay(Iterable<WorkSet> history) {
  final out = <String, int>{};
  for (final s in history) {
    if (s.isWarmup || s.reps == 0 || (s.rir ?? 0) > hardSetMaxRir) continue;
    final d = s.performedAt;
    final key = '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    out[key] = (out[key] ?? 0) + 1;
  }
  return out;
}

/// Racha: semanas seguidas (lunes a domingo) con al menos [perWeek] días
/// entrenados. La semana en curso cuenta solo si ya se cumplió; si no, la
/// racha sigue viva y se cuenta desde la anterior.
int weekStreak({required Iterable<WorkSet> history, required DateTime now, required int perWeek}) {
  if (perWeek < 1) return 0;
  final days = <DateTime>{
    for (final s in history)
      if (!s.isWarmup && s.reps > 0) DateTime(s.performedAt.year, s.performedAt.month, s.performedAt.day),
  };
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - DateTime.monday));
  int trainedIn(DateTime m) =>
      days.where((d) => !d.isBefore(m) && d.isBefore(DateTime(m.year, m.month, m.day + 7))).length;
  var streak = trainedIn(monday) >= perWeek ? 1 : 0;
  for (var w = 1; w < 520; w++) {
    if (trainedIn(DateTime(monday.year, monday.month, monday.day - 7 * w)) < perWeek) break;
    streak++;
  }
  return streak;
}
