import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../library/exercise.dart';

/// Hoja inferior para elegir un ejercicio disponible con tu equipo.
Future<Exercise?> pickExercise(BuildContext context, List<Exercise> available) =>
    showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _Picker(available: available),
    );

class _Picker extends StatefulWidget {
  const _Picker({required this.available});

  final List<Exercise> available;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final items = [
      for (final e in widget.available)
        if (q.isEmpty ||
            e.name.toLowerCase().contains(q) ||
            e.primary.any((m) => m.label.contains(q)))
          e,
    ]..sort((a, b) => a.name.compareTo(b.name));

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(CupertinoIcons.search),
                hintText: 'Buscar por nombre o músculo',
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView(
              controller: controller,
              children: [
                for (final e in items)
                  ListTile(
                    title: Text(e.name),
                    subtitle: Text(e.primary.map((m) => m.label).join(', ')),
                    trailing: e.vision != null ? const Icon(CupertinoIcons.videocam) : null,
                    onTap: () => Navigator.of(context).pop(e),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
