import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../vision/set_coach.dart';

/// Resumen de la última serie grabada con la cámara: la corrección para la
/// siguiente (con su porqué) y las métricas en las que se basa.
class SetReportCard extends StatelessWidget {
  const SetReportCard({super.key, required this.report});

  final SetReport report;

  @override
  Widget build(BuildContext context) {
    final focus = report.focus;
    return GzCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ÚLTIMA SERIE CON CÁMARA', style: Gz.kickerStyle),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(focus.ok ? Icons.check_circle_outline : Icons.tips_and_updates_outlined,
                size: 20, color: focus.ok ? Gz.weight : Gz.text),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(focus.ok ? focus.say : 'Siguiente serie: ${focus.say}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(focus.why, style: Gz.noteStyle.copyWith(fontSize: 13)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          for (final (label, value, warn) in report.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 96, child: Text(label, style: Gz.labelStyle)),
                Expanded(
                  child: Text(value, style: TextStyle(fontSize: 13, color: warn ? Gz.warn : Gz.text)),
                ),
              ]),
            ),
          const SizedBox(height: 6),
          const Text(
            'Umbrales provisionales: la visión aún no se ha validado con tus videos.',
            style: TextStyle(fontSize: 12, color: Gz.dim),
          ),
        ],
      ),
    );
  }
}
