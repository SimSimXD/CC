import 'package:flutter/material.dart';
import 'medicationModel.dart';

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
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E96B2),
        title: Text(widget.med.name),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Medication Details Card
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    buildDetailRow("Dosage", widget.med.dosage),
                    const Divider(),
                    buildDetailRow("Category", widget.med.category),
                    const Divider(),
                    buildDetailRow("Stock", widget.med.stock.toString()),
                    const Divider(),
                    buildDetailRow(
                        "Refill Threshold", widget.med.refillThreshold.toString()),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Record Intake Button
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  widget.controller.addIntakeHistory(widget.med.id);
                });
              },
              icon: const Icon(Icons.add),
              label: const Text("Record Intake"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E96B2),
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),

            // Intake History
            const Text(
              "Intake History",
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 10),
            widget.med.intakeHistory.isEmpty
                ? const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  "No intake recorded yet",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
                : ListView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: widget.med.intakeHistory.length,
              itemBuilder: (context, index) {
                final t = widget.med.intakeHistory[index];
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  elevation: 2,
                  child: ListTile(
                    leading: const Icon(Icons.history,
                        color: Color(0xFF2E96B2)),
                    title: Text(
                        "${t.day}/${t.month}/${t.year} ${t.hour}:${t.minute.toString().padLeft(2, '0')}"),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildDetailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(
            "$title: ",
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}
