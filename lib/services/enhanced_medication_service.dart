import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class EnhancedMedicationService {
  // Local fallback for common medications
  static final List<Map<String, dynamic>> _localMedications = [
    {
      'name': 'Panadol',
      'genericName': 'Paracetamol',
      'dosageOptions': [
        {'strength': '500 mg', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '250 mg', 'form': 'Tablet', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '500 mg', 'form': 'Tablet', 'route': 'Oral'},
      'category': 'Pain Relief',
      'commonUses': ['Headache', 'Fever', 'Pain'],
      'frequencyOptions': ['As needed', 'Every 4-6 hours'],
      'commonDosage': '500 mg every 4-6 hours',
      'requiresMeal': false,
      'source': 'local',
    },
    {
      'name': 'Ibuprofen',
      'genericName': 'Ibuprofen',
      'dosageOptions': [
        {'strength': '200 mg', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '400 mg', 'form': 'Tablet', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '200 mg', 'form': 'Tablet', 'route': 'Oral'},
      'category': 'Pain Relief',
      'commonUses': ['Pain', 'Inflammation', 'Fever'],
      'frequencyOptions': ['Every 6-8 hours'],
      'commonDosage': '200-400 mg every 6-8 hours',
      'requiresMeal': true,
      'source': 'local',
    },
    {
      'name': 'Amoxicillin',
      'genericName': 'Amoxicillin',
      'dosageOptions': [
        {'strength': '250 mg', 'form': 'Capsule', 'route': 'Oral'},
        {'strength': '500 mg', 'form': 'Capsule', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '250 mg', 'form': 'Capsule', 'route': 'Oral'},
      'category': 'Antibiotics',
      'commonUses': ['Bacterial Infections'],
      'frequencyOptions': ['Every 8 hours'],
      'commonDosage': '250-500 mg every 8 hours',
      'requiresMeal': false,
      'source': 'local',
    },
    {
      'name': 'Metformin',
      'genericName': 'Metformin',
      'dosageOptions': [
        {'strength': '500 mg', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '850 mg', 'form': 'Tablet', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '500 mg', 'form': 'Tablet', 'route': 'Oral'},
      'category': 'Diabetes',
      'commonUses': ['Type 2 Diabetes'],
      'frequencyOptions': ['Twice daily'],
      'commonDosage': '500 mg twice daily',
      'requiresMeal': true,
      'source': 'local',
    },
    {
      'name': 'Aspirin',
      'genericName': 'Acetylsalicylic Acid',
      'dosageOptions': [
        {'strength': '81 mg', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '325 mg', 'form': 'Tablet', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '81 mg', 'form': 'Tablet', 'route': 'Oral'},
      'category': 'Pain Relief',
      'commonUses': ['Pain', 'Fever', 'Heart Protection'],
      'frequencyOptions': ['Once daily', 'As needed'],
      'commonDosage': '81-325 mg as needed',
      'requiresMeal': true,
      'source': 'local',
    },
    {
      'name': 'Cetirizine',
      'genericName': 'Cetirizine',
      'dosageOptions': [
        {'strength': '10 mg', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '5 mg/5ml', 'form': 'Syrup', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '10 mg', 'form': 'Tablet', 'route': 'Oral'},
      'category': 'Allergy',
      'commonUses': ['Allergies', 'Hay Fever'],
      'frequencyOptions': ['Once daily'],
      'commonDosage': '10 mg once daily',
      'requiresMeal': false,
      'source': 'local',
    },
    {
      'name': 'Omeprazole',
      'genericName': 'Omeprazole',
      'dosageOptions': [
        {'strength': '20 mg', 'form': 'Capsule', 'route': 'Oral'},
        {'strength': '40 mg', 'form': 'Capsule', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '20 mg', 'form': 'Capsule', 'route': 'Oral'},
      'category': 'Gastrointestinal',
      'commonUses': ['Acid Reflux', 'GERD'],
      'frequencyOptions': ['Once daily'],
      'commonDosage': '20-40 mg once daily',
      'requiresMeal': true,
      'source': 'local',
    },
    {
      'name': 'Vitamin D',
      'genericName': 'Cholecalciferol',
      'dosageOptions': [
        {'strength': '1000 IU', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '2000 IU', 'form': 'Tablet', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '1000 IU', 'form': 'Tablet', 'route': 'Oral'},
      'category': 'Vitamins',
      'commonUses': ['Vitamin D Deficiency'],
      'frequencyOptions': ['Once daily'],
      'commonDosage': '1000-2000 IU once daily',
      'requiresMeal': true,
      'source': 'local',
    },
    {
      'name': 'Simvastatin',
      'genericName': 'Simvastatin',
      'dosageOptions': [
        {'strength': '10 mg', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '20 mg', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '40 mg', 'form': 'Tablet', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '20 mg', 'form': 'Tablet', 'route': 'Oral'},
      'category': 'Cholesterol',
      'commonUses': ['High Cholesterol'],
      'frequencyOptions': ['Once daily'],
      'commonDosage': '20-40 mg once daily',
      'requiresMeal': true,
      'source': 'local',
    },
    {
      'name': 'Levothyroxine',
      'genericName': 'Levothyroxine',
      'dosageOptions': [
        {'strength': '25 mcg', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '50 mcg', 'form': 'Tablet', 'route': 'Oral'},
        {'strength': '100 mcg', 'form': 'Tablet', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '50 mcg', 'form': 'Tablet', 'route': 'Oral'},
      'category': 'Thyroid',
      'commonUses': ['Hypothyroidism'],
      'frequencyOptions': ['Once daily'],
      'commonDosage': '50-100 mcg once daily',
      'requiresMeal': false,
      'source': 'local',
    },
    // Add Clotrimazole and other common topicals
    {
      'name': 'Clotrimazole',
      'genericName': 'Clotrimazole',
      'dosageOptions': [
        {'strength': '1%', 'form': 'Cream', 'route': 'Topical'},
        {'strength': '100 mg', 'form': 'Tablet', 'route': 'Vaginal'},
        {'strength': '1%', 'form': 'Solution', 'route': 'Topical'},
        {'strength': '1%', 'form': 'Lotion', 'route': 'Topical'},
      ],
      'defaultDosage': {'strength': '1%', 'form': 'Cream', 'route': 'Topical'},
      'category': 'Antifungal',
      'commonUses': ['Fungal Infections', 'Athlete\'s Foot', 'Ringworm', 'Yeast Infections'],
      'frequencyOptions': ['Twice daily'],
      'commonDosage': 'Apply thin layer to affected area twice daily',
      'requiresMeal': false,
      'source': 'local',
      'notes': 'Topical antifungal cream',
    },
    {
      'name': 'Lotrimin',
      'genericName': 'Clotrimazole',
      'dosageOptions': [
        {'strength': '1%', 'form': 'Cream', 'route': 'Topical'},
        {'strength': '1%', 'form': 'Spray', 'route': 'Topical'},
        {'strength': '1%', 'form': 'Solution', 'route': 'Topical'},
      ],
      'defaultDosage': {'strength': '1%', 'form': 'Cream', 'route': 'Topical'},
      'category': 'Antifungal',
      'commonUses': ['Fungal Skin Infections', 'Jock Itch', 'Athlete\'s Foot'],
      'frequencyOptions': ['Twice daily'],
      'commonDosage': 'Apply to clean, dry area twice daily',
      'requiresMeal': false,
      'source': 'local',
      'notes': 'Brand name for clotrimazole cream',
    },
  ];

  // Cache for API results
  static final Map<String, Map<String, dynamic>> _cache = {};

  // Get popular medication names (first 10 from local list)
  static List<String> getPopularMedications() {
    return _localMedications
        .take(10)
        .map((med) => med['name'] as String)
        .toList();
  }

  // Get all categories from local medications
  static List<String> getCategories() {
    final categories = _localMedications
        .map((med) => med['category'] as String)
        .toSet()
        .toList();
    categories.add('Other');
    return categories;
  }

  // Get medications by category
  static List<Map<String, dynamic>> getMedicationsByCategory(String category) {
    return _localMedications
        .where((med) => (med['category'] as String).toLowerCase() == category.toLowerCase())
        .toList();
  }

  // Get medication details
  static Future<Map<String, dynamic>> getMedicationDetails(String name) async {
    final lowerName = name.toLowerCase();

    // 1. Check cache first
    if (_cache.containsKey(lowerName)) {
      return _cache[lowerName]!;
    }

    // 2. Check local medications
    for (var med in _localMedications) {
      final medName = med['name']?.toString().toLowerCase() ?? '';
      final genericName = med['genericName']?.toString().toLowerCase() ?? '';

      if (medName == lowerName || genericName == lowerName) {
        // Cache the result
        _cache[lowerName] = med;
        return med;
      }
    }

    // 3. Try API for non-local medications
    try {
      final apiDetails = await _getAPIDetails(name);
      if (apiDetails.isNotEmpty) {
        // Cache the result
        _cache[lowerName] = apiDetails;
        return apiDetails;
      }
    } catch (e) {
      print("API details error: $e");
    }

    // 4. Return a basic structure if nothing found
    return _createBasicMedication(name);
  }

  // Search medications with hybrid approach
  static Future<List<Map<String, dynamic>>> searchMedications(String query) async {
    final allResults = <Map<String, dynamic>>[];
    final lowerQuery = query.trim().toLowerCase();

    if (lowerQuery.isEmpty) {
      // Return popular medications when query is empty
      return _localMedications.take(8).toList();
    }

    // 1. Search in local medications
    for (var med in _localMedications) {
      if (_matchesSearch(med, lowerQuery)) {
        allResults.add(med);
      }
    }

    // 2. Try API search if needed
    if (allResults.isEmpty || query.length > 2) {
      try {
        final apiResults = await _searchRxNorm(query);
        for (var apiMed in apiResults) {
          // Don't add duplicates
          final apiName = apiMed['name']?.toString().toLowerCase() ?? '';
          if (!allResults.any((localMed) =>
          (localMed['name']?.toString().toLowerCase() ?? '') == apiName)) {
            allResults.add(apiMed);
          }
        }
      } catch (e) {
        print("API search failed: $e");
        // Continue with local results only
      }
    }

    // Remove duplicates and return
    return _removeDuplicates(allResults);
  }

  static bool _matchesSearch(Map<String, dynamic> med, String query) {
    final name = med['name']?.toString().toLowerCase() ?? '';
    final generic = med['genericName']?.toString().toLowerCase() ?? '';
    final category = med['category']?.toString().toLowerCase() ?? '';
    final notes = med['notes']?.toString().toLowerCase() ?? '';

    return name.contains(query) ||
        generic.contains(query) ||
        category.contains(query) ||
        notes.contains(query);
  }

  static List<Map<String, dynamic>> _removeDuplicates(
      List<Map<String, dynamic>> medications) {
    final seen = <String>{};
    final unique = <Map<String, dynamic>>[];

    for (var med in medications) {
      final name = med['name']?.toString().toLowerCase() ?? '';
      if (name.isNotEmpty && !seen.contains(name)) {
        seen.add(name);
        unique.add(med);
      }
    }

    return unique;
  }

  static Future<List<Map<String, dynamic>>> _searchRxNorm(String query) async {
    try {
      final url = Uri.parse('https://rxnav.nlm.nih.gov/REST/drugs.json?name=$query');
      final response = await http.get(url);

      print("=== RxNorm API Search for: '$query' ===");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final drugGroup = data['drugGroup'];

        if (drugGroup != null && drugGroup['conceptGroup'] != null) {
          final results = <Map<String, dynamic>>[];

          for (var group in drugGroup['conceptGroup']) {
            if (group['conceptProperties'] != null) {
              for (var prop in group['conceptProperties']) {
                final medName = prop['name']?.toString() ?? '';
                final rxcui = prop['rxcui']?.toString() ?? '';

                if (medName.isNotEmpty) {
                  print("Found: $medName (RXCUI: $rxcui)");

                  final parsedName = _parseMedicationName(medName);

                  // Debug: Show what was parsed
                  print("  Parsed as: ${parsedName['name']} | Form: ${parsedName['form']} | Category: ${parsedName['category']}");

                  results.add({
                    'name': parsedName['name'] ?? medName,
                    'genericName': parsedName['genericName'] ?? medName,
                    'dosageOptions': [
                      {
                        'strength': parsedName['strength'] ?? '?',
                        'form': parsedName['form'] ?? 'Tablet',
                        'route': _getRouteFromForm(parsedName['form'] ?? 'Tablet'),
                      }
                    ],
                    'defaultDosage': {
                      'strength': parsedName['strength'] ?? '?',
                      'form': parsedName['form'] ?? 'Tablet',
                      'route': _getRouteFromForm(parsedName['form'] ?? 'Tablet'),
                    },
                    'category': parsedName['category'] ?? 'Other',
                    'commonUses': _getCommonUsesForCategory(parsedName['category'] ?? 'Other'),
                    'frequencyOptions': _getFrequencyForForm(parsedName['form'] ?? 'Tablet'),
                    'commonDosage': _getCommonDosage(parsedName['form'] ?? 'Tablet'),
                    'requiresMeal': _requiresMeal(parsedName['name'] ?? '', parsedName['category'] ?? 'Other'),
                    'source': 'api',
                    'rxNormName': medName, // Keep original for reference
                    'rxcui': rxcui,
                  });
                }
              }
            }
          }

          print("=== Total results: ${results.length} ===");
          return results.take(15).toList();
        }
      } else {
        print("API Error: ${response.statusCode}");
      }
    } catch (e) {
      print("RxNorm search error: $e");
    }

    return [];
  }

  // Helper function to determine route from form
  static String _getRouteFromForm(String form) {
    final lowerForm = form.toLowerCase();

    if (lowerForm.contains('cream') ||
        lowerForm.contains('ointment') ||
        lowerForm.contains('lotion') ||
        lowerForm.contains('gel') ||
        lowerForm.contains('topical')) {
      return 'Topical';
    } else if (lowerForm.contains('tablet') ||
        lowerForm.contains('capsule') ||
        lowerForm.contains('syrup') ||
        lowerForm.contains('suspension') ||
        lowerForm.contains('solution') && !lowerForm.contains('topical')) {
      return 'Oral';
    } else if (lowerForm.contains('injection') || lowerForm.contains('injectable')) {
      return 'Parenteral';
    } else if (lowerForm.contains('inhaler') || lowerForm.contains('nebulizer')) {
      return 'Inhalation';
    } else if (lowerForm.contains('drops') || lowerForm.contains('ophthalmic') || lowerForm.contains('otic')) {
      return 'Ophthalmic/Otic';
    } else if (lowerForm.contains('suppository')) {
      return 'Rectal/Vaginal';
    } else if (lowerForm.contains('spray')) {
      return 'Nasal/Topical';
    }

    return 'Oral';
  }

  // Helper for common uses
  static List<String> _getCommonUsesForCategory(String category) {
    final lowerCategory = category.toLowerCase();

    if (lowerCategory.contains('antifungal') || lowerCategory.contains('fungal')) {
      return ['Fungal Infections', 'Skin Infections', 'Athlete\'s Foot', 'Ringworm', 'Yeast Infections'];
    } else if (lowerCategory.contains('pain') || lowerCategory.contains('analgesic')) {
      return ['Pain', 'Fever', 'Inflammation', 'Headache', 'Arthritis'];
    } else if (lowerCategory.contains('antibiotic') || lowerCategory.contains('antibacterial')) {
      return ['Bacterial Infections'];
    } else if (lowerCategory.contains('allergy') || lowerCategory.contains('antihistamine')) {
      return ['Allergies', 'Hay Fever', 'Itching', 'Hives'];
    } else if (lowerCategory.contains('gastrointestinal') || lowerCategory.contains('acid')) {
      return ['Acid Reflux', 'GERD', 'Heartburn', 'Ulcers'];
    } else if (lowerCategory.contains('vitamin') || lowerCategory.contains('supplement')) {
      return ['Nutritional Deficiency', 'General Health'];
    } else if (lowerCategory.contains('cholesterol') || lowerCategory.contains('lipid')) {
      return ['High Cholesterol', 'Heart Health'];
    } else if (lowerCategory.contains('thyroid')) {
      return ['Hypothyroidism', 'Thyroid Disorders'];
    } else if (lowerCategory.contains('diabetes')) {
      return ['Type 2 Diabetes', 'Blood Sugar Control'];
    } else if (lowerCategory.contains('topical') || lowerCategory.contains('skin')) {
      return ['Skin Conditions', 'Topical Infections', 'Dermatological Issues'];
    }

    return ['As directed'];
  }

  // Helper for frequency
  static List<String> _getFrequencyForForm(String form) {
    final lowerForm = form.toLowerCase();

    if (lowerForm.contains('cream') ||
        lowerForm.contains('ointment') ||
        lowerForm.contains('lotion') ||
        lowerForm.contains('gel')) {
      return ['Twice daily', 'Once daily', 'Three times daily'];
    } else if (lowerForm.contains('tablet') || lowerForm.contains('capsule')) {
      return ['Once daily', 'Twice daily', 'Three times daily', 'Four times daily', 'As needed'];
    } else if (lowerForm.contains('inhaler') || lowerForm.contains('spray')) {
      return ['As needed', 'Twice daily', 'Four times daily'];
    }

    return ['Once daily', 'Twice daily', 'Three times daily'];
  }

  // Helper for common dosage
  static String _getCommonDosage(String form) {
    final lowerForm = form.toLowerCase();

    if (lowerForm.contains('cream') ||
        lowerForm.contains('ointment') ||
        lowerForm.contains('lotion')) {
      return 'Apply thin layer to affected area';
    } else if (lowerForm.contains('tablet') || lowerForm.contains('capsule')) {
      return 'Take as directed with water';
    } else if (lowerForm.contains('syrup') || lowerForm.contains('suspension')) {
      return 'Take as directed using measuring device';
    } else if (lowerForm.contains('inhaler')) {
      return 'Inhale as directed';
    } else if (lowerForm.contains('drops')) {
      return 'Apply drops as directed';
    }

    return 'Use as directed';
  }

  // Helper for requiresMeal
  static bool _requiresMeal(String name, String category) {
    final lowerName = name.toLowerCase();
    final lowerCategory = category.toLowerCase();

    // Medications that require food
    if (lowerName.contains('metformin') ||
        lowerName.contains('ibuprofen') ||
        lowerName.contains('aspirin') ||
        lowerName.contains('naproxen') ||
        lowerName.contains('diclofenac') ||
        lowerName.contains('omeprazole') ||
        lowerName.contains('pantoprazole') ||
        lowerName.contains('esomeprazole') ||
        lowerCategory.contains('diabetes') ||
        lowerName.contains('vitamin') && (lowerName.contains('d') || lowerName.contains('iron') || lowerName.contains('calcium'))) {
      return true;
    }

    // Topical medications don't require meals
    if (lowerCategory.contains('topical') ||
        lowerCategory.contains('skin') ||
        lowerName.contains('cream') ||
        lowerName.contains('ointment') ||
        lowerName.contains('lotion')) {
      return false;
    }

    // Medications that should be on empty stomach
    if (lowerName.contains('levothyroxine') ||
        lowerName.contains('thyroxine') ||
        lowerName.contains('alendronate') ||
        lowerName.contains('risedronate') ||
        lowerName.contains('ciprofloxacin') ||
        lowerName.contains('levofloxacin')) {
      return false;
    }

    return false;
  }

  static Future<Map<String, dynamic>> _getAPIDetails(String name) async {
    try {
      // Try to get more details from RxNorm
      final url = Uri.parse('https://rxnav.nlm.nih.gov/REST/drugs.json?name=$name');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final drugGroup = data['drugGroup'];

        if (drugGroup != null && drugGroup['conceptGroup'] != null) {
          // Find the most relevant result
          for (var group in drugGroup['conceptGroup']) {
            if (group['conceptProperties'] != null &&
                group['conceptProperties'].isNotEmpty) {

              final prop = group['conceptProperties'][0];
              final medName = prop['name']?.toString() ?? name;
              final parsedName = _parseMedicationName(medName);

              return {
                'name': parsedName['name'] ?? name,
                'genericName': parsedName['genericName'] ?? name,
                'dosageOptions': [
                  {
                    'strength': parsedName['strength'] ?? '?',
                    'form': parsedName['form'] ?? 'Tablet',
                    'route': _getRouteFromForm(parsedName['form'] ?? 'Tablet'),
                  }
                ],
                'defaultDosage': {
                  'strength': parsedName['strength'] ?? '?',
                  'form': parsedName['form'] ?? 'Tablet',
                  'route': _getRouteFromForm(parsedName['form'] ?? 'Tablet'),
                },
                'category': parsedName['category'] ?? 'Other',
                'commonUses': _getCommonUsesForCategory(parsedName['category'] ?? 'Other'),
                'frequencyOptions': _getFrequencyForForm(parsedName['form'] ?? 'Tablet'),
                'commonDosage': _getCommonDosage(parsedName['form'] ?? 'Tablet'),
                'requiresMeal': _requiresMeal(parsedName['name'] ?? '', parsedName['category'] ?? 'Other'),
                'source': 'api',
              };
            }
          }
        }
      }
    } catch (e) {
      print("API details error: $e");
    }

    return {};
  }

  // IMPROVED: Helper to parse medication name and extract details
  static Map<String, String> _parseMedicationName(String fullName) {
    final result = <String, String>{};
    final lowerName = fullName.toLowerCase();

    // Extract name (remove dosage and form info)
    // Get first word as medication name
    String name = fullName.split(' ')[0];
    result['name'] = name;

    // Extract strength - improved regex with better patterns
    final strengthPatterns = [
      RegExp(r'(\d+(\.\d+)?\s*(mg|g|mcg|IU|%|mL|ML|mg\/ml|mg\/g|mg\/mL|mcg\/mL)\b)', caseSensitive: false),
      RegExp(r'(\d+(\.\d+)?%)', caseSensitive: false),
      RegExp(r'(\d+(\.\d+)?\s*(mg|g|mcg|IU))', caseSensitive: false),
    ];

    String? strength;
    for (var pattern in strengthPatterns) {
      final match = pattern.firstMatch(lowerName);
      if (match != null) {
        strength = match.group(0);
        break;
      }
    }

    if (strength != null) {
      result['strength'] = strength;
    }

    // IMPROVED FORM DETECTION with better priority
    String form = 'Tablet'; // Default

    // Check for form indicators (in order of specificity)
    if (lowerName.contains('topical cream') ||
        (lowerName.contains('cream') && lowerName.contains('topical'))) {
      form = 'Cream';
    } else if (lowerName.contains('cream')) {
      form = 'Cream';
    } else if (lowerName.contains('ointment')) {
      form = 'Ointment';
    } else if (lowerName.contains('lotion')) {
      form = 'Lotion';
    } else if (lowerName.contains('solution')) {
      form = 'Solution';
    } else if (lowerName.contains('drops')) {
      form = 'Drops';
    } else if (lowerName.contains('syrup') || lowerName.contains('suspension')) {
      form = 'Syrup';
    } else if (lowerName.contains('capsule')) {
      form = 'Capsule';
    } else if (lowerName.contains('injection') || lowerName.contains('injectable')) {
      form = 'Injection';
    } else if (lowerName.contains('inhaler') || lowerName.contains('aerosol')) {
      form = 'Inhaler';
    } else if (lowerName.contains('spray')) {
      form = 'Spray';
    } else if (lowerName.contains('powder')) {
      form = 'Powder';
    } else if (lowerName.contains('patch')) {
      form = 'Patch';
    } else if (lowerName.contains('suppository')) {
      form = 'Suppository';
    } else if (lowerName.contains('tablet')) {
      form = 'Tablet';
    }

    result['form'] = form;

    // MEDICATION-SPECIFIC OVERRIDES
    final lowerMedName = name.toLowerCase();

    // For antifungal medications, prioritize topical forms
    if (lowerMedName.contains('clotrimazole') ||
        lowerMedName.contains('miconazole') ||
        lowerMedName.contains('ketoconazole') ||
        lowerMedName.contains('econazole') ||
        lowerMedName.contains('nystatin') ||
        lowerMedName.contains('terbinafine')) {

      // If it's an antifungal but form is Tablet, check if it's likely topical
      if (form == 'Tablet' && lowerName.contains('topical')) {
        result['form'] = 'Cream'; // Override to Cream for topical antifungals
      }

      result['category'] = 'Antifungal';
    }

    // Try to determine category from name
    String category = 'Other';

    // Category detection based on medication type
    if (lowerName.contains('paracetamol') || lowerName.contains('acetaminophen') ||
        lowerName.contains('ibuprofen') || lowerName.contains('naproxen') ||
        lowerName.contains('aspirin') || lowerName.contains('diclofenac')) {
      category = 'Pain Relief';
    } else if (lowerName.contains('amoxicillin') || lowerName.contains('penicillin') ||
        lowerName.contains('cephalexin') || lowerName.contains('azithromycin') ||
        lowerName.contains('doxycycline') || lowerName.contains('ciprofloxacin')) {
      category = 'Antibiotics';
    } else if (lowerName.contains('metformin') || lowerName.contains('insulin') ||
        lowerName.contains('glipizide') || lowerName.contains('glyburide')) {
      category = 'Diabetes';
    } else if (lowerName.contains('cetirizine') || lowerName.contains('loratadine') ||
        lowerName.contains('fexofenadine') || lowerName.contains('antihistamine')) {
      category = 'Allergy';
    } else if (lowerName.contains('omeprazole') || lowerName.contains('pantoprazole') ||
        lowerName.contains('esomeprazole') || lowerName.contains('ranitidine')) {
      category = 'Gastrointestinal';
    } else if (lowerName.contains('vitamin') || lowerName.contains('calcium') ||
        lowerName.contains('iron') || lowerName.contains('magnesium')) {
      category = 'Vitamins';
    } else if (lowerName.contains('statin') || lowerName.contains('simvastatin') ||
        lowerName.contains('atorvastatin') || lowerName.contains('rosuvastatin')) {
      category = 'Cholesterol';
    } else if (lowerName.contains('thyroxine') || lowerName.contains('levothyroxine')) {
      category = 'Thyroid';
    } else if (lowerMedName.contains('clotrimazole') ||
        lowerMedName.contains('miconazole') ||
        lowerMedName.contains('ketoconazole') ||
        lowerName.contains('antifungal')) {
      category = 'Antifungal';
    } else if (lowerName.contains('cream') || lowerName.contains('ointment') ||
        lowerName.contains('lotion') || lowerName.contains('topical') ||
        lowerName.contains('gel')) {
      category = 'Topical / Skin';
    }

    result['category'] = category;
    result['genericName'] = fullName;

    // DEBUG: Print what was parsed
    print("=== PARSED: '$fullName' ===");
    print("  Name: ${result['name']}");
    print("  Form: ${result['form']}");
    print("  Category: ${result['category']}");
    print("  Strength: ${result['strength']}");

    return result;
  }

  static Map<String, dynamic> _createBasicMedication(String name) {
    return {
      'name': name,
      'genericName': name,
      'dosageOptions': [
        {'strength': '?', 'form': 'Tablet', 'route': 'Oral'},
      ],
      'defaultDosage': {'strength': '?', 'form': 'Tablet', 'route': 'Oral'},
      'category': 'Other',
      'commonUses': [],
      'frequencyOptions': ['Once daily', 'Twice daily', 'Three times daily'],
      'commonDosage': 'As directed',
      'requiresMeal': false,
      'source': 'basic',
    };
  }

  // Clear cache (useful for testing or memory management)
  static void clearCache() {
    _cache.clear();
  }

  // Get all local medication names (for debugging or other uses)
  static List<String> getAllLocalMedicationNames() {
    return _localMedications.map((med) => med['name'] as String).toList();
  }

  // Check if a medication exists in local database
  static bool isLocalMedication(String name) {
    final lowerName = name.toLowerCase();
    return _localMedications.any((med) =>
    (med['name']?.toString().toLowerCase() ?? '') == lowerName ||
        (med['genericName']?.toString().toLowerCase() ?? '') == lowerName);
  }

  // Get similar medications (for suggestions)
  static List<String> getSimilarMedications(String name) {
    final lowerName = name.toLowerCase();
    final similar = <String>[];

    // Check for partial matches
    for (var med in _localMedications) {
      final medName = med['name']?.toString().toLowerCase() ?? '';
      final genericName = med['genericName']?.toString().toLowerCase() ?? '';

      if (medName.contains(lowerName) || genericName.contains(lowerName)) {
        similar.add(med['name'] as String);
      }
    }

    // Limit to 5 suggestions
    return similar.take(5).toList();
  }

  // Test function to verify parser
  static void testParser() {
    final testCases = [
      'clotrimazole 10 MG/ML Topical Cream [Lotrimin]',
      'Clotrimazole 1% Cream',
      'Clotrimazole 100 MG Vaginal Tablet',
      'Clotrimazole 1% Lotion',
      'Ibuprofen 200 MG Oral Tablet',
      'Amoxicillin 250 MG Oral Capsule',
      'Vitamin D 1000 IU Tablet',
    ];

    print("=== TESTING MEDICATION PARSER ===");
    for (var test in testCases) {
      final result = EnhancedMedicationService._parseMedicationName(test);
      print('Input: $test');
      print('  → Name: ${result['name']}');
      print('  → Form: ${result['form']}');
      print('  → Category: ${result['category']}');
      print('  → Strength: ${result['strength']}');
      print('---');
    }
  }
}