import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../vision/vision.dart';

/// Color de una nota de técnica (verde ≥85, cian ≥70, amarillo ≥50, rojo).
Color scoreColor(double score) => switch (score) {
      >= 85 => Gz.weight,
      >= 70 => Gz.strength,
      >= 50 => Gz.kcal,
      _ => Gz.warn,
    };

String bodyPointLabel(BodyPoint p) => switch (p) {
      BodyPoint.shoulder => 'hombro',
      BodyPoint.elbow => 'codo',
      BodyPoint.wrist => 'muñeca',
      BodyPoint.hip => 'cadera',
      BodyPoint.knee => 'rodilla',
      BodyPoint.ankle => 'tobillo',
    };

/// Informe técnico de la última serie grabada con la cámara (ADR 0016):
/// nota y su desglose, la corrección para la siguiente, velocidad y nota de
/// cada repetición, curvas del ángulo, trayectoria y todos los datos.
class SetReportCard extends StatelessWidget {
  const SetReportCard({super.key, required this.report});

  final SetReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final focus = r.focus;
    final score = r.score;
    return GzCard(
      marked: true,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('INFORME TÉCNICO · ÚLTIMA SERIE CON CÁMARA', style: Gz.kickerStyle),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            if (score != null) ...[
              ProgressRing(
                value: score / 100,
                size: 92,
                stroke: 9,
                color: scoreColor(score),
                semanticLabel: 'Nota técnica ${score.round()} de 100',
                center: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${score.round()}', style: Gz.number(30, color: scoreColor(score))),
                  Text(gradeOf(score), style: const TextStyle(fontSize: 10.5, color: Gz.muted, fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(focus.ok ? CupertinoIcons.checkmark_circle : CupertinoIcons.lightbulb,
                      size: 18, color: focus.ok ? Gz.weight : Gz.kcal),
                  const SizedBox(width: 6),
                  Text(focus.ok ? 'Bien hecho' : 'Para la siguiente', style: Gz.labelStyle),
                ]),
                const SizedBox(height: 4),
                Text(focus.say, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.3)),
                const SizedBox(height: 2),
                Text(focus.why, style: Gz.noteStyle),
              ]),
            ),
          ]),
          if (r.breakdown case final b?) ...[
            const SizedBox(height: 16),
            for (final p in b.parts) _PartRow(part: p),
          ],
          if (r.repSpeeds.isNotEmpty) ...[
            const SizedBox(height: 16),
            _RepBars(report: r),
          ],
          if (r.curves.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('CURVA DEL ÁNGULO · ${r.curves.length} REPETICIONES', style: Gz.kickerStyle.copyWith(fontSize: 10.5)),
            const SizedBox(height: 8),
            LineChart(
              height: 130,
              lines: [
                for (final (i, c) in r.curves.indexed)
                  ChartLine(
                    points: [for (final (t, d) in c) Offset(t * 100, d)],
                    color: i == r.curves.length - 1 ? Gz.training : Gz.training.withValues(alpha: 0.28),
                    width: i == r.curves.length - 1 ? 2.5 : 1.4,
                  ),
              ],
              xLabels: ('inicio', 'fin'),
              yFormat: (v) => '${v.round()}°',
              semanticLabel: 'Curvas del ángulo de ${r.curves.length} repeticiones',
            ),
            const SizedBox(height: 4),
            const Text('Cada línea es una repetición; la naranja, la última. Si se superponen, repites el movimiento igual.',
                style: Gz.noteStyle),
          ],
          if (r.paths.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 120, height: 150, child: PathPlot(paths: r.paths, mean: r.meanPath)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('TRAYECTORIA${r.pathPoint == null ? '' : ' · ${bodyPointLabel(r.pathPoint!).toUpperCase()}'}',
                      style: Gz.kickerStyle.copyWith(fontSize: 10.5)),
                  const SizedBox(height: 6),
                  Text(
                    r.pathDeviationPct == null
                        ? 'El camino que sigue el punto que más se mueve.'
                        : 'Cada repetición se separa ${r.pathDeviationPct!.round()} % del largo de tu tronco de tu trayectoria media (blanca).',
                    style: Gz.noteStyle.copyWith(color: Gz.text),
                  ),
                  const SizedBox(height: 4),
                  const Text('Menos separación = movimiento más repetible.', style: Gz.noteStyle),
                  if (r.asymmetryPct case final a?) ...[
                    const SizedBox(height: 10),
                    Text('Simetría: ${a.round()} % de diferencia izquierda–derecha',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: a > asymmetryOkPct ? Gz.kcal : Gz.weight)),
                  ],
                ]),
              ),
            ]),
          ],
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Todos los datos', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              children: [
                for (final (label, value, warn) in r.lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 104, child: Text(label, style: Gz.labelStyle)),
                      Expanded(child: Text(value, style: TextStyle(fontSize: 13, color: warn ? Gz.warn : Gz.text))),
                    ]),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'Umbrales y pesos de la nota provisionales: la visión aún no se ha validado con tus videos.',
                  style: TextStyle(fontSize: 12, color: Gz.dim),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PartRow extends StatelessWidget {
  const _PartRow({required this.part});

  final ScorePart part;

  @override
  Widget build(BuildContext context) {
    final color = scoreColor(part.value * 100);
    return Semantics(
      label: '${part.label}: ${part.points.round()} de ${part.weight.round()} puntos, ${part.detail}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(part.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
            Text('${part.points.round()}/${part.weight.round()}',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ]),
          const SizedBox(height: 4),
          MeterBar(value: part.value, color: color, height: 6),
          const SizedBox(height: 2),
          Text(part.detail, style: Gz.noteStyle.copyWith(fontSize: 11.5), maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

/// Velocidad de la fase de esfuerzo de cada repetición, con su nota debajo.
class _RepBars extends StatelessWidget {
  const _RepBars({required this.report});

  final SetReport report;

  @override
  Widget build(BuildContext context) {
    final speeds = report.repSpeeds;
    final top = speeds.fold(1.0, math.max);
    final scores = report.repScores;
    final loss = report.velocityLossPct;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('VELOCIDAD POR REPETICIÓN', style: Gz.kickerStyle.copyWith(fontSize: 10.5))),
        if (loss != null)
          Text('−${loss.round()} % al final',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Gz.strength)),
      ]),
      const SizedBox(height: 8),
      Semantics(
        label: 'Velocidad de ${speeds.length} repeticiones${loss == null ? '' : ', pérdida ${loss.round()} %'}',
        excludeSemantics: true,
        child: SizedBox(
          height: 92,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final (i, v) in speeds.indexed)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text('${v.round()}', style: const TextStyle(fontSize: 9.5, color: Gz.dim, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Container(
                      height: 52 * (v / top) + 2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Gz.strength.withValues(alpha: 0.35), Gz.strength],
                        ),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      i < scores.length ? '${scores[i].round()}' : '·',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: i < scores.length ? scoreColor(scores[i]) : Gz.dim,
                      ),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 2),
      const Text('Arriba, °/s de la fase de esfuerzo; abajo, la nota de cada repetición.', style: Gz.noteStyle),
    ]);
  }
}

/// Trayectorias de la serie (tenues) y su media (blanca), con la misma
/// escala en los dos ejes para no deformar el camino.
class PathPlot extends StatelessWidget {
  const PathPlot({super.key, required this.paths, required this.mean});

  final List<List<(double, double)>> paths;
  final List<(double, double)> mean;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0x0AFFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Gz.cardEdge),
        ),
        child: CustomPaint(painter: _PathPainter(paths, mean)),
      );
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.paths, this.mean);

  final List<List<(double, double)>> paths;
  final List<(double, double)> mean;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [for (final p in paths) ...p, ...mean];
    if (all.isEmpty) return;
    var x0 = all.map((p) => p.$1).reduce(math.min), x1 = all.map((p) => p.$1).reduce(math.max);
    var y0 = all.map((p) => p.$2).reduce(math.min), y1 = all.map((p) => p.$2).reduce(math.max);
    final span = math.max(math.max(x1 - x0, y1 - y0), 0.05) * 1.25;
    final cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
    x0 = cx - span / 2;
    y0 = cy - span / 2;
    const pad = 12.0;
    final scale = math.min(size.width, size.height) - 2 * pad;
    final ox = (size.width - scale) / 2, oy = (size.height - scale) / 2;
    Offset at((double, double) p) => Offset(ox + (p.$1 - x0) / span * scale, oy + (p.$2 - y0) / span * scale);

    // Rejilla: cada 0,1 tronco.
    final grid = Paint()
      ..color = const Color(0x10FFFFFF)
      ..strokeWidth = 1;
    for (var v = (x0 / 0.1).ceil() * 0.1; v <= x0 + span; v += 0.1) {
      final x = at((v, y0)).dx;
      canvas.drawLine(Offset(x, oy), Offset(x, oy + scale), grid);
    }
    for (var v = (y0 / 0.1).ceil() * 0.1; v <= y0 + span; v += 0.1) {
      final y = at((x0, v)).dy;
      canvas.drawLine(Offset(ox, y), Offset(ox + scale, y), grid);
    }

    void line(List<(double, double)> pts, Paint paint) {
      if (pts.length < 2) return;
      final path = Path()..moveTo(at(pts.first).dx, at(pts.first).dy);
      for (final p in pts.skip(1)) {
        path.lineTo(at(p).dx, at(p).dy);
      }
      canvas.drawPath(path, paint);
    }

    for (final p in paths) {
      line(p, Paint()
        ..color = Gz.training.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round);
    }
    line(mean, Paint()
      ..color = Gz.text
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);
    if (mean.isNotEmpty) {
      canvas.drawCircle(at(mean.first), 4, Paint()..color = Gz.text);
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.paths != paths || old.mean != mean;
}
