import 'package:cloud_firestore/cloud_firestore.dart';

class Medication {
  String id;
  String name;
  int dosageQuantity;
  String dosageUnit;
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
  String? imagePath;


  Medication({
    required this.id,
    required this.name,
    required this.dosageQuantity,
    required this.dosageUnit,
    required this.frequency,
    required this.mealTiming,
    required this.duration,
    required this.stock,
    required this.refillThreshold,
    required this.categories,
    required this.intakeHistory,
    this.description,
    this.icon,
    this.color,
    this.imagePath,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'dosageQuantity': dosageQuantity,
      'dosageUnit': dosageUnit,
      'frequency': frequency,
      'mealTiming': mealTiming,
      'duration': duration,
      'stock': stock,
      'refillThreshold': refillThreshold,
      'categories': categories,
      'intakeHistory': intakeHistory.map((e) => Timestamp.fromDate(e)).toList(),
      'description': description,
      'icon': icon,
      'color': color,
      'imagePath': imagePath,
    };
  }

  // Create Medication from Firestore Map
  factory Medication.fromMap(Map<String, dynamic> map, String id) {
    return Medication(
      id: id,
      name: map['name'] ?? '',
      dosageQuantity: map['dosageQuantity'] ?? 0,
      dosageUnit: map['dosageUnit'] ?? '',
      frequency: map['frequency'] ?? '',
      mealTiming: map['mealTiming'] ?? '',
      duration: Map<String, dynamic>.from(map['duration'] ?? {'value': 0, 'type': 'Ongoing'}),
      stock: map['stock'] ?? 0,
      refillThreshold: map['refillThreshold'] ?? 0,
      categories: List<String>.from(map['categories'] ?? []),
      intakeHistory: (map['intakeHistory'] as List<dynamic>? ?? [])
          .map((ts) => ts is Timestamp ? ts.toDate() : DateTime.parse(ts))
          .toList(),
      description: map['description'],
      icon: map['icon'],
      color: map['color'],
      imagePath: map['imagePath'],
    );
  }
}

