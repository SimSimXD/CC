// medication_database.dart
import 'dart:convert';

class DosageOption {
  final String strength;
  final String form;
  final String unit;

  DosageOption({
    required this.strength,
    required this.form,
    required this.unit,
  });

  factory DosageOption.fromMap(Map<String, dynamic> map) {
    return DosageOption(
      strength: map['strength'] ?? '',
      form: map['form'] ?? 'Tablet',
      unit: map['unit'] ?? 'mg',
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
    final dosageOptionsList = (map['dosageOptions'] as List<dynamic>? ?? [])
        .map((e) => DosageOption.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    return MedicationDatabaseEntry(
      name: map['name'] ?? '',
      genericName: map['genericName'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? 'Other',
      dosageOptions: dosageOptionsList,
      defaultDosage: DosageOption.fromMap(
        Map<String, dynamic>.from(map['defaultDosage'] ?? {}),
      ),
      frequencyOptions: List<String>.from(map['frequencyOptions'] ?? ['Once daily']),
      commonDosage: map['commonDosage'] ?? '',
      numericStrength: map['numericStrength'] != null
          ? (map['numericStrength'] is int
          ? (map['numericStrength'] as int).toDouble()
          : map['numericStrength'] as double?)
          : null,
      strengthUnit: map['strengthUnit'] ?? 'mg',
      source: map['source'] ?? 'database',
      requiresMeal: map['requiresMeal'] ?? false,
    );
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