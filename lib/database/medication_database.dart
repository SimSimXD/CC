// medication_database.dart
import 'dart:convert';
import 'dart:math';

class DosageOption {
  final String strength;
  final String form;
  final String unit;  // This is 'route' in the service data

  DosageOption({
    required this.strength,
    required this.form,
    required this.unit,
  });

  factory DosageOption.fromMap(Map<String, dynamic> map) {
    // Extract strength
    String strength = map['strength']?.toString() ?? '';

    // Extract form
    String form = map['form']?.toString() ?? 'Tablet';

    // Extract unit - check multiple possible field names
    String unit = '';

    // Try in order of priority
    if (map['unit'] != null) {
      unit = map['unit'].toString();
    } else if (map['route'] != null) {
      unit = map['route'].toString();
    } else if (strength.isNotEmpty) {
      // Try to extract unit from strength string (e.g., "500 mg" -> "mg")
      final match = RegExp(r'\b(mg|g|mcg|IU|ml|mL|%)\b').firstMatch(strength.toLowerCase());
      if (match != null) {
        unit = match.group(0)!;
      }
    }

    // Default if still empty
    if (unit.isEmpty) {
      unit = 'mg';
    }

    return DosageOption(
      strength: strength,
      form: form,
      unit: unit,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'strength': strength,
      'form': form,
      'unit': unit,
    };
  }

  String toJson() => json.encode(toMap());
  factory DosageOption.fromJson(String source) =>
      DosageOption.fromMap(json.decode(source));
}

class MedicationDatabaseEntry {
  final String name;
  final String genericName;
  final String description;
  final String category;
  final List<DosageOption> dosageOptions;
  final DosageOption defaultDosage;
  final List<String> frequencyOptions;
  final String commonDosage;
  final double? numericStrength;
  final String strengthUnit;
  final String source;
  final bool requiresMeal;

  MedicationDatabaseEntry({
    required this.name,
    required this.genericName,
    required this.description,
    required this.category,
    required this.dosageOptions,
    required this.defaultDosage,
    this.frequencyOptions = const ['Once daily'],
    this.commonDosage = '',
    this.numericStrength,
    this.strengthUnit = 'mg',
    this.source = 'database',
    this.requiresMeal = false,
  });

  // Display name (brand + generic if different)
  String get displayName {
    if (genericName.isNotEmpty && genericName != name) {
      return '$name ($genericName)';
    }
    return name;
  }

  factory MedicationDatabaseEntry.fromMap(Map<String, dynamic> map) {
    // Extract name with fallback
    String name = _extractString(map['name']);
    if (name.isEmpty) {
      name = _extractString(map['genericName']);
    }
    if (name.isEmpty) {
      name = 'Unknown Medication';
    }

    // Extract generic name
    String genericName = _extractString(map['genericName']);

    // Extract description
    String description = _extractString(map['description']);

    // Extract category
    String category = _extractString(map['category']);
    if (category.isEmpty) {
      category = 'Other';
    }

    // Parse dosage options
    List<DosageOption> dosageOptions = [];
    try {
      if (map['dosageOptions'] != null) {
        if (map['dosageOptions'] is List) {
          final List<dynamic> rawOptions = map['dosageOptions'] as List<dynamic>;

          for (int i = 0; i < rawOptions.length; i++) {
            try {
              if (rawOptions[i] is Map) {
                final optionMap = Map<String, dynamic>.from(rawOptions[i] as Map);
                dosageOptions.add(DosageOption.fromMap(optionMap));
              }
            } catch (e) {
              // Skip invalid dosage option
            }
          }
        }
      }
    } catch (e) {
      // Error parsing dosage options
    }

    // Ensure we have at least one dosage option
    if (dosageOptions.isEmpty) {
      dosageOptions.add(DosageOption(
        strength: '?',
        form: 'Tablet',
        unit: 'mg',
      ));
    }

    // Parse default dosage
    DosageOption defaultDosage;
    try {
      if (map['defaultDosage'] != null && map['defaultDosage'] is Map) {
        final defaultMap = Map<String, dynamic>.from(map['defaultDosage'] as Map);
        defaultDosage = DosageOption.fromMap(defaultMap);
      } else {
        defaultDosage = dosageOptions.first;
      }
    } catch (e) {
      defaultDosage = dosageOptions.first;
    }

    // Parse frequency options
    List<String> frequencyOptions = ['Once daily'];
    try {
      if (map['frequencyOptions'] != null && map['frequencyOptions'] is List) {
        frequencyOptions = List<String>.from(map['frequencyOptions'] as List);
      }
    } catch (e) {
      // Use default frequency options
    }

    // Extract common dosage
    String commonDosage = _extractString(map['commonDosage']);

    // Extract numeric strength
    double? numericStrength;
    try {
      if (map['numericStrength'] != null) {
        if (map['numericStrength'] is int) {
          numericStrength = (map['numericStrength'] as int).toDouble();
        } else if (map['numericStrength'] is double) {
          numericStrength = map['numericStrength'] as double;
        } else if (map['numericStrength'] is String) {
          numericStrength = double.tryParse(map['numericStrength'] as String);
        }
      }
    } catch (e) {
      // numericStrength remains null
    }

    // Extract strength unit
    String strengthUnit = _extractString(map['strengthUnit']);
    if (strengthUnit.isEmpty && dosageOptions.isNotEmpty) {
      strengthUnit = dosageOptions.first.unit;
    }

    // Extract source
    String source = _extractString(map['source']);
    if (source.isEmpty) {
      source = 'database';
    }

    // Extract requiresMeal
    bool requiresMeal = false;
    try {
      if (map['requiresMeal'] != null) {
        requiresMeal = map['requiresMeal'] is bool
            ? map['requiresMeal'] as bool
            : map['requiresMeal'].toString().toLowerCase() == 'true';
      }
    } catch (e) {
      requiresMeal = false;
    }

    return MedicationDatabaseEntry(
      name: name,
      genericName: genericName,
      description: description,
      category: category,
      dosageOptions: dosageOptions,
      defaultDosage: defaultDosage,
      frequencyOptions: frequencyOptions,
      commonDosage: commonDosage,
      numericStrength: numericStrength,
      strengthUnit: strengthUnit,
      source: source,
      requiresMeal: requiresMeal,
    );
  }

  // Fallback factory method for malformed data
  factory MedicationDatabaseEntry.fromFallback(dynamic data, [String query = '']) {
    String name = 'Unknown Medication';
    String genericName = '';
    String category = 'Other';

    // Try to extract name from various sources
    if (data is Map<String, dynamic>) {
      // It's already a proper map
      return MedicationDatabaseEntry.fromMap(data);
    } else if (data is Map) {
      // It's a Map but not typed as <String, dynamic>
      try {
        final typedMap = Map<String, dynamic>.from(data);
        return MedicationDatabaseEntry.fromMap(typedMap);
      } catch (e) {
        // Continue to fallback logic
      }
    } else if (data is String) {
      // Try to parse as JSON
      try {
        final parsed = json.decode(data);
        if (parsed is Map<String, dynamic>) {
          return MedicationDatabaseEntry.fromMap(parsed);
        }
      } catch (e) {
        // Not JSON, maybe it contains the name
        if (data.isNotEmpty) {
          name = data;
        }
      }
    }

    // Try to extract from toString() representation
    final str = data.toString();
    if (str.contains('name:') || str.contains('genericName:')) {
      // Looks like a toString() of an object
      final nameMatch = RegExp(r'name:\s*([^,}]+)').firstMatch(str);
      if (nameMatch != null) {
        name = nameMatch.group(1)!.trim();
      }

      final genericMatch = RegExp(r'genericName:\s*([^,}]+)').firstMatch(str);
      if (genericMatch != null) {
        genericName = genericMatch.group(1)!.trim();
      }

      final categoryMatch = RegExp(r'category:\s*([^,}]+)').firstMatch(str);
      if (categoryMatch != null) {
        category = categoryMatch.group(1)!.trim();
      }
    } else if (query.isNotEmpty) {
      // Use the search query as the name
      name = query;
    }

    // Create basic entry
    return MedicationDatabaseEntry(
      name: name,
      genericName: genericName.isNotEmpty ? genericName : name,
      description: '',
      category: category,
      dosageOptions: [
        DosageOption(strength: '?', form: 'Tablet', unit: 'mg'),
      ],
      defaultDosage: DosageOption(strength: '?', form: 'Tablet', unit: 'mg'),
      frequencyOptions: ['Once daily'],
      commonDosage: '',
      source: 'fallback',
    );
  }

  // Helper method to safely extract strings
  static String _extractString(dynamic value) {
    if (value == null) return '';

    if (value is String) {
      return value.trim();
    }

    try {
      return value.toString().trim();
    } catch (e) {
      return '';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'genericName': genericName,
      'description': description,
      'category': category,
      'dosageOptions': dosageOptions.map((opt) => opt.toMap()).toList(),
      'defaultDosage': defaultDosage.toMap(),
      'frequencyOptions': frequencyOptions,
      'commonDosage': commonDosage,
      'numericStrength': numericStrength,
      'strengthUnit': strengthUnit,
      'source': source,
      'requiresMeal': requiresMeal,
    };
  }

  String toJson() => json.encode(toMap());

  factory MedicationDatabaseEntry.fromJson(String source) =>
      MedicationDatabaseEntry.fromMap(json.decode(source));
}