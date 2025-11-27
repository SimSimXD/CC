import 'package:flutter/material.dart';
import '../medicationModel.dart';
import 'addDescription.dart';

class MedDosagePage extends StatefulWidget {
  final Medication medication;

  const MedDosagePage({super.key, required this.medication});

  @override
  State<MedDosagePage> createState() => _MedDosagePageState();
}

class _MedDosagePageState extends State<MedDosagePage> {
  final TextEditingController quantityCtrl = TextEditingController();
  final TextEditingController descriptionCtrl = TextEditingController();

  final List<String> frequencies = [
    'Once daily',
    'Twice a day',
    '3 times a day',
    '4 times a day',
    'Every 4 hours',
    'Every 6 hours',
    'Every 8 hours',
    'Every 12 hours',
    'Weekly',
    'As needed',
  ];

  final List<String> units = [
    'tablet(s)',
    'capsule(s)',
    'ml',
    'mg',
    'drops',
    'puff(s)',
    'spray(s)',
  ];

  final List<String> mealTimings = [
    'Before meal',
    'After meal',
    'With meal',
    'On empty stomach',
    'Before bedtime',
    'Anytime',
  ];

  final List<String> durations = [
    '1 week',
    '2 weeks',
    '3 weeks',
    '1 month',
    '2 months',
    '3 months',
    '6 months',
    'Ongoing',
    'As prescribed',
  ];

  late String selectedFrequency;
  late String selectedUnit;
  late String selectedMealTiming;
  late String selectedDuration;

  @override
  void initState() {
    super.initState();
    selectedFrequency = frequencies.first;
    selectedUnit = units.first;
    selectedMealTiming = mealTimings.first;
    selectedDuration = durations.first;
  }

  void saveToMedication() {
    widget.medication.dosageQuantity = int.tryParse(quantityCtrl.text) ?? 0;
    widget.medication.dosageUnit = selectedUnit;          // e.g., tablet(s)
    widget.medication.frequency = selectedFrequency;      // e.g., Twice a day
    widget.medication.mealTiming = selectedMealTiming;    // e.g., After meal

    // Store duration as a map: {type: "weeks", value: 2}
    final durationParts = selectedDuration.split(' '); // e.g., "2 weeks"
    if (durationParts.length == 2) {
      widget.medication.duration = {
        'value': int.tryParse(durationParts[0]) ?? 0,
        'type': durationParts[1],  // weeks, months, etc.
      };
    } else {
      widget.medication.duration = {
        'value': 0,
        'type': selectedDuration, // For "Ongoing" or "As prescribed"
      };
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2E96B2),
      body: Stack(
        children: [
          // Blue header background
          Container(
            height: 250,
            width: double.infinity,
            color: const Color(0xFF2E96B2),
          ),
          Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.arrow_back_ios_new,
                                color: Color(0xFF2E96B2),
                                size: 28,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            widget.medication.name,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(flex: 2),
                        ],
                      ),
                      const SizedBox(height: 35),
                      const Text(
                        "Medication Details",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // White main container
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                  child: Container(
                    color: Colors.white,
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 30,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ---- Dosage ----
                                _buildSectionTitle("Dosage"),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: _buildTextField(
                                        controller: quantityCtrl,
                                        hint: "How many?",
                                        keyboardType: TextInputType.number,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 3,
                                      child: _buildDropdown(
                                        value: selectedUnit,
                                        items: units,
                                        onChanged: (value) => setState(
                                          () => selectedUnit = value!,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 25),

                                // ---- Frequency ----
                                _buildSectionTitle("Frequency"),
                                const SizedBox(height: 10),
                                _buildDropdown(
                                  value: selectedFrequency,
                                  items: frequencies,
                                  onChanged: (value) => setState(
                                    () => selectedFrequency = value!,
                                  ),
                                ),
                                const SizedBox(height: 25),

                                // ---- Meal Timing ----
                                _buildSectionTitle("When to take"),
                                const SizedBox(height: 10),
                                _buildDropdown(
                                  value: selectedMealTiming,
                                  items: mealTimings,
                                  onChanged: (value) => setState(
                                    () => selectedMealTiming = value!,
                                  ),
                                ),
                                const SizedBox(height: 25),

                                // ---- Duration ----
                                _buildSectionTitle("Duration"),
                                const SizedBox(height: 10),
                                _buildDropdown(
                                  value: selectedDuration,
                                  items: durations,
                                  onChanged: (value) =>
                                      setState(() => selectedDuration = value!),
                                ),
                                const SizedBox(height: 30),
                              ],
                            ),
                          ),
                        ),
                        // ---- Bottom Button ----
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () {
                                  if (quantityCtrl.text.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Please enter dosage quantity'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                    return;
                                  }

                                  // Save dosage info to medication object
                                  saveToMedication();

                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => MedDescriptionPage(
                                        medication: widget.medication,  // pass forward
                                      ),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2E96B2),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  "Next",
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(hintText: hint, border: InputBorder.none),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}


