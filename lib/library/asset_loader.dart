import 'package:flutter/services.dart';

import 'exercise_library.dart';

const exercisesAssetDir = 'assets/exercises/';

/// Carga todas las fichas empaquetadas en la app.
Future<ExerciseLibrary> loadExerciseLibrary([AssetBundle? bundle]) async {
  final assets = bundle ?? rootBundle;
  final manifest = await AssetManifest.loadFromAssetBundle(assets);
  final paths = manifest
      .listAssets()
      .where((p) => p.startsWith(exercisesAssetDir) && p.endsWith('.yaml'));
  return ExerciseLibrary([
    for (final path in paths)
      ExerciseLibrary.parseYaml(await assets.loadString(path), source: path),
  ]);
}
