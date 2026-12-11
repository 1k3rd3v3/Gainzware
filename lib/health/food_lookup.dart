/// Búsqueda de alimentos por código de barras en Open Food Facts (ADR 0008).
///
/// Privacidad: solo se envía el número del código de barras. Ni tu nombre ni
/// tus datos salen del teléfono. El User-Agent identifica a la app como pide
/// Open Food Facts, sin datos de contacto personales.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Un producto con sus valores por 100 g.
class FoodProduct {
  const FoodProduct({
    required this.barcode,
    required this.name,
    required this.kcalPer100g,
    required this.proteinPer100g,
    this.servingG,
  });

  final String barcode;
  final String name;
  final double kcalPer100g;
  final double proteinPer100g;

  /// Ración sugerida por el fabricante, si la declara.
  final double? servingG;

  double kcalFor(double grams) => kcalPer100g * grams / 100;
  double proteinFor(double grams) => proteinPer100g * grams / 100;
}

/// Lo que la app necesita para buscar un código. Es una interfaz para poder
/// probar la pantalla sin internet (la "D" de SOLID).
abstract interface class FoodLookup {
  /// El producto, o null si no existe o no trae calorías.
  Future<FoodProduct?> byBarcode(String barcode);
}

class OpenFoodFactsLookup implements FoodLookup {
  OpenFoodFactsLookup({HttpClient? client}) : _client = client ?? HttpClient();

  final HttpClient _client;
  static const _timeout = Duration(seconds: 8);

  @override
  Future<FoodProduct?> byBarcode(String barcode) async {
    if (!RegExp(r'^\d{6,14}$').hasMatch(barcode)) return null;
    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/product/$barcode.json',
      {'fields': 'product_name,product_name_es,nutriments,serving_quantity'},
    );
    final request = await _client.getUrl(uri).timeout(_timeout);
    request.headers.set(HttpHeaders.userAgentHeader, 'Gainzware/1.0 (app personal de entrenamiento)');
    final response = await request.close().timeout(_timeout);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw HttpException('Open Food Facts respondió ${response.statusCode}', uri: uri);
    }
    final body = await response.transform(utf8.decoder).join().timeout(_timeout);
    return parseOpenFoodFacts(jsonDecode(body), barcode);
  }
}

/// Convierte la respuesta de Open Food Facts. Pura, para probarla sin red.
FoodProduct? parseOpenFoodFacts(Object? json, String barcode) {
  if (json is! Map || json['status'] != 1) return null;
  final product = json['product'];
  if (product is! Map) return null;
  final n = product['nutriments'];
  if (n is! Map) return null;
  double? number(Object? v) => switch (v) {
        num x => x.toDouble(),
        String x => double.tryParse(x.replaceAll(',', '.')),
        _ => null,
      };
  // Algunos productos solo traen kJ: 1 kcal = 4,184 kJ.
  final kcal = number(n['energy-kcal_100g']) ?? number(n['energy_100g']).let((kj) => kj / 4.184);
  if (kcal == null || kcal < 0 || kcal > 1000) return null;
  final name = [product['product_name_es'], product['product_name']]
      .whereType<String>()
      .map((s) => s.trim())
      .firstWhere((s) => s.isNotEmpty, orElse: () => 'Producto $barcode');
  final serving = number(product['serving_quantity']);
  return FoodProduct(
    barcode: barcode,
    name: name,
    kcalPer100g: kcal,
    proteinPer100g: (number(n['proteins_100g']) ?? 0).clamp(0, 100).toDouble(),
    servingG: serving != null && serving > 0 ? serving : null,
  );
}

extension on double? {
  double? let(double Function(double) f) => this == null ? null : f(this!);
}
