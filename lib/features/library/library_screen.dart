import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../data/profile_repository.dart';
import '../../library/exercise.dart';
import '../progress/muscle_groups.dart';
import 'exercise_detail_screen.dart';

/// Pestaña Ejercicios: buscar y filtrar la biblioteca, en rejilla de 2
/// columnas con la figura de cada ejercicio.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  bool _onlyMine = true;
  MuscleGroup? _group;
  Set<Equipment> _owned = AthleteProfile.homeEquipment;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    Services.of(context).profiles.load().then((p) {
      if (p != null && mounted) setState(() => _owned = p.activeEquipment);
    });
  }

  bool _matches(Exercise e) {
    final q = _query.toLowerCase().trim();
    final group = _group;
    return (!_onlyMine || e.availableWith(_owned)) &&
        (group == null || e.primary.any(group.muscles.contains)) &&
        (q.isEmpty ||
            e.name.toLowerCase().contains(q) ||
            e.aliases.any((a) => a.toLowerCase().contains(q)) ||
            [...e.primary, ...e.secondary].any((m) => m.label.contains(q)));
  }

  @override
  Widget build(BuildContext context) {
    final library = Services.of(context).library;
    final items = library.all.where(_matches).toList()..sort((a, b) => a.name.compareTo(b.name));
    final top = MediaQuery.paddingOf(context).top;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: top),
            child: ScreenHeader(
              kicker: items.length == library.all.length
                  ? '${library.all.length} en la biblioteca'
                  : '${items.length} de ${library.all.length}',
              title: 'Ejercicios',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gz.gutter, 12, Gz.gutter, 10),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(CupertinoIcons.search),
                hintText: 'Nombre, alias o músculo',
                fillColor: const Color(0x12FFFFFF),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: Color(0x14FFFFFF)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: Color(0x40FFFFFF)),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Gz.gutter),
              children: [
                FilterChip(
                  label: const Text('Mi equipo'),
                  selected: _onlyMine,
                  onSelected: (v) => setState(() => _onlyMine = v),
                ),
                for (final g in MuscleGroup.values) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(g.label),
                    selected: _group == g,
                    onSelected: (v) => setState(() => _group = v ? g : null),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text('Nada coincide con el filtro.', textAlign: TextAlign.center, style: TextStyle(color: Gz.muted)),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Gz.gutter, Gz.gap, Gz.gutter, 132),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: Gz.gap,
              crossAxisSpacing: Gz.gap,
              childAspectRatio: 0.74,
            ),
            itemCount: items.length,
            itemBuilder: (context, i) => _ExerciseTile(exercise: items[i]),
          ),
        ),
      ],
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final e = exercise;
    return GzCard(
      padding: EdgeInsets.zero,
      semanticLabel: e.name,
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ExerciseDetailScreen(exercise: e),
      )),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(children: [
              // Foco suave detrás de la figura.
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, 0.5),
                      radius: 0.75,
                      colors: [Color(0x14FFFFFF), Color(0x00FFFFFF)],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 18, 8, 0),
                  child: Hero(
                    tag: 'figure-${e.id}',
                    child: ExerciseFigure(exercise: e, t: 1, showAngle: false),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: Text(e.compound ? 'MULTI' : 'AISLADO', style: Gz.kickerStyle.copyWith(fontSize: 10)),
              ),
              if (e.vision != null)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Semantics(
                    label: 'Con cámara',
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(color: Gz.training.withValues(alpha: 0.16), shape: BoxShape.circle),
                      child: Icon(CupertinoIcons.videocam_fill, size: 14, color: Gz.training),
                    ),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, height: 1.25, fontWeight: FontWeight.w600, letterSpacing: -0.1)),
                const SizedBox(height: 2),
                Text(e.primary.map((m) => m.label).join(', '),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: Gz.noteStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
