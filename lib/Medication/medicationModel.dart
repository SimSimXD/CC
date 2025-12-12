// medicationModel.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../database/medication_database.dart';

class Medication {
  String id;
  String name;
  String? genericName;
  double dosageQuantity;
  String dosageUnit;
  String dosageForm;
  String? dosageStrength; // Add this field
  String frequency;
  String mealTiming;
  Map<String, dynamic> duration;
  int stock;
  int refillThreshold;
  List<String> categories;
  List<DateTime> intakeHistory;
  String? description;
  int? icon;
  int? color;
  String imagePath;

  // New fields for enhanced database
  String? medicationDatabaseId;
  List<String>? availableDosages;
  List<String>? availableForms;
  Map<String, dynamic>? databaseEntry;
  String? dataSource;
  bool? requiresMeal;

  Medication({
    required this.id,
    required this.name,
    this.genericName,
    required this.dosageQuantity,
    required this.dosageUnit,
    required this.dosageForm,
    this.dosageStrength, // Add to constructor
    required this.frequency,
    required this.mealTiming,
    required this.duration,
    required this.stock,
    required this.refillThreshold,
    required this.categories,
    required this.intakeHistory,
    required this.description,
    this.icon,
    this.color,
    required this.imagePath,
    this.medicationDatabaseId,
    this.availableDosages,
    this.availableForms,
    this.databaseEntry,
    this.dataSource,
    this.requiresMeal,
  });

  // Add a factory constructor from MedicationDatabaseEntry
  factory Medication.fromDatabaseEntry(
      MedicationDatabaseEntry entry, {
        String? id,
      }) {
    final defaultDosage = entry.defaultDosage;
    final numericStrength = entry.numericStrength;

    return Medication(
      id: id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: entry.name,
      genericName: entry.genericName,
      dosageQuantity: numericStrength ?? 1.0,
      dosageUnit: entry.strengthUnit,
      dosageForm: defaultDosage.form,
      dosageStrength: entry.numericStrength?.toString() ?? '', // Add this
      frequency: entry.frequencyOptions.isNotEmpty
          ? entry.frequencyOptions.first
          : 'Once daily',
      mealTiming: entry.requiresMeal ? 'After meal' : 'Any time',
      duration: {'value': 0, 'type': 'Ongoing'},
      stock: 0,
      refillThreshold: 10,
      categories: [entry.category],
      intakeHistory: [],
      description: entry.commonDosage,
      icon: null,
      color: null,
      imagePath: '',
      medicationDatabaseId: entry.name,
      availableDosages: entry.dosageOptions.map((opt) => opt.strength).toList(),
      availableForms: entry.dosageOptions.map((opt) => opt.form).toSet().toList(),
      databaseEntry: entry.toMap(),
      dataSource: entry.source,
      requiresMeal: entry.requiresMeal,
    );
  }

  // Convert to Map for Firebase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'genericName': genericName,
      'dosageQuantity': dosageQuantity,
      'dosageUnit': dosageUnit,
      'dosageForm': dosageForm,
      'dosageStrength': dosageStrength, // Add to map
      'frequency': frequency,
      'mealTiming': mealTiming,
      'duration': duration,
      'stock': stock,
      'refillThreshold': refillThreshold,
      'categories': categories,
      'intakeHistory': intakeHistory.map((dt) => Timestamp.fromDate(dt)).toList(),
      'description': description,
      'icon': icon,
      'color': color,
      'imagePath': imagePath,
      'medicationDatabaseId': medicationDatabaseId,
      'availableDosages': availableDosages,
      'availableForms': availableForms,
      'databaseEntry': databaseEntry,
      'dataSource': dataSource,
      'requiresMeal': requiresMeal,
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
    };
  }

  // Factory constructor from Map (from Firebase)
  factory Medication.fromMap(Map<String, dynamic> map, String id) {
    // Helper function to safely convert to int
    int safeToInt(dynamic value, [int defaultValue = 0]) {
      if (value == null) return defaultValue;
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) return int.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    // Helper function to safely convert to double
    double safeToDouble(dynamic value, [double defaultValue = 0.0]) {
      if (value == null) return defaultValue;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    // Helper function to safely convert to bool
    bool? safeToBool(dynamic value) {
      if (value == null) return null;
      if (value is bool) return value;
      if (value is String) return value.toLowerCase() == 'true';
      if (value is int) return value == 1;
      return null;
    }

    // Handle intakeHistory conversion
    List<DateTime> intakeHistory = [];
    if (map['intakeHistory'] != null && map['intakeHistory'] is List) {
      final timestamps = map['intakeHistory'] as List<dynamic>;
      intakeHistory = timestamps.map((ts) {
        if (ts is Timestamp) {
          return ts.toDate();
        } else if (ts is Map<String, dynamic> && ts['_seconds'] != null) {
          return DateTime.fromMillisecondsSinceEpoch(ts['_seconds'] * 1000);
        }
        return DateTime.now();
      }).toList();
    }

    // Safely parse duration - ensure value is int (matching your declaration)
    Map<String, dynamic> duration;
    try {
      duration = Map<String, dynamic>.from(map['duration'] ?? {'value': 0, 'type': 'Ongoing'});
      // Ensure value is int since you declared duration value as int in your front-end
      if (duration['value'] != null) {
        duration['value'] = safeToInt(duration['value'], 0);
      }
    } catch (e) {
      duration = {'value': 0, 'type': 'Ongoing'};
    }

    // Safely parse categories
    List<String> categories;
    try {
      categories = List<String>.from(map['categories'] ?? []);
    } catch (e) {
      categories = [];
    }

    // Safely parse availableDosages
    List<String>? availableDosages;
    try {
      availableDosages = map['availableDosages'] != null && map['availableDosages'] is List
          ? List<String>.from(map['availableDosages'])
          : null;
    } catch (e) {
      availableDosages = null;
    }

    // Safely parse availableForms
    List<String>? availableForms;
    try {
      availableForms = map['availableForms'] != null && map['availableForms'] is List
          ? List<String>.from(map['availableForms'])
          : null;
    } catch (e) {
      availableForms = null;
    }

    // Parse icon and color as int
    int? parseIcon(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      if (value is String) return int.tryParse(value);
      if (value is double) return value.toInt();
      return null;
    }

    int? parseColor(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      if (value is String) return int.tryParse(value);
      if (value is double) return value.toInt();
      return null;
    }

    return Medication(
      id: id,
      name: map['name']?.toString() ?? '',
      genericName: map['genericName']?.toString(),
      dosageQuantity: safeToDouble(map['dosageQuantity'], 1.0),
      dosageUnit: map['dosageUnit']?.toString() ?? 'mg',
      dosageForm: map['dosageForm']?.toString() ?? 'Tablet',
      dosageStrength: map['dosageStrength']?.toString(), // Load from map
      frequency: map['frequency']?.toString() ?? 'Once daily',
      mealTiming: map['mealTiming']?.toString() ?? 'After meal',
      duration: duration,
      stock: safeToInt(map['stock'], 0),  // Use safeToInt for int type
      refillThreshold: safeToInt(map['refillThreshold'], 10), // Use safeToInt for int type
      categories: categories,
      intakeHistory: intakeHistory,
      description: map['description']?.toString(),
      icon: parseIcon(map['icon']),
      color: parseColor(map['color']),
      imagePath: map['imagePath']?.toString() ?? '',
      medicationDatabaseId: map['medicationDatabaseId']?.toString(),
      availableDosages: availableDosages,
      availableForms: availableForms,
      databaseEntry: map['databaseEntry'] != null && map['databaseEntry'] is Map
          ? Map<String, dynamic>.from(map['databaseEntry'])
          : null,
      dataSource: map['dataSource']?.toString(),
      requiresMeal: safeToBool(map['requiresMeal']),
    );
  }

  // Add the copyWith method
  Medication copyWith({
    String? id,
    String? name,
    String? genericName,
    double? dosageQuantity,
    String? dosageUnit,
    String? dosageForm,
    String? dosageStrength, // Add this
    String? frequency,
    String? mealTiming,
    Map<String, dynamic>? duration,
    int? stock,
    int? refillThreshold,
    List<String>? categories,
    List<DateTime>? intakeHistory,
    String? description,
    int? icon,
    int? color,
    String? imagePath,
    String? medicationDatabaseId,
    List<String>? availableDosages,
    List<String>? availableForms,
    Map<String, dynamic>? databaseEntry,
    String? dataSource,
    bool? requiresMeal,
  }) {
    return Medication(
      id: id ?? this.id,
      name: name ?? this.name,
      genericName: genericName ?? this.genericName,
      dosageQuantity: dosageQuantity ?? this.dosageQuantity,
      dosageUnit: dosageUnit ?? this.dosageUnit,
      dosageForm: dosageForm ?? this.dosageForm,
      dosageStrength: dosageStrength ?? this.dosageStrength, // Add this
      frequency: frequency ?? this.frequency,
      mealTiming: mealTiming ?? this.mealTiming,
      duration: duration ?? this.duration,
      stock: stock ?? this.stock,
      refillThreshold: refillThreshold ?? this.refillThreshold,
      categories: categories ?? this.categories,
      intakeHistory: intakeHistory ?? this.intakeHistory,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      imagePath: imagePath ?? this.imagePath,
      medicationDatabaseId: medicationDatabaseId ?? this.medicationDatabaseId,
      availableDosages: availableDosages ?? this.availableDosages,
      availableForms: availableForms ?? this.availableForms,
      databaseEntry: databaseEntry ?? this.databaseEntry,
      dataSource: dataSource ?? this.dataSource,
      requiresMeal: requiresMeal ?? this.requiresMeal,
    );
  }
}