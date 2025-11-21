import 'package:flutter/material.dart';
import 'medication_controller.dart';
import 'medication_model.dart';


class AddMedicationPage extends StatefulWidget {
  @override
  _AddMedicationPageState createState() => _AddMedicationPageState();
}

class _AddMedicationPageState extends State<AddMedicationPage> {
  final nameCtrl = TextEditingController();
  final dosageCtrl = TextEditingController();
  final stockCtrl = TextEditingController();
  final refillCtrl = TextEditingController();

  String? category = "General";
  String? photoPath;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Add Medication")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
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
              onChanged: (value) => setState(() => category = value),
              decoration: InputDecoration(labelText: "Category"),
            ),
            TextField(
              controller: stockCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Stock Quantity"),
            ),
            TextField(
              controller: refillCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Refill Alert Threshold"),
            ),
            const SizedBox(height: 20),

            // Photo Upload (Simplified)
            ElevatedButton(
              onPressed: () {
                // TODO: Implement image picker
              },
              child: Text("Upload Medication Photo"),
            ),

            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Save medication
              },
              child: Text("Save Medication"),
            ),
          ],
        ),
      ),
    );
  }
}
