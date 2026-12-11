import '../../engine/engine.dart';

/// Siete grupos para gráficas compactas (las 13 categorías del motor no
/// caben en una tarjeta pequeña). Solo agrupa para mostrar; el motor sigue
/// contando por músculo.
enum MuscleGroup {
  chest('Pecho', {Muscle.chest}),
  back('Espalda', {Muscle.lats, Muscle.upperBack}),
  shoulders('Hombros', {Muscle.frontDelts, Muscle.sideDelts, Muscle.rearDelts}),
  arms('Brazos', {Muscle.biceps, Muscle.triceps}),
  quads('Cuádriceps', {Muscle.quads}),
  posterior('Posterior', {Muscle.hamstrings, Muscle.glutes}),
  core('Core y gemelo', {Muscle.abs, Muscle.calves});

  const MuscleGroup(this.label, this.muscles);
  final String label;
  final Set<Muscle> muscles;

  /// Media de series por músculo del grupo (para comparar con 10–20).
  double averageSets(Map<Muscle, double> volume) =>
      muscles.fold(0.0, (a, m) => a + (volume[m] ?? 0)) / muscles.length;
}

/// Series duras de esta semana por músculo.
Map<Muscle, double> weeklyVolume({
  required Iterable<WorkSet> history,
  required Map<String, ExerciseProfile> exercises,
  required DateTime monday,
}) =>
    hardSetsPerMuscle(
      sets: [for (final w in history) if (exercises.containsKey(w.exerciseId)) w],
      exercises: exercises,
      from: monday,
      to: DateTime(monday.year, monday.month, monday.day + 7),
    );
