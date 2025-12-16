import 'dart:async';
import 'package:care_companion/Medication/medicationManagement/scanMedication.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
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
  bool _isProcessingImage = false;
  String errorMessage = '';
  bool showManualAddOption = false;

  // OCR Service
  late final MedicationOCRService _ocrService;

  @override
  void initState() {
    super.initState();
    _ocrService = MedicationOCRService(); // Initialize here
    _loadPopularMedications();
    searchCtrl.addListener(_onSearchChanged);

    // DEBUG LOGGING ON START
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      print("=== MEDICATION APP STARTUP DEBUG ===");
      print("Initializing Medication OCR Service...");

      // Test the database
      print("\n--- TESTING DATABASE ---");
      EnhancedMedicationService.printAllMedicationNames();

      // Test search for common medications
      print("\n--- TESTING SEARCH ---");
      await EnhancedMedicationService.testSearch("Chlorpheniramine");
      await EnhancedMedicationService.testSearch("Paracetamol");
      await EnhancedMedicationService.testSearch("Ibuprofen");

      // Test OCR service without camera
      print("\n--- TESTING OCR MATCHING ---");
      await _testOCRWithoutCamera();

      print("=== DEBUG COMPLETE ===");
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    searchCtrl.removeListener(_onSearchChanged);
    searchCtrl.dispose();
    _ocrService.dispose();
    super.dispose();
  }

  // TEST FUNCTION: Test OCR without camera
  Future<void> _testOCRWithoutCamera() async {
    print("Testing OCR with sample text...");

    final testCases = [
      "Chlorpheniramine 4mg tablet",
      "Take Paracetamol for headache",
      "Ibuprofen 200mg pain relief",
      "Amoxicillin antibiotic",
      "Random text that should not match",
    ];

    for (var testText in testCases) {
      print("\nTesting: '$testText'");
      try {
        final results = await _ocrService.testWithText(testText);
        print("  Results: ${results.length}");
        for (var result in results) {
          print("    - ${result['name']} (${result['matchConfidence']})");
        }
      } catch (e) {
        print("  Error: $e");
      }
    }
  }

  Future<void> _loadPopularMedications() async {
    setState(() => isLoading = true);
    try {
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
      print("Load popular meds error: $e");
      setState(() {
        isLoading = false;
        errorMessage = 'Failed to load medications';
      });
    }
  }

  Future<void> _performSearch(String query) async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      final results = await EnhancedMedicationService.searchMedications(query);
      final databaseEntries = results.map((map) => MedicationDatabaseEntry.fromMap(map)).toList();

      setState(() {
        searchResults = databaseEntries;
        isLoading = false;
        showManualAddOption = databaseEntries.isEmpty;
      });
    } catch (e) {
      print("Search error: $e");
      setState(() {
        searchResults = [];
        isLoading = false;
        errorMessage = 'Search failed. Try again.';
        showManualAddOption = true;
      });
    }
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final query = searchCtrl.text.trim();

      if (query.isEmpty) {
        await _loadPopularMedications();
        return;
      }

      await _performSearch(query);
    });
  }

  // ==================== CAMERA INTEGRATION ====================

  Future<void> _handleCameraScan() async {
    print("=== STARTING CAMERA SCAN ===");
    setState(() => _isProcessingImage = true);

    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              CircularProgressIndicator(color: Color(0xFF2E96B2)),
              SizedBox(width: 15),
              Text('Processing Image...'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Analyzing medication label...'),
              SizedBox(height: 10),
              Text(
                'Point camera at medication name',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      );

      // Process image
      print("Calling detectAndSearchMedication...");
      final results = await _ocrService.detectAndSearchMedication();
      print("Camera scan returned ${results.length} results");

      // Close loading dialog
      Navigator.of(context).pop();

      if (results.isEmpty) {
        print("No results found from camera");
        _showNoResultsDialog();
      } else {
        print("Showing ${results.length} results");
        _showOCRResultsDialog(results);
      }
    } catch (e) {
      print("Camera scan ERROR: $e");
      Navigator.of(context).pop();
      _showErrorDialog('Camera Error', 'Failed to process image: ${e.toString()}');
    } finally {
      setState(() => _isProcessingImage = false);
    }
  }

  void _showOCRResultsDialog(List<Map<String, dynamic>> results) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Icon(Icons.camera_alt, color: Color(0xFF2E96B2)),
            SizedBox(width: 10),
            Text('Detected Medications'),
            Spacer(),
            Chip(
              label: Text('${results.length} found'),
              backgroundColor: Color(0xFF2E96B2).withOpacity(0.1),
            ),
          ],
        ),
        content: Container(
          width: double.maxFinite,
          constraints: BoxConstraints(maxHeight: 400),
          child: results.isEmpty
              ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 60, color: Colors.grey[400]),
                SizedBox(height: 16),
                Text(
                  'No medications detected',
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
          )
              : ListView.builder(
            shrinkWrap: true,
            itemCount: results.length,
            itemBuilder: (context, index) {
              final med = results[index];
              final confidence = med['matchConfidence'] ?? 0.0;
              final matchType = med['matchType'] ?? 'unknown';

              return Card(
                margin: EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _getCategoryColor(med['category'] ?? 'Other'),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getCategoryIcon(med['category'] ?? 'Other'),
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    med['name']?.toString() ?? 'Unknown',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 2),
                      if ((med['genericName']?.toString() ?? '') != '')
                        Text(
                          med['genericName']?.toString() ?? '',
                          style: TextStyle(fontSize: 12),
                        ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          _buildConfidenceBadge(confidence),
                          SizedBox(width: 8),
                          _buildMatchTypeBadge(matchType),
                        ],
                      ),
                    ],
                  ),
                  trailing: Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.pop(context);
                    final entry = MedicationDatabaseEntry.fromMap(med);
                    _navigateToAddForm(entry, null);
                  },
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          if (results.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showManualAddDialog();
              },
              child: Text('Add Manually'),
            ),
        ],
      ),
    );
  }

  Widget _buildConfidenceBadge(double confidence) {
    Color color;
    String text;

    if (confidence >= 0.9) {
      color = Colors.green;
      text = 'High';
    } else if (confidence >= 0.7) {
      color = Colors.orange;
      text = 'Medium';
    } else if (confidence >= 0.5) {
      color = Colors.blue;
      text = 'Low';
    } else {
      color = Colors.grey;
      text = 'Very Low';
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        '$text ${(confidence * 100).toInt()}%',
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildMatchTypeBadge(String matchType) {
    final Map<String, Map<String, dynamic>> matchTypeConfig = {
      'exact': {'label': 'Exact', 'color': Colors.green},
      'contains': {'label': 'Partial', 'color': Colors.blue},
      'partial': {'label': 'Partial', 'color': Colors.blue},
      'fuzzy': {'label': 'Similar', 'color': Colors.orange},
      'fallback': {'label': 'Fallback', 'color': Colors.grey},
      'test': {'label': 'Test', 'color': Colors.purple},
      'unknown': {'label': 'Unknown', 'color': Colors.grey},
    };

    final config = matchTypeConfig[matchType] ?? matchTypeConfig['unknown']!;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: config['color'].withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: config['color']),
      ),
      child: Text(
        config['label'],
        style: TextStyle(
          fontSize: 10,
          color: config['color'],
        ),
      ),
    );
  }

  void _showNoResultsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.search_off, color: Colors.orange),
            SizedBox(width: 10),
            Text('No Medications Found'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Try these test options:'),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _testWithText("Chlorpheniramine");
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF2E96B2),
                minimumSize: Size(double.infinity, 45),
              ),
              child: Text('Test: "Chlorpheniramine"', style: TextStyle(color: Colors.white)),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _testWithText("Paracetamol");
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                minimumSize: Size(double.infinity, 45),
              ),
              child: Text('Test: "Paracetamol"', style: TextStyle(color: Colors.white)),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _testWithText("Ibuprofen");
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                minimumSize: Size(double.infinity, 45),
              ),
              child: Text('Test: "Ibuprofen"', style: TextStyle(color: Colors.white)),
            ),
            SizedBox(height: 16),
            Divider(),
            SizedBox(height: 10),
            Text('Or add manually:'),
            SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
                _showManualAddDialog();
              },
              style: OutlinedButton.styleFrom(
                minimumSize: Size(double.infinity, 45),
                side: BorderSide(color: Color(0xFF2E96B2)),
              ),
              child: Text('Add Medication Manually', style: TextStyle(color: Color(0xFF2E96B2))),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Try Camera Again'),
          ),
        ],
      ),
    );
  }

  Future<void> _testWithText(String text) async {
    setState(() => _isProcessingImage = true);

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text('Testing OCR...'),
          content: Text('Testing with text: "$text"'),
        ),
      );

      print("=== TESTING WITH TEXT: $text ===");
      final results = await _ocrService.testWithText("$text 4mg tablet");

      Navigator.of(context).pop(); // Close test dialog

      if (results.isEmpty) {
        _showErrorDialog('Test Failed', 'No matches found for "$text".\nCheck if it\'s in the database.');
      } else {
        _showOCRResultsDialog(results);
      }
    } catch (e) {
      Navigator.of(context).pop();
      _showErrorDialog('Test Error', 'Test failed: $e');
    } finally {
      setState(() => _isProcessingImage = false);
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red),
            SizedBox(width: 10),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  // ==================== EXISTING METHODS ====================

  void _navigateToAddForm(MedicationDatabaseEntry? entry, String? customName) {
    Medication medication;
    String? preSelectedForm;
    List<String>? availableForms;
    String? suggestedCategory;

    if (entry != null) {
      medication = Medication.fromDatabaseEntry(entry);
      preSelectedForm = entry.defaultDosage.form;
      availableForms = entry.dosageOptions.map((opt) => opt.form).toSet().toList();
    } else {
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            SizedBox(width: 10),
            Text('Add Custom Medication', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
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
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
            style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF2E96B2)),
            child: Text('Add', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ==================== BUILD METHOD ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: _buildCameraFAB(),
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
                            const Icon(Icons.search, color: Colors.grey),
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
                                icon: const Icon(Icons.clear, color: Colors.grey),
                              ),
                            // Camera icon in search bar
                            IconButton(
                              onPressed: _isProcessingImage ? null : _handleCameraScan,
                              icon: _isProcessingImage
                                  ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                                  : Icon(Icons.camera_alt, color: Color(0xFF2E96B2)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (isLoading)
                      const Expanded(child: Center(child: CircularProgressIndicator()))
                    else if (errorMessage.isNotEmpty)
                      Expanded(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error_outline, size: 60, color: Colors.grey[400]),
                              SizedBox(height: 16),
                              Text(errorMessage, style: TextStyle(color: Colors.grey[600])),
                              SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: _showManualAddDialog,
                                style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF2E96B2)),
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
                          itemBuilder: (context, index) => _buildMedicationCard(searchResults[index]),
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
          // DEBUG BUTTON (only in debug mode)
          if (kDebugMode)
            Positioned(
              bottom: 100,
              right: 20,
              child: FloatingActionButton.small(
                onPressed: _runDebugTests,
                backgroundColor: Colors.grey,
                child: Icon(Icons.bug_report),
              ),
            ),
        ],
      ),
    );
  }

  // DEBUG TESTS
  Future<void> _runDebugTests() async {
    print("=== RUNNING DEBUG TESTS ===");

    // Test database
    print("\n1. Database Test:");
    EnhancedMedicationService.printAllMedicationNames();

    // Test search
    print("\n2. Search Test:");
    await EnhancedMedicationService.testSearch("Chlorpheniramine");

    // Test OCR
    print("\n3. OCR Test:");
    await _testOCRWithoutCamera();

    print("\n=== DEBUG TESTS COMPLETE ===");
  }

  Widget _buildCameraFAB() {
    return FloatingActionButton(
      onPressed: _isProcessingImage ? null : _handleCameraScan,
      backgroundColor: Color(0xFF2E96B2),
      tooltip: 'Scan medication label',
      child: _isProcessingImage
          ? CircularProgressIndicator(color: Colors.white, strokeWidth: 3)
          : Icon(Icons.camera_alt, size: 28),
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
      title: Text(entry.displayName, style: TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 4),
          if (entry.genericName.isNotEmpty && entry.genericName != entry.name)
            Text('Generic: ${entry.genericName}', style: TextStyle(fontSize: 12)),
          SizedBox(height: 4),
          Wrap(
            spacing: 4,
            children: entry.dosageOptions.take(2).map((dosage) {
              return Chip(
                label: Text('${dosage.strength} ${dosage.form}', style: TextStyle(fontSize: 10)),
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
          Icon(Icons.medication_outlined, size: 80, color: Colors.grey[400]),
          SizedBox(height: 20),
          Text(
            searchCtrl.text.isEmpty ? 'Search for medications above' : 'No medications found',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[700]),
          ),
          SizedBox(height: 10),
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
                style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF2E96B2)),
                child: Text('Add "${searchCtrl.text}" manually'),
              ),
            ),
          // Camera prompt
          Padding(
            padding: const EdgeInsets.only(top: 30),
            child: Column(
              children: [
                Text('or', style: TextStyle(color: Colors.grey[500])),
                SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _isProcessingImage ? null : _handleCameraScan,
                  icon: Icon(Icons.camera_alt),
                  label: Text('Scan medication label'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Color(0xFF2E96B2),
                    side: BorderSide(color: Color(0xFF2E96B2)),
                  ),
                ),
                SizedBox(height: 10),
                if (kDebugMode)
                  TextButton(
                    onPressed: _testOCRWithoutCamera,
                    child: Text('Debug: Test OCR without camera', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ),
              ],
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
      case 'Antifungal': return Colors.yellow.shade700;
      case 'Cholesterol': return Colors.pink;
      case 'Thyroid': return Colors.cyan;
      case 'Topical / Skin': return Colors.deepPurple;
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
      case 'Antifungal': return Icons.grass;
      case 'Cholesterol': return Icons.monitor_heart;
      case 'Thyroid': return Icons.health_and_safety;
      case 'Topical / Skin': return Icons.brush;
      default: return Icons.medication;
    }
  }
}