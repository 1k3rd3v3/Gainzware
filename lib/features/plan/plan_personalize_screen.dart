import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../data/plan_repository.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart';
import '../../library/exercise.dart';
import '../../library/plan_preferences.dart';

/// Color de cada prioridad: Crecer con el color de entrenamiento, Mantener
/// con el de recuperación y Mínimo apagado.
Color priorityColor(MusclePriority p) => switch (p) {
      MusclePriority.grow => Gz.training,
      MusclePriority.maintain => Gz.recovery,
      MusclePriority.minimum => Gz.dim,
    };

/// Músculos agrupados por zona, para que la lista se lea de un vistazo.
const muscleRegions = [
  ('Torso', [Muscle.chest, Muscle.lats, Muscle.upperBack]),
  ('Hombros', [Muscle.sideDelts, Muscle.rearDelts, Muscle.frontDelts]),
  ('Brazos', [Muscle.biceps, Muscle.triceps]),
  ('Piernas', [Muscle.quads, Muscle.hamstrings, Muscle.glutes, Muscle.calves]),
  ('Core', [Muscle.abs]),
];

/// Ritmos de ganancia de peso (% del peso corporal por semana).
const _gainPresets = [
  (0.25, 'Lento', 'Menos grasa; la fuerza sube más despacio'),
  (0.35, 'Recomendado', 'Equilibrio entre músculo y grasa'),
  (0.5, 'Rápido', 'Si te cuesta mucho subir de peso'),
];

/// Plan → Personalizar (ADR 0014): todo lo que el generador usa para
/// adaptar el plan a ti. Se guarda al pulsar "Guardar" y el plan se
/// regenera al momento.
class PlanPersonalizeScreen extends StatefulWidget {
  const PlanPersonalizeScreen({super.key, required this.settings});

  final PlanSettings settings;

  @override
  State<PlanPersonalizeScreen> createState() => _PlanPersonalizeScreenState();
}

class _PlanPersonalizeScreenState extends State<PlanPersonalizeScreen> {
  late PlanPreferences _prefs = widget.settings.preferences;
  AthleteProfile? _profile;
  double? _gainPct;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_profile == null) {
      Services.of(context).profiles.load().then((p) {
        if (!mounted || p == null) return;
        setState(() {
          _profile = p;
          _gainPct ??= p.targetGainPct;
        });
      });
    }
  }

  void _setPriority(Muscle m, MusclePriority p) =>
      setState(() => _prefs = _prefs.copyWith(priorities: {..._prefs.priorities, m: p}));

  @override
  Widget build(BuildContext context) {
    final s = Services.of(context);
    final warning = focusWarning(_prefs.priorities, level: widget.settings.level);
    final grow = _prefs.priorities.values.where((p) => p == MusclePriority.grow).length;
    final owned = _profile?.activeEquipment ?? AthleteProfile.homeEquipment;
    final marked = _prefs.favorites.length + _prefs.banned.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Personalizar plan')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          // ── Volumen óptimo personal (ADR 0018) ──
          const SectionLabel('Tu volumen óptimo'),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gz.gutter, 0, Gz.gutter, 8),
            child: Text(
              'Antes de fijar tu volumen máximo, tres preguntas sobre lo que recuperas. '
              'De 10 a 20 series por músculo la ganancia es grande; por encima, cada serie '
              'aporta menos y cuesta más. Tu punto dulce depende de esto.',
              style: Gz.noteStyle,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _VolumeQuiz(
              level: widget.settings.level,
              age: _profile?.ageOn(DateTime.now()),
              value: _prefs.recovery,
              onChanged: (r) => setState(() => _prefs = _prefs.copyWith(recovery: r)),
            ),
          ),

          // ── Prioridades ──
          SectionLabel('Prioridad por músculo', trailing: TintPill('$grow en Crecer', color: Gz.training)),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gz.gutter, 0, Gz.gutter, 8),
            child: Text(
              'Crecer: volumen que sube cada semana del bloque. Mantener: ~1/3, '
              'suficiente para no perder. Mínimo: sin ejercicios directos. '
              'Especializar es decidir qué no priorizas ahora.',
              style: Gz.noteStyle,
            ),
          ),
          if (warning != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: GzCard(
                borderColor: Gz.kcal.withValues(alpha: 0.4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(CupertinoIcons.scope, color: Gz.kcal, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Text(warning.summary, style: Gz.noteStyle.copyWith(color: Gz.text))),
                ]),
              ),
            ),
          for (final (region, muscles) in muscleRegions)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: GzCard(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(region.toUpperCase(), style: Gz.kickerStyle),
                    for (final m in muscles)
                      _PriorityRow(
                        muscle: m,
                        value: _prefs.priorityOf(m),
                        onChanged: (p) => _setPriority(m, p),
                      ),
                  ],
                ),
              ),
            ),

          // ── Tiempo ──
          const SectionLabel('Minutos por sesión'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in [30, 45, 60, 75, 90, null])
                ChoiceChip(
                  label: Text(m == null ? 'Sin límite' : '$m min'),
                  selected: _prefs.sessionMinutes == m,
                  onSelected: (_) => setState(() => _prefs = _prefs.copyWith(sessionMinutes: () => m)),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gz.gutter, 8, Gz.gutter, 0),
            child: Text(
              'Incluye calentamiento y descansos (2:30 en multiarticulares, 1:30 en aislamiento). '
              'Si no cabe, se recorta primero lo menos prioritario y te avisa.',
              style: Gz.noteStyle,
            ),
          ),

          // ── Molestias ──
          const SectionLabel('Molestias articulares'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in JointArea.values)
                FilterChip(
                  label: Text(a.label),
                  selected: _prefs.joints.contains(a),
                  onSelected: (on) => setState(() => _prefs = _prefs.copyWith(
                        joints: on ? {..._prefs.joints, a} : ({..._prefs.joints}..remove(a)),
                      )),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gz.gutter, 8, Gz.gutter, 0),
            child: Text(
              'Se cambian los ejercicios que cargan esa zona por otros que no, si los hay. '
              'Los que quedan llevan 1 repetición más en reserva. Si el dolor es agudo, '
              'persiste o empeora, consulta a un profesional de la salud.',
              style: Gz.noteStyle,
            ),
          ),

          // ── Ejercicios ──
          const SectionLabel('Ejercicios'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GzCard(
              onTap: () async {
                final result = await Navigator.of(context).push<PlanPreferences>(MaterialPageRoute(
                  builder: (_) => _ExercisePrefsScreen(
                    prefs: _prefs,
                    exercises: s.library.availableWith(owned)..sort((a, b) => a.name.compareTo(b.name)),
                  ),
                ));
                if (result != null) setState(() => _prefs = result);
              },
              child: Row(children: [
                const Icon(CupertinoIcons.star_fill, color: Gz.kcal),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Favoritos y vetados', style: TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      marked == 0
                          ? 'Elige los que prefieres y los que nunca quieres hacer'
                          : '${_prefs.favorites.length} favoritos · ${_prefs.banned.length} vetados',
                      style: Gz.noteStyle,
                    ),
                  ]),
                ),
                const Icon(CupertinoIcons.chevron_right, color: Gz.dim),
              ]),
            ),
          ),

          // ── Peso ──
          const SectionLabel('Ritmo de ganancia de peso'),
          for (final (pct, label, note) in _gainPresets)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: GzCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                borderColor: _gainPct == pct ? Gz.weight : null,
                onTap: _profile == null ? null : () => setState(() => _gainPct = pct),
                semanticLabel: '$label, $pct por ciento por semana',
                child: Row(children: [
                  Icon(_gainPct == pct ? CupertinoIcons.largecircle_fill_circle : CupertinoIcons.circle,
                      color: _gainPct == pct ? Gz.weight : Gz.dim),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('$label · ${pct.toStringAsFixed(2)} %/semana',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(note, style: Gz.noteStyle),
                    ]),
                  ),
                ]),
              ),
            ),
          if (_profile == null)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: Gz.gutter),
              child: Text('Completa tu perfil en Datos para elegir el ritmo.', style: Gz.noteStyle),
            ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _saving ? null : () => _save(s),
            child: Text(_saving ? 'Guardando…' : 'Guardar y regenerar el plan'),
          ),
        ),
      ),
    );
  }

  Future<void> _save(AppServices s) async {
    setState(() => _saving = true);
    try {
      await s.plans.save(widget.settings.copyWith(preferences: _prefs));
      final p = _profile, gain = _gainPct;
      if (p != null && gain != null && gain != p.targetGainPct) {
        await s.profiles.save(p.copyWith(targetGainPct: gain));
      }
      s.changed();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se guardó: $e')));
    }
  }
}

class _PriorityRow extends StatelessWidget {
  const _PriorityRow({required this.muscle, required this.value, required this.onChanged});

  final Muscle muscle;
  final MusclePriority value;
  final ValueChanged<MusclePriority> onChanged;

  @override
  Widget build(BuildContext context) {
    final label = muscle.label[0].toUpperCase() + muscle.label.substring(1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Container(
          width: 4,
          height: 28,
          decoration: BoxDecoration(color: priorityColor(value), borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
        for (final p in MusclePriority.values)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Semantics(
              button: true,
              selected: p == value,
              label: '$label: ${p.label}',
              excludeSemantics: true,
              child: GestureDetector(
                key: ValueKey('priority_${muscle.name}_${p.name}'),
                onTap: () => onChanged(p),
                child: AnimatedContainer(
                  duration: Gz.fast,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: p == value ? priorityColor(p).withValues(alpha: 0.18) : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p == value ? priorityColor(p) : Gz.edge),
                  ),
                  child: Text(
                    p.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p == value ? priorityColor(p) : Gz.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Lista de ejercicios con tu equipo: toca para marcar favorito (estrella),
/// vuelve a tocar para vetar y otra vez para dejarlo neutro.
class _ExercisePrefsScreen extends StatefulWidget {
  const _ExercisePrefsScreen({required this.prefs, required this.exercises});

  final PlanPreferences prefs;
  final List<Exercise> exercises;

  @override
  State<_ExercisePrefsScreen> createState() => _ExercisePrefsScreenState();
}

class _ExercisePrefsScreenState extends State<_ExercisePrefsScreen> {
  late final Set<String> _fav = {...widget.prefs.favorites};
  late final Set<String> _ban = {...widget.prefs.banned};

  void _cycle(String id) => setState(() {
        if (_fav.remove(id)) {
          _ban.add(id);
        } else if (!_ban.remove(id)) {
          _fav.add(id);
        }
      });

  @override
  Widget build(BuildContext context) => PopScope<PlanPreferences>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.of(context).pop(widget.prefs.copyWith(favorites: _fav, banned: _ban));
        },
        child: Scaffold(
          appBar: AppBar(title: const Text('Favoritos y vetados')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(Gz.gutter, 4, Gz.gutter, 8),
                child: Text(
                  'Toca una vez: favorito (se elige antes que otros parecidos). '
                  'Dos veces: vetado (nunca aparece). Tres: neutro.',
                  style: Gz.noteStyle,
                ),
              ),
              for (final e in widget.exercises)
                ListTile(
                  onTap: () => _cycle(e.id),
                  title: Text(e.name),
                  subtitle: Text(e.primary.map((m) => m.label).join(' · '), style: Gz.noteStyle),
                  trailing: _fav.contains(e.id)
                      ? const Icon(CupertinoIcons.star_fill, color: Gz.kcal, semanticLabel: 'Favorito')
                      : _ban.contains(e.id)
                          ? const Icon(CupertinoIcons.nosign, color: Gz.warn, semanticLabel: 'Vetado')
                          : const Icon(CupertinoIcons.star, color: Gz.dim, semanticLabel: 'Neutro'),
                ),
            ],
          ),
        ),
      );
}


/// Cuestionario del volumen óptimo: sueño, estrés y recuperación, con el
/// rango resultante a la vista mientras respondes.
class _VolumeQuiz extends StatelessWidget {
  const _VolumeQuiz({required this.level, required this.age, required this.value, required this.onChanged});

  final TrainingLevel level;
  final int? age;
  final RecoveryProfile? value;
  final ValueChanged<RecoveryProfile> onChanged;

  @override
  Widget build(BuildContext context) {
    final v = value;
    final r = v ?? const RecoveryProfile();
    final range = personalGrowRange(level: level, profile: r, age: age);
    final base = growRanges[level]!;
    Widget row<T>(String label, List<(T, String)> options, T? selected, RecoveryProfile Function(T) make) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Gz.labelStyle),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (o, text) in options)
                ChoiceChip(
                  label: Text(text),
                  selected: v != null && o == selected,
                  onSelected: (_) => onChanged(make(o)),
                ),
            ]),
          ]),
        );
    return GzCard(
      marked: true,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('CRECER · SERIES/SEMANA', style: Gz.kickerStyle),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  v == null
                      ? '${base.start.toInt()} → ${base.max.toInt()}'
                      : '${range.value.start.toInt()} → ${range.value.max.toInt()}',
                  style: Gz.number(34, color: Gz.training),
                ),
              ),
            ]),
          ),
          TintPill(v == null ? 'Por nivel' : 'Personal', color: v == null ? Gz.muted : Gz.training),
        ]),
        const SizedBox(height: 6),
        Text(
          v == null ? 'Sin responder: se usa el rango de tu nivel (${level.label.toLowerCase()}).' : range.why.summary,
          style: Gz.noteStyle,
        ),
        row<double>('Sueño habitual', const [(5.5, '<6 h'), (6.5, '6–7 h'), (7.5, '7–8 h'), (8.5, '8+ h')], r.sleepHours,
            (o) => RecoveryProfile(sleepHours: o, stress: r.stress, recovery: r.recovery)),
        row<int>('Estrés fuera del gimnasio', const [(1, 'Muy bajo'), (2, 'Bajo'), (3, 'Normal'), (4, 'Alto'), (5, 'Muy alto')],
            r.stress, (o) => RecoveryProfile(sleepHours: r.sleepHours, stress: o, recovery: r.recovery)),
        row<int>('Recuperación entre sesiones', const [(1, 'Muy lenta'), (2, 'Lenta'), (3, 'Normal'), (4, 'Rápida'), (5, 'Muy rápida')],
            r.recovery, (o) => RecoveryProfile(sleepHours: r.sleepHours, stress: r.stress, recovery: o)),
      ]),
    );
  }
}
