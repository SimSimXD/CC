import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../database/medication_database.dart';
import '../../services/enhanced_medication_service.dart';
import '../medicationModel.dart';
import 'addCategory.dart';
import 'addForm.dart';

class AddMedicationNamePage extends StatefulWidget {
  const AddMedicationNamePage({super.key});

  @override
  State<AddMedicationNamePage> createState() => _AddMedicationNamePageState();
}

class _AddMedicationNamePageState extends State<AddMedicationNamePage> {
  final TextEditingController searchCtrl = TextEditingController();
  List<MedicationDatabaseEntry> searchResults = [];
  Timer? _debounce;
  bool isLoading = false;
  String errorMessage = '';
  bool showManualAddOption = false;

  @override
  void initState() {
    super.initState();
    // Show popular medications initially
    _loadPopularMedications();
    searchCtrl.addListener(_onSearchChanged);
  }

  Future<void> _loadPopularMedications() async {
    setState(() => isLoading = true);
    try {
      // Get popular medication names
      final popularNames = EnhancedMedicationService.getPopularMedications();
      final results = <MedicationDatabaseEntry>[];

      for (var name in popularNames.take(8)) {
        final details = await EnhancedMedicationService.getMedicationDetails(name);
        results.add(MedicationDatabaseEntry.fromMap(details));
      }

      setState(() {
        searchResults = results;
        isLoading = false;
        showManualAddOption = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = 'Failed to load medications';
      });
    }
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

      // If empty query, show popular medications
      if (query.isEmpty) {
        await _loadPopularMedications();
        return;
      }

      setState(() {
        isLoading = true;
        errorMessage = '';
      });

      try {
        // Search medications
        final results = await EnhancedMedicationService.searchMedications(query);
        final databaseEntries = results.map((map) => MedicationDatabaseEntry.fromMap(map)).toList();

        setState(() {
          searchResults = databaseEntries;
          isLoading = false;
          // Show manual add option if no results found
          showManualAddOption = databaseEntries.isEmpty;
        });
      } catch (e) {
        setState(() {
          searchResults = [];
          isLoading = false;
          errorMessage = 'Search failed. Try again.';
          showManualAddOption = true;
        });
      }
    });
  }

  void _navigateToAddForm(MedicationDatabaseEntry? entry, String? customName) {
    Medication medication;
    String? preSelectedForm;
    List<String>? availableForms;
    String? suggestedCategory;

    if (entry != null) {
      // Create from database entry
      medication = Medication.fromDatabaseEntry(entry);
      // Get the default form from database
      preSelectedForm = entry.defaultDosage.form;
      // Get all available forms from database
      availableForms = entry.dosageOptions.map((opt) => opt.form).toSet().toList();
    } else {
      // Create manual medication
      final name = customName ?? searchCtrl.text.trim();
      medication = Medication(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        genericName: name,
        dosageQuantity: 1,
        dosageUnit: 'mg',
        dosageForm: 'Tablet',
        frequency: 'Once daily',
        mealTiming: 'After meal',
        duration: {'value': 0, 'type': 'Ongoing'},
        stock: 0,
        refillThreshold: 10,
        categories: ['Other'],
        intakeHistory: [],
        description: '',
        icon: null,
        color: null,
        imagePath: '',
        dataSource: 'manual',
      );
      // No pre-selected form for manual entry
      preSelectedForm = null;
      availableForms = null;
      suggestedCategory = null;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MedFormPage(
          medication: medication,
          preSelectedForm: preSelectedForm,
          availableForms: availableForms,
        ),
      ),
    ).then((value) {
      // navigate to category page with suggested category
      if (value != null && value is Medication) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MedCategoryPage(
              medication: value,
              suggestedCategory: suggestedCategory,
            ),
          ),
        );
      }
    });
  }

  void _showManualAddDialog() {
    final controller = TextEditingController(text: searchCtrl.text);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            SizedBox(width: 10),
            Text('Add Custom Medication',style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Enter medication name:'),
            SizedBox(height: 17),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'e.g., My Custom Medicine',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(context);
                _navigateToAddForm(null, controller.text.trim());
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF2E96B2),
            ),
            child: Text('Add', style: TextStyle(color: Colors.white),),
          ),
        ],
      ),
    );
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
                  const SizedBox(height: 30),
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
                                  hintText: "Search medication name...",
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            if (searchCtrl.text.isNotEmpty)
                              IconButton(
                                onPressed: () {
                                  searchCtrl.clear();
                                  _loadPopularMedications();
                                },
                                icon: const Icon(Icons.clear),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (isLoading)
                      const Expanded(
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (errorMessage.isNotEmpty)
                      Expanded(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error_outline, size: 60, color: Colors.grey[400]),
                              SizedBox(height: 16),
                              Text(
                                errorMessage,
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: _showManualAddDialog,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xFF2E96B2),
                                ),
                                child: Text('Add Manually'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: searchResults.isEmpty
                            ? _buildEmptyState()
                            : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: searchResults.length,
                          itemBuilder: (context, index) {
                            final entry = searchResults[index];
                            return _buildMedicationCard(entry);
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

  Widget _buildMedicationCard(MedicationDatabaseEntry entry) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _getCategoryColor(entry.category),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          _getCategoryIcon(entry.category),
          color: Colors.white,
          size: 20,
        ),
      ),
      title: Text(
        entry.displayName,
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 4),
          if (entry.genericName.isNotEmpty && entry.genericName != entry.name)
            Text(
              'Generic: ${entry.genericName}',
              style: TextStyle(fontSize: 12),
            ),
          SizedBox(height: 4),
          Wrap(
            spacing: 4,
            children: entry.dosageOptions.take(2).map((dosage) {
              return Chip(
                label: Text(
                  '${dosage.strength} ${dosage.form}',
                  style: TextStyle(fontSize: 10),
                ),
                backgroundColor: Color(0xFF2E96B2).withOpacity(0.1),
                padding: EdgeInsets.zero,
              );
            }).toList(),
          ),
        ],
      ),
      trailing: Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () => _navigateToAddForm(entry, null),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medication_outlined,
            size: 60,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            searchCtrl.text.isEmpty
                ? 'Search for medications above'
                : 'No medications found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 8),
          if (searchCtrl.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Try a different search term or add it manually',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[500]),
              ),
            ),
          if (searchCtrl.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: ElevatedButton(
                onPressed: _showManualAddDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF2E96B2),
                ),
                child: Text('Add "${searchCtrl.text}" manually'),
              ),
            ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Pain Relief': return Colors.red;
      case 'Antibiotics': return Colors.blue;
      case 'Diabetes': return Colors.green;
      case 'Heart & BP': return Colors.purple;
      case 'Allergy': return Colors.orange;
      case 'Gastrointestinal': return Colors.brown;
      case 'Vitamins': return Colors.teal;
      default: return Color(0xFF2E96B2);
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Pain Relief': return Icons.healing;
      case 'Antibiotics': return Icons.vaccines;
      case 'Diabetes': return Icons.water_drop;
      case 'Heart & BP': return Icons.favorite;
      case 'Allergy': return Icons.air;
      case 'Gastrointestinal': return Icons.emoji_food_beverage;
      case 'Vitamins': return Icons.energy_savings_leaf;
      default: return Icons.medication;
    }
  }
}