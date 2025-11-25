import 'package:flutter/material.dart';

class HydrationTrackerPage extends StatefulWidget {
  const HydrationTrackerPage({super.key});

  @override
  State<HydrationTrackerPage> createState() => _HydrationTrackerPageState();
}

class _HydrationTrackerPageState extends State<HydrationTrackerPage> {
  int dailyGoal = 2000; // ml
  int currentIntake = 0;

  final TextEditingController _waterInputController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    double progress = currentIntake / dailyGoal;
    if (progress > 1) progress = 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Hydration Tracker"),
        backgroundColor: Colors.blueAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),

            // Water bottle progress circle
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 180,
                  height: 180,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 12,
                    backgroundColor: Colors.grey.shade300,
                    color: Colors.blue,
                  ),
                ),
                Column(
                  children: [
                    Text(
                      "$currentIntake ml",
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      "of $dailyGoal ml",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                )
              ],
            ),

            const SizedBox(height: 40),

            // Add water input
            TextField(
              controller: _waterInputController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Add Water (ml)",
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.water_drop, color: Colors.blue),
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                int added = int.tryParse(_waterInputController.text) ?? 0;
                if (added > 0) {
                  setState(() {
                    currentIntake += added;
                  });
                  _waterInputController.clear();
                }
              },
              style: ElevatedButton.styleFrom(
                padding:
                const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
                backgroundColor: Colors.blueAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(
                "Add Water",
                style: TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),

            const SizedBox(height: 40),

            // Quick Add buttons
            Wrap(
              spacing: 15,
              runSpacing: 15,
              children: [
                _quickAddButton(250),
                _quickAddButton(350),
                _quickAddButton(500),
                _quickAddButton(750),
              ],
            ),

            const SizedBox(height: 40),

            // Reset button
            TextButton(
              onPressed: () {
                setState(() {
                  currentIntake = 0;
                });
              },
              child: const Text(
                "Reset Today",
                style: TextStyle(
                    color: Colors.red, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickAddButton(int amount) {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          currentIntake += amount;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.lightBlue.shade300,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(
        "+${amount}ml",
        style: const TextStyle(fontSize: 16, color: Colors.white),
      ),
    );
  }
}
