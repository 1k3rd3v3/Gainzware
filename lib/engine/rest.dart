/// Descanso entre series. Fundamento: docs/science/planificacion.md, "Descanso".
library;

import 'evidence.dart';
import 'explanation.dart';

/// Multiarticulares: 2–3 min. Descansar poco recorta las repeticiones de las
/// series siguientes y, con ellas, el volumen efectivo (Schoenfeld 2016).
const restCompound = Duration(seconds: 150);

/// Aislamiento: menos fatiga sistémica, se recupera antes.
const restIsolation = Duration(seconds: 90);

Recommendation<Duration> restTarget({required bool compound}) {
  final d = compound ? restCompound : restIsolation;
  final label = '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  return Recommendation(
    d,
    Explanation(
      ruleId: compound ? 'rest.compound' : 'rest.isolation',
      summary: compound
          ? 'Descansa unos $label min: en multiarticulares, descansar poco te quita '
              'repeticiones en las series siguientes.'
          : 'Descansa unos $label min: el aislamiento cansa menos y se recupera antes.',
      inputs: {'multiarticular': compound, 'segundos': d.inSeconds},
      evidence: const [Sources.schoenfeld2016Rest, Sources.engine],
    ),
  );
}
