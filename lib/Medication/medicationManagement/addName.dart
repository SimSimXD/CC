import 'package:flutter/material.dart';
import 'addForm.dart';

class AddMedicationNamePage extends StatefulWidget {
  const AddMedicationNamePage({super.key});

  @override
  State<AddMedicationNamePage> createState() => _AddMedicationNamePageState();
}

class _AddMedicationNamePageState extends State<AddMedicationNamePage> {
  final TextEditingController searchCtrl = TextEditingController();

  // Hardcoded list of medicines
  final List<String> allMedicines = [
    'Paracetamol',
    'Aspirin',
    'Ibuprofen',
    'Amoxicillin',
    'Ciprofloxacin',
    'Metformin',
    'Simvastatin',
    'Omeprazole',
    'Cetirizine',
    'Loratadine',
  ];

  // List filtered by search query
  List<String> filteredMedicines = [];

  @override
  void initState() {
    super.initState();
    filteredMedicines = List.from(allMedicines);

    // Update the filtered list as the user types
    searchCtrl.addListener(() {
      final query = searchCtrl.text.toLowerCase();
      setState(() {
        filteredMedicines = allMedicines
            .where((med) => med.toLowerCase().contains(query))
            .toList();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Blue header background
          Container(
            height: 250,
            width: double.infinity,
            color: const Color(0xFF2E96B2),
          ),

          // Header content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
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
                      const Text(
                        "Add Medication",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(flex: 2),
                    ],
                  ),
                  const SizedBox(height: 50),
                  const Text(
                    "What med would you like to add?",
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

          // White container with rounded corners
          Positioned(
            top: 220,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 30),
                child: Column(
                  children: [
                    // Search bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: searchCtrl,
                                decoration: const InputDecoration(
                                  hintText: "Search or Add Medication",
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                // Camera button (optional)
                              },
                              icon: const Icon(Icons.camera_alt_outlined),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Scrollable medicine list
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: filteredMedicines.length,
                        itemBuilder: (context, index) {
                          final med = filteredMedicines[index];
                          return ListTile(
                            leading: const Icon(Icons.medical_services_outlined),
                            title: Text(med),
                            onTap: () {
                              setState(() {
                                searchCtrl.text = med; // Auto-fill search bar
                                filteredMedicines = [med]; // Optional: only show selected
                              });
                            },
                          );
                        },
                        separatorBuilder: (context, index) => Divider(
                          color: Colors.grey.shade300,
                          thickness: 1,
                          height: 2.5,
                        ),
                      ),
                    ),

                    // Next button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 20, 10, 55),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const MedFormPage()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2E96B2),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            "Next",
                            style: TextStyle(
                              fontSize: 22,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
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
    );
  }
}
