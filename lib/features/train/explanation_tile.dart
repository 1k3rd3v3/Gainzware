import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';

/// "¿Por qué?": la explicación del motor con sus fuentes. Para un
/// principiante, entender la decisión vale tanto como la decisión.
class ExplanationTile extends StatelessWidget {
  const ExplanationTile({super.key, required this.explanation, this.title = '¿Por qué?'});

  final Explanation explanation;

  /// Qué se explica, cuando hay varias en la misma tarjeta.
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text(title, style: theme.textTheme.labelLarge),
        children: [
          Text(explanation.summary),
          const SizedBox(height: 6),
          for (final e in explanation.evidence)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${e.level.label}${e.verified ? '' : ' · cita sin verificar'}\n${e.citation}',
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}
