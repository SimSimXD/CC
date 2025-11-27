import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../medicationModel.dart';
import 'addForm.dart';

class AddMedicationNamePage extends StatefulWidget {
  const AddMedicationNamePage({super.key});

  @override
  State<AddMedicationNamePage> createState() => _AddMedicationNamePageState();
}

class _AddMedicationNamePageState extends State<AddMedicationNamePage> {
  final TextEditingController searchCtrl = TextEditingController();
  List<String> filteredMedicines = [];
  Timer? _debounce;
  bool isLoading = false;
  String errorMessage = '';

  // Popular global brands (hardcoded)
  final List<String> globalBrands = [
    'Panadol', 'Tylenol', 'Advil', 'Nurofen', 'Voltaren', 'Aspirin',
    'Cataflam', 'Motrin', 'Claritin', 'Zyrtec'
  ];

  @override
  void initState() {
    super.initState();
    filteredMedicines = List.from(globalBrands);

    searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    searchCtrl.removeListener(_onSearchChanged);
    searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final query = searchCtrl.text.trim();
      if (query.isEmpty) {
        setState(() {
          filteredMedicines = List.from(globalBrands);
          errorMessage = '';
        });
        return;
      }

      setState(() {
        isLoading = true;
        errorMessage = '';
      });

      try {
        final results = await fetchRxNormMedicines(query);
        // Combine API results with local global brands that match query
        final combined = globalBrands
            .where((brand) =>
            brand.toLowerCase().contains(query.toLowerCase()))
            .toList();
        combined.addAll(results);
        setState(() {
          filteredMedicines = combined.toSet().toList(); // Remove duplicates
          isLoading = false;
        });
      } catch (e) {
        setState(() {
          filteredMedicines = [];
          isLoading = false;
          errorMessage = 'Error fetching medicines';
        });
      }
    });
  }

  // Fetch medicines from RxNorm API
  Future<List<String>> fetchRxNormMedicines(String query) async {
    final url =
    Uri.parse('https://rxnav.nlm.nih.gov/REST/drugs.json?name=$query');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final drugGroup = data['drugGroup'];
      if (drugGroup != null && drugGroup['conceptGroup'] != null) {
        List<String> meds = [];
        for (var group in drugGroup['conceptGroup']) {
          if (group['conceptProperties'] != null) {
            for (var prop in group['conceptProperties']) {
              meds.add(prop['name']);
            }
          }
        }
        return meds;
      }
      return [];
    } else {
      throw Exception('Failed to fetch medicines');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Container(height: 250, width: double.infinity, color: const Color(0xFF2E96B2)),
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
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))],
                        ),
                        child: IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF2E96B2), size: 28),
                        ),
                      ),
                      const Spacer(),
                      const Text("Add Medication", style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                      const Spacer(flex: 2),
                    ],
                  ),
                  const SizedBox(height: 50),
                  const Text("What med would you like to add?", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          Positioned(
            top: 220,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30))),
              child: Padding(
                padding: const EdgeInsets.only(top: 30),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))],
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
                            IconButton(onPressed: () {}, icon: const Icon(Icons.camera_alt_outlined)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : errorMessage.isNotEmpty
                          ? Center(child: Text(errorMessage))
                          : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: filteredMedicines.length,
                        itemBuilder: (context, index) {
                          final selectedMed = filteredMedicines[index];
                          return ListTile(
                            leading: const Icon(Icons.medical_services_outlined),
                            title: Text(selectedMed),
                            onTap: () {
                              // Create Medication object
                              final med = Medication(
                                id: UniqueKey().toString(), // or some ID generator
                                name: selectedMed,
                                dosageQuantity: 1, // default quantity, can update later
                                dosageUnit: 'tablet(s)', // default unit
                                frequency: 'Once daily', // default or selected
                                mealTiming: 'After meal', // default or selected
                                duration: {'value': 0, 'type': 'Ongoing'}, // default duration
                                stock: 0, // default
                                refillThreshold: 0, // default
                                categories: [], // optional or default
                                intakeHistory: [],
                                description: '',
                                icon: null,
                                color: null,
                                imagePath: '',
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MedFormPage(medication: med),
                                ),
                              );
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
