import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:fuzzywuzzy/fuzzywuzzy.dart' as fuzz;
import 'package:string_similarity/string_similarity.dart';
import '../../services/enhanced_medication_service.dart';

class MedicationOCRService {
  final TextRecognizer _textRecognizer;
  final ImagePicker _imagePicker;

  // TIGHTER Configuration
  static const double _similarityThreshold = 0.7; // INCREASED from 0.3 to 0.7 (70%)
  static const int _maxResults = 3; // REDUCED from 10 to 3
  static const bool _debugMode = true;

  // Common words to ignore
  static final Set<String> _ignoreWords = {
    'take', 'use', 'apply', 'with', 'for', 'the', 'and', 'or',
    'before', 'after', 'daily', 'tablet', 'capsule', 'cream',
    'ointment', 'syrup', 'drops', 'injection', 'mg', 'ml', 'g',
    'as', 'per', 'each', 'every', 'day', 'night', 'morning', 'evening',
    'times', 'hours', 'weeks', 'days', 'months', 'years', 'once',
    'twice', 'thrice', 'before', 'after', 'during', 'between',
    'hr', 'hrs', 'hour', 'minute', 'min', 'sec'
  };

  MedicationOCRService()
      : _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin),
        _imagePicker = ImagePicker();

  // ==================== CAMERA & IMAGE HANDLING ====================

  Future<XFile?> pickImageFromCamera() async {
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
        maxWidth: 1600,
        maxHeight: 1200,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (file == null) {
        _debugPrint("User cancelled camera");
      }

      return file;
    } catch (e) {
      _debugPrint("Camera error: $e");
      rethrow;
    }
  }

  Future<String?> extractTextFromImage(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      if (recognizedText.blocks.isEmpty) {
        return null;
      }

      final textBlocks = recognizedText.blocks
          .where((block) => block.text.isNotEmpty)
          .map((block) => block.text)
          .toList();

      return textBlocks.join('\n');
    } catch (e) {
      _debugPrint("OCR extraction error: $e");
      rethrow;
    }
  }

  // ==================== IMPROVED TEXT CLEANING ====================

  String cleanExtractedText(String rawText) {
    String cleaned = rawText;

    // Use a more aggressive cleaning strategy
    final patternsToRemove = [
      // 1. Remove special characters FIRST (keep spaces and dashes)
      // This separates words attached to brackets immediately e.g. "(Med)" -> " Med "
      RegExp(r'[^\w\s\-]'), 

      // 2. Remove dosage units explicitly
      RegExp(r'\b(mg|g|mcg|ml|IU|%|mg\/ml|mcg\/ml|mg\/g)\b', caseSensitive: false),

      // 3. Remove time indicators
      RegExp(r'\b(hr|hrs|hour|hours|min|mins)\b', caseSensitive: false),

      // 4. Remove standalone numbers (and decimals)
      RegExp(r'\b\d+(\.\d+)?\b'),

      // 5. Remove instruction words
      RegExp(r'\b(TAKE|USE|APPLY|DAILY|BEFORE|AFTER|WITH|FOR|EACH)\s+', caseSensitive: false),

      // 6. Remove form words
      RegExp(r'\b(TABLET|CAPSULE|INJECTION|CREAM|OINTMENT|SYRUP|SUSPENSION|DROPS)\b', caseSensitive: false),

      // 7. Simplify whitespace
      RegExp(r'\s+'),
    ];

    for (var pattern in patternsToRemove) {
      cleaned = cleaned.replaceAll(pattern, ' ');
    }

    // Split into words and filter
    final words = cleaned.split(' ').where((word) {
      final trimmed = word.trim();
      return trimmed.isNotEmpty &&
          trimmed.length >= 4 && // At least 4 characters
          !_ignoreWords.contains(trimmed.toLowerCase()) &&
          !RegExp(r'^\d+$').hasMatch(trimmed); // Reject pure numbers
    }).toList();

    _debugPrint("Cleaned text words: $words");
    return words.join(' ').trim();
  }

  List<String> extractPotentialKeywords(String cleanedText) {
    final words = cleanedText.split(RegExp(r'\s+'));
    final keywords = <String>{};

    // Get medication-like words
    for (var word in words) {
      final trimmed = word.trim();
      if (trimmed.isEmpty || trimmed.length < 4) continue;

      // STRICTER: Must start with a letter (A-Z or a-z)
      // This prevents "12HR" or "{14" from passing if they survived cleaning
      if (RegExp(r'^[a-zA-Z]').hasMatch(trimmed)) {
        // Also check if it's not JUST a sequence of random chars (optional, but starts with letter is key)
        keywords.add(trimmed);
      }
    }

    // Also check 2-word combinations (like "Vitamin D")
    for (var i = 0; i < words.length - 1; i++) {
        final w1 = words[i].trim();
        final w2 = words[i+1].trim();

        // Ensure both parts look valid
        if (RegExp(r'^[a-zA-Z]').hasMatch(w1) && RegExp(r'^[a-zA-Z]').hasMatch(w2)) {
            final twoWords = "$w1 $w2";
            if (twoWords.length >= 8) { // Longer phrase
                keywords.add(twoWords);
            }
        }
    }

    _debugPrint("Extracted keywords: ${keywords.toList()}");
    return keywords.toList();
  }

  // ==================== IMPROVED MATCHING LOGIC ====================

  Future<List<Map<String, dynamic>>> findMedicationMatches(List<String> keywords) async {
    final allMatches = <Map<String, dynamic>>[];
    final knownMedications = EnhancedMedicationService.getAllLocalMedicationNames();

    _debugPrint("Looking for matches among ${keywords.length} keywords");
    _debugPrint("Known medications: ${knownMedications.length}");

    if (keywords.isEmpty || knownMedications.isEmpty) {
      return [];
    }

    // Get medication details for better matching
    final medicationDetails = await _getMedicationDetailsMap();

    // STRICTER MATCHING - Only match if it looks like a real medication
    for (var keyword in keywords) {
      for (var medication in knownMedications) {
        final medLower = medication.toLowerCase();
        final keyLower = keyword.toLowerCase();

        // Skip if keyword is too short
        if (keyLower.length < 4) continue;

        // Calculate similarity score
        final score = _calculateMedicationSimilarity(keyLower, medLower, medicationDetails[medication]);

        if (score >= _similarityThreshold) {
          allMatches.add({
            'name': medication,
            'keyword': keyword,
            'score': score,
            'matchType': _getMatchType(keyLower, medLower, score),
          });
          _debugPrint("Match: '$medication' with '$keyword' (score: ${score.toStringAsFixed(2)})");
        }
      }
    }

    _debugPrint("Total matches found: ${allMatches.length}");
    return _deduplicateAndSortMatches(allMatches);
  }

  double _calculateMedicationSimilarity(String keyword, String medication, Map<String, dynamic>? details) {
    double score = 0.0;

    // 1. EXACT MATCH (100%)
    if (medication == keyword) {
      return 1.0;
    }

    // 2. STARTS WITH (90%)
    if (medication.startsWith(keyword) || keyword.startsWith(medication)) {
      score = 0.9;
    }

    // 3. CONTAINS (80%)
    else if (medication.contains(keyword) || keyword.contains(medication)) {
      score = 0.8;
    }

    // 4. FUZZY MATCH (more strict)
    else {
      final ratio = fuzz.ratio(keyword, medication);
      if (ratio > 75) { // INCREASED from 40 to 75
        score = ratio / 100.0;
      } else {
        return 0.0; // No match
      }
    }

    // 5. Apply penalties
    // Penalize short keywords
    if (keyword.length < 6) {
      score *= 0.9;
    }

    // Bonus for medication-specific keywords
    if (_isMedicationSpecific(keyword, details)) {
      score *= 1.1;
    }

    return score.clamp(0.0, 1.0);
  }

  bool _isMedicationSpecific(String keyword, Map<String, dynamic>? details) {
    // Check if keyword looks like medication-specific
    final medSpecificPatterns = [
      'cillin', // antibiotics
      'azole',  // antifungals
      'profen', // pain relief
      'amine',  // antihistamines
      'statin', // cholesterol
      'vir',    // antivirals
      'pril',   // blood pressure
      'sartan', // blood pressure
      'dipine', // blood pressure
    ];

    for (var pattern in medSpecificPatterns) {
      if (keyword.toLowerCase().contains(pattern)) {
        return true;
      }
    }

    return false;
  }

  String _getMatchType(String keyword, String medication, double score) {
    if (score >= 0.95) return 'exact';
    if (score >= 0.85) return 'starts_with';
    if (score >= 0.75) return 'contains';
    return 'fuzzy';
  }

  Future<Map<String, Map<String, dynamic>>> _getMedicationDetailsMap() async {
    final map = <String, Map<String, dynamic>>{};
    final allNames = EnhancedMedicationService.getAllLocalMedicationNames();

    for (var name in allNames.take(20)) { // Limit to first 20 for performance
      try {
        final details = await EnhancedMedicationService.getMedicationDetails(name);
        map[name.toLowerCase()] = details;
      } catch (e) {
        // Skip if error
      }
    }

    return map;
  }

  List<Map<String, dynamic>> _deduplicateAndSortMatches(List<Map<String, dynamic>> matches) {
    final uniqueMatches = <String, Map<String, dynamic>>{};

    for (var match in matches) {
      final name = match['name'] as String;
      final score = match['score'] as double;

      // Only keep best score for each medication
      if (!uniqueMatches.containsKey(name) || score > (uniqueMatches[name]!['score'] as double)) {
        uniqueMatches[name] = match;
      }
    }

    // Sort by score descending, take top results
    return uniqueMatches.values.toList()
      ..sort((a, b) => (b['score'] as double).compareTo(a['score'] as double))
      ..take(_maxResults).toList();
  }

  // ==================== TEST METHOD ====================

  Future<List<Map<String, dynamic>>> testWithText(String text) async {
    _debugPrint("=== TESTING WITH TEXT: '$text' ===");

    // Clean text
    final cleanedText = cleanExtractedText(text);
    _debugPrint("Cleaned text: '$cleanedText'");

    // Extract keywords
    final keywords = extractPotentialKeywords(cleanedText);
    if (keywords.isEmpty) {
      _debugPrint("No valid keywords extracted");
      return [];
    }

    _debugPrint("Keywords: $keywords");

    // Find matches
    final matches = await findMedicationMatches(keywords);
    _debugPrint("Matches found: ${matches.length}");

    if (matches.isEmpty) {
      _debugPrint("No matches found with current criteria");
      return [];
    }

    // Convert to search results
    final searchResults = <Map<String, dynamic>>[];

    for (var match in matches) {
      try {
        final name = match['name'] as String;
        _debugPrint("Getting details for: $name");
        final searchResultsList = await EnhancedMedicationService.searchMedications(name);

        for (var med in searchResultsList) {
          med['matchConfidence'] = match['score'];
          med['matchType'] = match['matchType'];
          med['source'] = 'test';
          searchResults.add(med);
        }
      } catch (e) {
        _debugPrint("Search error: $e");
      }
    }

    _debugPrint("Final results: ${searchResults.length}");
    return _removeDuplicates(searchResults);
  }

  // ==================== MAIN DETECTION PIPELINE ====================

  // CHANGED: Return type is now nullable
  Future<DetectionResult?> detectMedicationFromCamera() async {
    try {
      _debugPrint("=== STARTING DETECTION ===");

      // 1. Capture image
      final image = await pickImageFromCamera();
      if (image == null) {
        _debugPrint("User cancelled camera");
        return null; // Return null to indicate cancellation
      }

      _debugPrint("Image captured at ${image.path}");

      // 2. Extract text with OCR
      final rawText = await extractTextFromImage(File(image.path));
      if (rawText == null || rawText.isEmpty) {
        _debugPrint("No text detected in image");
        return DetectionResult.empty('No text detected in image');
      }

      _debugPrint("=== RAW OCR TEXT ===");
      _debugPrint(rawText);
      _debugPrint("=====================");

      // 3. Clean text
      final cleanedText = cleanExtractedText(rawText);
      _debugPrint("=== CLEANED TEXT ===");
      _debugPrint(cleanedText);
      _debugPrint("=====================");

      if (cleanedText.isEmpty) {
        _debugPrint("Cleaned text is empty");
        return DetectionResult.empty('No meaningful text extracted');
      }

      // 4. Extract keywords
      final keywords = extractPotentialKeywords(cleanedText);
      if (keywords.isEmpty) {
        _debugPrint("No valid keywords found");
        return DetectionResult.empty('No medication-like words detected');
      }

      _debugPrint("=== POTENTIAL KEYWORDS ===");
      _debugPrint(keywords.toString());
      _debugPrint("=====================");

      // 5. Find matches
      _debugPrint("=== SEARCHING FOR MATCHES ===");
      final matches = await findMedicationMatches(keywords);

      _debugPrint("=== FINAL RESULTS ===");
      _debugPrint("Total matches: ${matches.length}");

      for (var match in matches) {
        _debugPrint("  - ${match['name']} (${match['matchType']}, score: ${match['score'].toStringAsFixed(2)})");
      }

      if (matches.isEmpty) {
        _debugPrint("No medication matches found with current criteria");
        return DetectionResult.empty('No medication matches found');
      }

      return DetectionResult.success(
        rawText: rawText,
        cleanedText: cleanedText,
        matches: matches,
        imagePath: image.path,
      );

    } catch (e) {
      _debugPrint("Detection pipeline error: $e");
      return DetectionResult.empty('Error: ${e.toString()}');
    }
  }

  // CHANGED: Return type is now nullable
  Future<List<Map<String, dynamic>>?> detectAndSearchMedication() async {
    final result = await detectMedicationFromCamera();

    // Check if result is null (cancelled)
    if (result == null) {
      _debugPrint("Camera was cancelled by user");
      return null; // Return null to indicate cancellation
    }

    if (!result.success) {
      _debugPrint("Detection failed: ${result.errorMessage}");
      return [];
    }

    // Convert matches to search results
    final searchResults = <Map<String, dynamic>>[];

    for (var match in result.matches) {
      try {
        final name = match['name'] as String;
        _debugPrint("Searching for: $name");
        final searchResultsList = await EnhancedMedicationService.searchMedications(name);
        _debugPrint("Found ${searchResultsList.length} results for $name");

        for (var med in searchResultsList) {
          med['matchConfidence'] = match['score'];
          med['matchType'] = match['matchType'];
          med['source'] = 'camera_ocr';
          searchResults.add(med);
        }
      } catch (e) {
        _debugPrint("Search error for ${match['name']}: $e");
      }
    }

    _debugPrint("Total search results: ${searchResults.length}");
    return _removeDuplicates(searchResults);
  }

  List<Map<String, dynamic>> _removeDuplicates(List<Map<String, dynamic>> medications) {
    final seen = <String>{};
    final unique = <Map<String, dynamic>>[];

    for (var med in medications) {
      final name = med['name']?.toString().toLowerCase() ?? '';
      if (name.isNotEmpty && !seen.contains(name)) {
        seen.add(name);
        unique.add(med);
      }
    }

    // Sort by confidence
    unique.sort((a, b) {
      final confA = (a['matchConfidence'] as double?) ?? 0.0;
      final confB = (b['matchConfidence'] as double?) ?? 0.0;
      return confB.compareTo(confA);
    });

    return unique.take(_maxResults).toList();
  }

  // Debug helper
  void _debugPrint(String message) {
    if (_debugMode) {
      debugPrint("OCR DEBUG: $message");
    }
  }

  void dispose() {
    _textRecognizer.close();
  }
}

// ==================== SUPPORTING CLASSES ====================

class DetectionResult {
  final bool success;
  final String? errorMessage;
  final String? rawText;
  final String? cleanedText;
  final List<Map<String, dynamic>> matches;
  final String? imagePath;

  DetectionResult({
    required this.success,
    this.errorMessage,
    this.rawText,
    this.cleanedText,
    this.matches = const [],
    this.imagePath,
  });

  factory DetectionResult.empty(String message) {
    return DetectionResult(
      success: false,
      errorMessage: message,
      matches: [],
    );
  }

  factory DetectionResult.success({
    required String rawText,
    required String cleanedText,
    required List<Map<String, dynamic>> matches,
    String? imagePath,
  }) {
    return DetectionResult(
      success: true,
      rawText: rawText,
      cleanedText: cleanedText,
      matches: matches,
      imagePath: imagePath,
    );
  }
}