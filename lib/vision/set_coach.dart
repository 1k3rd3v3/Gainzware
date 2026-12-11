/// Entrenador de la serie: decide qué decir (voz) y qué mostrar en cada
/// repetición, y resume la serie al terminar. Dart puro: no habla ni dibuja,
/// solo decide; la sesión lo conecta con la voz y la pantalla.
///
/// Fundamento y límites: docs/science/vision-coach.md y ADR 0009.
library;

import '../engine/engine.dart' show Recommendation, velocityRirEstimate;
import '../library/exercise.dart';
import 'feedback.dart';
import 'rep_analyzer.dart';

/// Por debajo del 80 % del recorrido objetivo, la repetición es parcial.
/// SUPOSICIÓN DEL MOTOR (docs/science/vision-coach.md).
const double partialRom = 0.8;

/// "Estás acortando": una repetición con menos del 85 % del recorrido de
/// las dos primeras, a partir de la cuarta.
const double shorteningRom = 0.85;
const int shorteningFromRep = 4;

/// Un problema que aparece en al menos un tercio de las repeticiones es un
/// patrón, no un accidente: pasa a ser la corrección de la siguiente serie.
const double patternShare = 1 / 3;

/// Repeticiones mínimas entre dos avisos iguales por voz: repetir lo mismo
/// en cada repetición satura y se deja de escuchar.
const int faultRepeatGap = 2;
const int cueRepeatGap = 3;

enum CueKind { start, fault, partial, shortening, stability, tempo, stall, effort, count }

class CoachCue {
  const CoachCue(this.kind, this.say, {this.show, this.alert = false});

  final CueKind kind;

  /// Lo que se dice en voz alta (corto: se oye mientras haces fuerza).
  final String say;

  /// Lo que se muestra en pantalla (puede ser más largo). `null` = nada nuevo.
  final String? show;

  /// Vibración fuerte en lugar de la normal.
  final bool alert;
}

/// En qué punto de la sesión está esta serie.
class SetContext {
  const SetContext({
    required this.setNumber,
    required this.plannedSets,
    required this.targetRir,
    this.previous,
  });

  final int setNumber;
  final int plannedSets;
  final int targetRir;

  /// Resumen de la serie anterior de este ejercicio hoy, si se grabó.
  final SetReport? previous;

  bool get isLast => setNumber >= plannedSets;
}

class SetCoach {
  SetCoach(this.exercise, this.context)
      : spec = exercise.vision ??
            (throw ArgumentError('${exercise.id} no tiene configuración de visión'));

  final Exercise exercise;
  final VisionSpec spec;
  final SetContext context;

  /// Clave del aviso → repetición en que se dijo por última vez.
  final _lastSaid = <String, int>{};

  /// Lo que se dice al empezar: depende de qué serie es y de la anterior.
  CoachCue opening() {
    final c = context;
    final head = c.setNumber > c.plannedSets
        ? 'Serie extra.'
        : c.isLast
            ? 'Última serie.'
            : 'Serie ${c.setNumber} de ${c.plannedSets}.';
    final focus = c.previous?.focus;
    final String tail;
    if (focus != null && !focus.ok) {
      tail = 'Para esta: ${focus.say}';
    } else if (c.isLast && !exercise.compound) {
      tail = 'Si quieres, llega al fallo.';
    } else if (exercise.technique.cues.isNotEmpty) {
      tail = '${exercise.technique.cues.first}.';
    } else {
      tail = '';
    }
    return CoachCue(CueKind.start, '$head $tail'.trim(), show: tail.isEmpty ? null : tail);
  }

  /// Decide el aviso tras una repetición. Siempre dice el número; añade como
  /// mucho una corrección, la de mayor prioridad que no se haya dicho hace
  /// poco. En pantalla se muestra el problema aunque no se diga.
  CoachCue onRep(RepMetrics rep, List<RepMetrics> reps, {double? velocityLossPct}) {
    final issues = _issues(rep, reps, velocityLossPct);
    final n = '${rep.index}.';
    if (issues.isEmpty) return CoachCue(CueKind.count, n);
    final top = issues.first;
    final alert = issues.any((i) => i.kind == CueKind.fault);
    for (final issue in issues) {
      final gap = issue.kind == CueKind.fault ? faultRepeatGap : cueRepeatGap;
      final last = _lastSaid[issue.key];
      if (last != null && rep.index - last <= gap) continue;
      if (issue.once && last != null) continue;
      _lastSaid[issue.key] = rep.index;
      return CoachCue(issue.kind, '$n ${issue.say}', show: issue.show, alert: alert);
    }
    return CoachCue(top.kind, n, show: top.show, alert: alert);
  }

  List<_Issue> _issues(RepMetrics rep, List<RepMetrics> reps, double? lossPct) {
    final out = <_Issue>[];
    for (final f in rep.faults) {
      out.add(_Issue('fault:${f.id}', CueKind.fault, _short(f.message), f.message));
    }
    // Con muchos fotogramas perdidos, recorrido y estabilidad no son fiables.
    if (!rep.lowConfidence) {
      final rom = romFraction(rep, spec.rep);
      final pct = (rom * 100).clamp(0, 150).round();
      if (rom < partialRom) {
        out.add(_Issue('partial', CueKind.partial, 'Recorrido completo.',
            'Repetición parcial: $pct % del recorrido objetivo.'));
      } else if (rep.index >= shorteningFromRep) {
        final first = [for (final r in reps.take(2)) if (!r.lowConfidence) romFraction(r, spec.rep)];
        if (first.isNotEmpty) {
          final base = first.reduce((a, b) => a + b) / first.length;
          if (rom < base * shorteningRom) {
            out.add(_Issue('shortening', CueKind.shortening, 'No acortes el recorrido.',
                'Estás acortando: $pct % frente a ${(base * 100).round()} % al principio.'));
          }
        }
      }
      final stability = spec.stability;
      final drift = rep.driftPct;
      if (stability != null && drift != null && drift > stability.maxDriftPct) {
        out.add(_Issue('stability', CueKind.stability, stability.message,
            '${stability.message} (se movió ${drift.round()} % del tronco).'));
      }
    }
    final tempo = tempoAdvice(rep, spec.rep.concentric);
    if (tempo != null) out.add(_Issue('tempo', CueKind.tempo, 'Controla la bajada.', tempo));
    if (rep.stuck && !_lastSaid.containsKey('stall')) {
      out.add(_Issue('stall', CueKind.stall, 'Repetición dura: estás cerca del fallo.',
          'Te atascaste ${_seconds(rep.stall)} s a mitad de la subida: señal de que quedan pocas.',
          once: true));
    }
    if (lossPct != null && !_lastSaid.containsKey('effort') && !rep.lowConfidence) {
      final rir = velocityRirEstimate(lossPct).value;
      if (rir <= context.targetRir) {
        final left = rir <= 0 ? 'Estás en el fallo o muy cerca.' : 'Te quedan unas $rir.';
        out.add(_Issue('effort', CueKind.effort, left,
            'Velocidad −${lossPct.round()} %: RIR estimado $rir (±1, sin validar). '
            'Tu objetivo es RIR ${context.targetRir}.',
            once: true));
      }
    }
    return out;
  }

  /// Resumen de la serie y la corrección para la siguiente.
  SetReport report(List<RepMetrics> reps, {double? velocityLossPct}) =>
      SetReport.from(exercise, reps, context: context, velocityLossPct: velocityLossPct);
}

class _Issue {
  _Issue(this.key, this.kind, this.say, this.show, {this.once = false});

  final String key;
  final CueKind kind;
  final String say;
  final String show;
  final bool once;
}

/// La corrección principal para la siguiente serie.
class SetFocus {
  const SetFocus({required this.say, required this.why, this.ok = false});

  /// Frase corta para la voz y el titular.
  final String say;

  /// Por qué se eligió: con qué datos.
  final String why;

  /// `true` = no hay nada que corregir.
  final bool ok;
}

/// Una fila del resumen: etiqueta, valor y si es un aviso.
typedef ReportLine = (String label, String value, bool warn);

/// Resumen de una serie grabada con la cámara.
class SetReport {
  const SetReport({
    required this.reps,
    required this.reliableReps,
    required this.romPct,
    required this.romMinPct,
    required this.eccentricS,
    required this.velocityLossPct,
    required this.rir,
    required this.driftPct,
    required this.driftOver,
    required this.faultCounts,
    required this.stuckRep,
    required this.focus,
    required this.lines,
    required this.targetRir,
  });

  final int reps;
  final int reliableReps;

  /// Recorrido medio y mínimo, en % del objetivo (repeticiones fiables).
  final double? romPct;
  final double? romMinPct;

  /// Duración media de la bajada, en segundos.
  final double? eccentricS;
  final double? velocityLossPct;
  final Recommendation<int>? rir;
  final double? driftPct;
  final int driftOver;

  /// Fallos detectados: mensaje → cuántas repeticiones.
  final Map<String, int> faultCounts;
  final int? stuckRep;
  final SetFocus focus;
  final List<ReportLine> lines;
  final int targetRir;

  /// Lo que se dice al guardar la serie.
  String speech({required bool lastSet}) {
    final head = 'Serie hecha: $reps repeticiones.';
    if (lastSet) return focus.ok ? '$head Buen trabajo.' : '$head La próxima vez: ${focus.say}';
    return focus.ok ? '$head ${focus.say}' : '$head Para la siguiente: ${focus.say}';
  }

  factory SetReport.from(
    Exercise exercise,
    List<RepMetrics> reps, {
    required SetContext context,
    double? velocityLossPct,
  }) {
    final spec = exercise.vision!;
    final reliable = [for (final r in reps) if (!r.lowConfidence) r];
    final roms = [for (final r in reliable) romFraction(r, spec.rep) * 100];
    final romPct = roms.isEmpty ? null : roms.reduce((a, b) => a + b) / roms.length;
    final romMin = roms.isEmpty ? null : roms.reduce((a, b) => a < b ? a : b);
    final eccentrics = [
      for (final r in reps)
        (spec.rep.concentric == ConcentricPhase.toTurn ? r.toRest : r.toTurn).inMilliseconds / 1000,
    ];
    final eccentricS = eccentrics.isEmpty ? null : eccentrics.reduce((a, b) => a + b) / eccentrics.length;
    final drifts = [for (final r in reliable) ?r.driftPct];
    final driftPct = drifts.isEmpty ? null : drifts.reduce((a, b) => a + b) / drifts.length;
    final stability = spec.stability;
    final driftOver = stability == null ? 0 : drifts.where((d) => d > stability.maxDriftPct).length;
    final faultCounts = <String, int>{};
    final faultIds = <String, String>{};
    for (final r in reps) {
      for (final f in r.faults) {
        faultCounts[f.message] = (faultCounts[f.message] ?? 0) + 1;
        faultIds[f.message] = f.id;
      }
    }
    final stuck = reps.where((r) => r.stuck).firstOrNull?.index;
    final partials = roms.where((r) => r < partialRom * 100).length;
    final fastDown = [for (final e in eccentrics) if (e < minEccentric.inMilliseconds / 1000) e].length;
    final rir = velocityLossPct == null ? null : velocityRirEstimate(velocityLossPct);

    final n = reps.length;
    bool pattern(int count) => n > 0 && count >= 2 && count / n >= patternShare;

    // Corrección principal, por prioridad: seguridad, recorrido,
    // estabilidad, tempo.
    SetFocus focus;
    final topFault = (faultCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).firstOrNull;
    if (topFault != null && pattern(topFault.value)) {
      final id = faultIds[topFault.key];
      final correction = exercise.technique.faults.where((f) => f.id == id).firstOrNull?.correction;
      focus = SetFocus(
        say: _short(topFault.key),
        why: 'Fallo en ${topFault.value} de $n repeticiones. ${correction ?? ''}'.trim(),
      );
    } else if (pattern(partials)) {
      focus = SetFocus(
        say: 'Recorrido completo; baja el peso si hace falta.',
        why: '$partials de ${roms.length} repeticiones no llegaron al ${(partialRom * 100).round()} % del recorrido. '
            'El recorrido completo da más estímulo que cargar más peso.',
      );
    } else if (stability != null && pattern(driftOver)) {
      focus = SetFocus(
        say: stability.message,
        why: 'El punto de control se movió más del ${stability.maxDriftPct} % del tronco en '
            '$driftOver de ${drifts.length} repeticiones.',
      );
    } else if (pattern(fastDown)) {
      focus = SetFocus(
        say: 'Baja en unos 2 segundos.',
        why: '$fastDown de $n bajadas duraron menos de 1 s: el control en la bajada es parte del estímulo.',
      );
    } else if (rir != null && rir.value >= context.targetRir + 2) {
      focus = SetFocus(
        say: 'Te sobraban repeticiones: haz una o dos más.',
        why: 'Tu velocidad apenas bajó (−${velocityLossPct!.round()} %): RIR estimado ${rir.value} (±1), '
            'por encima de tu objetivo ${context.targetRir}.',
      );
    } else {
      focus = const SetFocus(say: 'Técnica estable: repite así.', why: 'Sin patrones de error en esta serie.', ok: true);
    }

    final prev = context.previous;
    final lines = <ReportLine>[
      if (romPct != null)
        ('Recorrido', '${romPct.round()} % del objetivo (mín. ${romMin!.round()} %)'
            '${_delta(romPct, prev?.romPct, ' %')}', partials > 0),
      if (eccentricS != null)
        ('Bajada', '${_dec(eccentricS)} s de media${_delta(eccentricS, prev?.eccentricS, ' s')}', fastDown > 0),
      if (velocityLossPct != null)
        ('Velocidad', '−${velocityLossPct.round()} % al final${_delta(velocityLossPct, prev?.velocityLossPct, ' %')}',
            false),
      if (rir != null) ('RIR estimado', '${rir.value} (±1, sin validar)', rir.value < context.targetRir),
      if (stability != null && driftPct != null)
        ('Estabilidad', '${driftPct.round()} % del tronco (límite ${stability.maxDriftPct} %)', driftOver > 0),
      for (final MapEntry(key: message, value: count) in faultCounts.entries)
        ('Técnica', '$message ($count de $n)', true),
      if (stuck != null) ('Atasco', 'en la repetición $stuck', false),
      if (reliable.length < n) ('Seguimiento', '${n - reliable.length} repeticiones con poca visibilidad', true),
    ];

    return SetReport(
      reps: n,
      reliableReps: reliable.length,
      romPct: romPct,
      romMinPct: romMin,
      eccentricS: eccentricS,
      velocityLossPct: velocityLossPct,
      rir: rir,
      driftPct: driftPct,
      driftOver: driftOver,
      faultCounts: faultCounts,
      stuckRep: stuck,
      focus: focus,
      lines: lines,
      targetRir: context.targetRir,
    );
  }
}

/// Primera frase de un mensaje: lo justo para decirlo en voz alta.
String _short(String message) {
  final cut = message.indexOf(RegExp(r'[;:]'));
  final s = (cut > 0 ? message.substring(0, cut) : message).trim();
  return s.endsWith('.') ? s : '$s.';
}

String _dec(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

String _seconds(Duration d) => _dec(d.inMilliseconds / 1000);

/// " (+5 % vs. serie anterior)" o vacío.
String _delta(double now, double? before, String unit) {
  if (before == null) return '';
  final d = now - before;
  final shown = unit == ' s' ? _dec(d.abs()) : d.abs().round().toString();
  if (shown == '0' || shown == '0,0') return ' (igual que la anterior)';
  return ' (${d > 0 ? '+' : '−'}$shown$unit vs. anterior)';
}
