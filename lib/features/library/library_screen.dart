import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/profile_repository.dart';
import '../../library/exercise.dart';
import 'exercise_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  bool _onlyMine = true;
  Set<Equipment> _owned = AthleteProfile.homeEquipment;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Services.of(context).profiles.load().then((p) {
      if (p != null && mounted) setState(() => _owned = p.equipment);
    });
  }

  @override
  Widget build(BuildContext context) {
    final library = Services.of(context).library;
    final q = _query.toLowerCase();
    final items = [
      for (final e in library.all)
        if ((!_onlyMine || e.availableWith(_owned)) &&
            (q.isEmpty ||
                e.name.toLowerCase().contains(q) ||
                e.aliases.any((a) => a.toLowerCase().contains(q)) ||
                [...e.primary, ...e.secondary].any((m) => m.label.contains(q))))
          e,
    ]..sort((a, b) => a.name.compareTo(b.name));

    return Scaffold(
      appBar: AppBar(title: Text(items.length == library.all.length
          ? 'Biblioteca (${library.all.length})'
          : 'Biblioteca (${items.length} de ${library.all.length})')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Nombre, alias o músculo',
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SwitchListTile(
            title: const Text('Solo con mi equipo'),
            value: _onlyMine,
            onChanged: (v) => setState(() => _onlyMine = v),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final e in items)
                  ListTile(
                    title: Text(e.name),
                    subtitle: Text(
                      '${e.primary.map((m) => m.label).join(', ')}'
                      '${e.secondary.isEmpty ? '' : ' · ${e.secondary.map((m) => m.label).join(', ')}'}',
                    ),
                    trailing: e.vision != null ? const Icon(Icons.videocam_outlined) : null,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ExerciseDetailScreen(exercise: e),
                    )),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
