class Medication {
  String id;
  String name;
  String dosage;
  int stock;
  int refillThreshold;
  String category;
  List<DateTime> intakeHistory;

  Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.stock,
    required this.refillThreshold,
    required this.category,
    required this.intakeHistory,
  });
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
    ),
    Medication(
      id: "2",
      name: "Metformin",
      dosage: "250mg",
      stock: 12,
      refillThreshold: 4,
      category: "Diabetes",
      intakeHistory: [],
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
}
