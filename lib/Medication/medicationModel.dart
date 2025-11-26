import 'package:cloud_firestore/cloud_firestore.dart';

class Medication {
  String id;
  String name;
  String dosage;
  int stock;
  int refillThreshold;
  String category;
  List<DateTime> intakeHistory;
  String? description;
  int? icon;
  int? color;
  String? imagePath;
  String? remainingDose;
  String? refillAlertThreshold;

  Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.stock,
    required this.refillThreshold,
    required this.category,
    required this.intakeHistory,
    this.description,
    this.icon,
    this.color,
    this.imagePath,
    this.remainingDose,
    this.refillAlertThreshold,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'dosage': dosage,
      'stock': stock,
      'refillThreshold': refillThreshold,
      'category': category,
      'intakeHistory': intakeHistory.map((e) => e.toIso8601String()).toList(),
      'description': description,
      'icon': icon,
      'color': color,
      'imagePath': imagePath,
      'remainingDose': remainingDose,
      'refillAlertThreshold': refillAlertThreshold,
    };
  }

  factory Medication.fromMap(Map<String, dynamic> map, String id) {
    return Medication(
      id: id,
      name: map['name'] ?? '',
      dosage: map['dosage'] ?? '',
      category: map['category'],
      stock: map['stock'] ?? 0,
      refillThreshold: map['refillThreshold'] ?? 0,
      intakeHistory: (map['intakeHistory'] as List<dynamic>?)
          ?.map((ts) => ts is Timestamp ? ts.toDate() : DateTime.parse(ts))
          .toList() ??
          [],
      remainingDose: map['remainingDose'],
      refillAlertThreshold: map['refillAlertThreshold'],
    );
  }
}


class MedicationController {
  List<Medication> medications = [
    Medication(
      id: "1",
      name: "Paracetamol",
      dosage: "500mg",
      stock: 3,
      refillThreshold: 5,
      category: "General",
      intakeHistory: [],
      description: "Pain reliever",
      imagePath: "",
    ),
    Medication(
      id: "2",
      name: "Metformin",
      dosage: "250mg",
      stock: 12,
      refillThreshold: 4,
      category: "Diabetes",
      intakeHistory: [],
      description: "For blood sugar control",
      imagePath: "",
    ),
  ];

  void addMedication(Medication med) => medications.add(med);

  void deleteMedication(String id) =>
      medications.removeWhere((m) => m.id == id);

  void addIntakeHistory(String id) {
    final med = medications.firstWhere((m) => m.id == id);
    med.intakeHistory.add(DateTime.now());
  }

  List<Medication> search(String query) {
    if (query.isEmpty) return medications;
    return medications
        .where((m) => m.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  List<String> getCategories() {
    final categoriesSet = <String>{};
    for (var med in medications) {
      categoriesSet.add(med.category.isNotEmpty ? med.category : "Uncategorized");
    }
    return categoriesSet.toList();
  }

  List<Medication> filterByCategory(String category) {
    if (category == "All") return medications;
    return medications.where((m) => m.category == category).toList();
  }

  /// Helper to update refill info
  void updateRefillInfo(String id, String remainingDose, String refillAlert) {
    final med = medications.firstWhere((m) => m.id == id);
    med.remainingDose = remainingDose;
    med.refillAlertThreshold = refillAlert;
  }
}
