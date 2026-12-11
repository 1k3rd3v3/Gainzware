import '../../app/services.dart';

/// Registra peso y comida desde texto escrito por el usuario. Devuelve un
/// mensaje de error para mostrar, o null si se guardó. Lo usan la pantalla
/// Progreso y el registro rápido (+), así la validación vive en un solo sitio.
class BodyLog {
  const BodyLog(this.services);

  final AppServices services;

  static double? parse(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

  Future<String?> addWeight(String text, {DateTime? at}) async {
    final kg = parse(text);
    if (kg == null || kg < 25 || kg > 300) return 'Escribe tu peso en kg, p. ej. 60,4';
    try {
      // Primero al disco; las pantallas recargan después.
      await services.body.addWeight(kg: kg, measuredAt: at ?? DateTime.now());
      services.changed();
      return null;
    } catch (e) {
      return 'No se guardó: $e';
    }
  }

  Future<String?> addFood({required String label, required String kcal, String protein = '', DateTime? at}) async {
    final k = parse(kcal);
    final p = protein.trim().isEmpty ? 0.0 : parse(protein);
    if (label.trim().isEmpty || k == null) return 'Escribe qué comiste y sus calorías';
    if (p == null) return 'La proteína debe ser un número (g)';
    try {
      await services.body.addIntake(label: label.trim(), kcal: k, proteinG: p, eatenAt: at ?? DateTime.now());
      services.changed();
      return null;
    } catch (e) {
      return 'No se guardó: $e';
    }
  }
}
