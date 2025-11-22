import 'package:flutter/material.dart';

// -------------------------------
// MODEL
// -------------------------------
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

// -------------------------------
// CONTROLLER (In Memory Only)
// -------------------------------
class MedicationController {
  List<Medication> medications = [
    // Hardcoded samples so UI looks alive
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

  List<Medication> search(String q) {
    if (q.isEmpty) return medications;
    return medications
        .where((m) => m.name.toLowerCase().contains(q.toLowerCase()))
        .toList();
  }
}

// -------------------------------
// MAIN APP
// -------------------------------
void main() {
  runApp(MaterialApp(home: MedicationHomePage()));
}

// -------------------------------
// HOME PAGE
// -------------------------------
class MedicationHomePage extends StatefulWidget {
  @override
  State<MedicationHomePage> createState() => _MedicationHomePageState();
}

class _MedicationHomePageState extends State<MedicationHomePage> {
  final MedicationController controller = MedicationController();
  String searchQuery = "";

  @override
  Widget build(BuildContext context) {
    final meds = controller.search(searchQuery);

    return Scaffold(
      appBar: AppBar(title: Text("Medication Manager")),
      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.add),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddMedicationPage(controller: controller),
            ),
          );
          setState(() {});
        },
      ),
      body: Column(
        children: [
          // SEARCH BAR
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              decoration: InputDecoration(
                labelText: "Search Medication",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => searchQuery = v),
            ),
          ),

          // MEDICATION LIST
          Expanded(
            child: ListView.builder(
              itemCount: meds.length,
              itemBuilder: (context, index) {
                final med = meds[index];
                final lowStock =
                    med.stock <= med.refillThreshold;

                return Card(
                  color: lowStock ? Colors.red[100] : null,
                  child: ListTile(
                    title: Text(med.name),
                    subtitle: Text("${med.dosage} • Stock: ${med.stock}"),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              MedicationDetailPage(controller: controller, med: med),
                        ),
                      ).then((_) => setState(() {}));
                    },
                    trailing: IconButton(
                      icon: Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        setState(() => controller.deleteMedication(med.id));
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------
// ADD MEDICATION PAGE
// -------------------------------
class AddMedicationPage extends StatefulWidget {
  final MedicationController controller;

  AddMedicationPage({required this.controller});

  @override
  State<AddMedicationPage> createState() => _AddMedicationPageState();
}

class _AddMedicationPageState extends State<AddMedicationPage> {
  final nameCtrl = TextEditingController();
  final dosageCtrl = TextEditingController();
  final stockCtrl = TextEditingController();
  final refillCtrl = TextEditingController();

  String category = "General";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Add Medication")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(labelText: "Medication Name"),
            ),
            TextField(
              controller: dosageCtrl,
              decoration: InputDecoration(labelText: "Dosage"),
            ),
            DropdownButtonFormField(
              value: category,
              items: ["General", "Diabetes", "Heart", "Supplements"]
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => category = v!),
              decoration: InputDecoration(labelText: "Category"),
            ),
            TextField(
              controller: stockCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Stock"),
            ),
            TextField(
              controller: refillCtrl,
              keyboardType: TextInputType.number,
              decoration:
              InputDecoration(labelText: "Refill Alert Threshold"),
            ),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                widget.controller.addMedication(
                  Medication(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameCtrl.text,
                    dosage: dosageCtrl.text,
                    category: category,
                    stock: int.tryParse(stockCtrl.text) ?? 0,
                    refillThreshold: int.tryParse(refillCtrl.text) ?? 0,
                    intakeHistory: [],
                  ),
                );
                Navigator.pop(context);
              },
              child: Text("Save"),
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------
// MEDICATION DETAIL PAGE
// -------------------------------
class MedicationDetailPage extends StatefulWidget {
  final MedicationController controller;
  final Medication med;

  MedicationDetailPage({required this.controller, required this.med});

  @override
  State<MedicationDetailPage> createState() => _MedicationDetailPageState();
}

class _MedicationDetailPageState extends State<MedicationDetailPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.med.name)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Dosage: ${widget.med.dosage}", style: TextStyle(fontSize: 18)),
            Text("Category: ${widget.med.category}", style: TextStyle(fontSize: 18)),
            Text("Stock: ${widget.med.stock}", style: TextStyle(fontSize: 18)),
            Text("Refill Threshold: ${widget.med.refillThreshold}",
                style: TextStyle(fontSize: 18)),
            SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                setState(() {
                  widget.controller.addIntakeHistory(widget.med.id);
                });
              },
              child: Text("Record Intake"),
            ),

            SizedBox(height: 20),
            Text("Intake History:", style: TextStyle(fontSize: 18)),

            Expanded(
              child: ListView(
                children: widget.med.intakeHistory
                    .map((t) => ListTile(
                  title: Text(t.toString()),
                ))
                    .toList(),
              ),
            )
          ],
        ),
      ),
    );
  }
}
