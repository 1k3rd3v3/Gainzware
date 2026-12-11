import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/theme.dart';
import '../../engine/engine.dart';

/// Series por músculo frente al rango 10–20 (franja). Acento = en rango,
/// gris = por debajo, rojo = por encima. Lo usan Plan y Progreso.
class VolumeBars extends StatelessWidget {
  const VolumeBars({super.key, required this.volume});

  final Map<Muscle, double> volume;

  @override
  Widget build(BuildContext context) => Column(
        children: [for (final m in Muscle.values) _VolumeBar(muscle: m, sets: volume[m] ?? 0)],
      );
}

class _VolumeBar extends StatelessWidget {
  const _VolumeBar({required this.muscle, required this.sets});

  final Muscle muscle;
  final double sets;

  @override
  Widget build(BuildContext context) {
    const maxShown = weeklySetsMax * 1.4;
    final status = assessWeeklyVolume(muscle, sets).value;
    final color = switch (status) {
      VolumeStatus.belowRange => Gz.dim,
      VolumeStatus.inRange => Gz.training,
      VolumeStatus.aboveRange => Gz.warn,
    };
    return Semantics(
      label: '${muscle.label}: ${decimal(sets)} series',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            SizedBox(width: 118, child: Text(muscle.label, style: const TextStyle(fontSize: 13))),
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                double x(double v) => (v / maxShown).clamp(0, 1) * c.maxWidth;
                return SizedBox(
                  height: 10,
                  child: Stack(
                    children: [
                      Container(decoration: BoxDecoration(color: Gz.surfaceHigh, borderRadius: BorderRadius.circular(5))),
                      Positioned(
                        left: x(weeklySetsMin),
                        width: x(weeklySetsMax) - x(weeklySetsMin),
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
