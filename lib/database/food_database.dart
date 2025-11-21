import 'package:flutter/services.dart' show rootBundle;

/// Simple CSV loader for option A (CSV -> in-memory Map)
class FoodDatabase {
  // Map keys: lowercase food name -> nutrition map
  // nutrition map: { "calories": int, "protein": double, "carbs": double, "fat": double }
  static Map<String, Map<String, dynamic>> foods = {};

  /// Load CSV from assets & convert into Map
  /// CSV expected columns: food_name,calories,protein,carbs,fat
  static Future<void> loadCSV({String assetPath = "assets/data/foods.csv"}) async {
    final raw = await rootBundle.loadString(assetPath);

    List<String> lines = raw.split("\n");
    foods.clear(); // reset before loading

    for (int i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      // Basic CSV split (no support for quoted commas). Keep fields simple.
      final values = line.split(",");

      if (values.length < 5) continue;

      String name = values[0].trim().toLowerCase();

      foods[name] = {
        "calories": int.tryParse(values[1]) ?? 0,
        "protein": double.tryParse(values[2]) ?? 0,
        "carbs": double.tryParse(values[3]) ?? 0,
        "fat": double.tryParse(values[4]) ?? 0,
      };
    }
  }
}
