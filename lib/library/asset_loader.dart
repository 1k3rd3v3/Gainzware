import 'package:flutter/services.dart';

import 'exercise_library.dart';
import 'split.dart';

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

const splitsAssetDir = 'assets/splits/';

/// Carga las divisiones empaquetadas y las valida contra la biblioteca.
Future<SplitCatalog> loadSplitCatalog(ExerciseLibrary library, [AssetBundle? bundle]) async {
  final assets = bundle ?? rootBundle;
  final manifest = await AssetManifest.loadFromAssetBundle(assets);
  final paths = manifest
      .listAssets()
      .where((p) => p.startsWith(splitsAssetDir) && p.endsWith('.yaml'))
      .toList()
    ..sort();
  return SplitCatalog([
    for (final path in paths)
      TrainingSplit.parseYaml(await assets.loadString(path), source: path),
  ], library);
}
