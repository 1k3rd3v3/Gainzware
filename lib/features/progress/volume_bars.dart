import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/theme.dart';
import '../../engine/engine.dart';

/// Series por músculo frente a su rango (franja). Sin [targets], el rango
/// general 10–20; con [targets], el de la prioridad de cada músculo y una
/// marca en el objetivo de esta semana (ADR 0014). Acento = en rango,
/// gris = por debajo, rojo = por encima. Lo usan Plan y Progreso.
class VolumeBars extends StatelessWidget {
  const VolumeBars({super.key, required this.volume, this.targets});

  final Map<Muscle, double> volume;
  final Map<Muscle, MuscleTarget>? targets;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final m in Muscle.values) _VolumeBar(muscle: m, sets: volume[m] ?? 0, target: targets?[m]),
        ],
      );
}

class _VolumeBar extends StatelessWidget {
  const _VolumeBar({required this.muscle, required this.sets, this.target});

  final Muscle muscle;
  final double sets;
  final MuscleTarget? target;

  @override
  Widget build(BuildContext context) {
    const maxShown = weeklySetsMax * 1.4;
    final t = target;
    final minimum = t?.priority == MusclePriority.minimum;
    final lo = t == null ? weeklySetsMin : t.sets;
    final hi = t == null ? weeklySetsMax : t.max;
    final status = minimum ? VolumeStatus.inRange : assessWeeklyVolume(muscle, sets, min: lo - 0.5, max: hi + 0.5).value;
    final color = switch (status) {
      _ when minimum => Gz.dim,
      VolumeStatus.belowRange => Gz.dim,
      VolumeStatus.inRange => t?.priority == MusclePriority.maintain ? Gz.recovery : Gz.training,
      VolumeStatus.aboveRange => Gz.warn,
    };
    return Semantics(
      label: '${muscle.label}: ${decimal(sets)} series',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            if (t != null)
              Container(
                width: 3,
                height: 14,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: switch (t.priority) {
                    MusclePriority.grow => Gz.training,
                    MusclePriority.maintain => Gz.recovery,
                    MusclePriority.minimum => Gz.dim,
                  },
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            SizedBox(width: t == null ? 118 : 107, child: Text(muscle.label, style: const TextStyle(fontSize: 13))),
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                double x(double v) => (v / maxShown).clamp(0, 1) * c.maxWidth;
                return SizedBox(
                  height: 10,
                  child: Stack(
                    children: [
                      Container(decoration: BoxDecoration(color: Gz.surfaceHigh, borderRadius: BorderRadius.circular(5))),
                      if (!minimum)
                        Positioned(
                          left: x(lo),
                          width: math.max(2, x(hi) - x(lo)),
                          top: 0,
                          bottom: 0,
                          child: const ColoredBox(color: Color(0x1FFFFFFF)),
                        ),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: x(sets)),
                        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Gz.slow,
                        curve: Curves.easeOutCubic,
                        builder: (context, w, _) => Container(
                          width: w,
                          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            SizedBox(
              width: 36,
              child: Text(decimal(sets),
                  textAlign: TextAlign.right,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ],
        ),
      ),
    );
  }
}
