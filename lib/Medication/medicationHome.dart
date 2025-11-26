import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../home.dart';
import 'medicationDetails.dart';
import 'medicationManagement/addName.dart';
import 'medicationModel.dart';
import '../services/firebase_service.dart'; // Import your Firebase service

class MedicationHomePage extends StatefulWidget {
  @override
  State<MedicationHomePage> createState() => _MedicationHomePageState();
}

class _MedicationHomePageState extends State<MedicationHomePage> {
  List<Medication> _medications = [];
  bool _isLoading = true;
  String searchQuery = "";
  String selectedCategory = "All";

  // Define medication categories
  final List<String> categories = [
    "All",
    "Pain Relief",
    "Antibiotics",
    "Vitamins",
    "Heart & BP",
    "Diabetes",
    "Other"
  ];

  @override
  void initState() {
    super.initState();
    _loadMedications();
  }

  Future<void> _loadMedications() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final medications = await getMedicationsFromFirebase();
      setState(() {
        _medications = medications;
        _isLoading = false;
      });
    } catch (e) {
      print("Error loading medications: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteMedication(String medicationId) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No user logged in");

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('medications')
          .doc(medicationId)
          .delete();

      // Reload medications after deletion
      await _loadMedications();
    } catch (e) {
      print("Error deleting medication: $e");
      rethrow;
    }
  }

  // Category icons
  IconData getCategoryIcon(String category) {
    switch (category) {
      case "Pain Relief":
        return Icons.healing;
      case "Antibiotics":
        return Icons.vaccines;
      case "Vitamins":
        return Icons.energy_savings_leaf;
      case "Heart & BP":
        return Icons.favorite;
      case "Diabetes":
        return Icons.water_drop;
      default:
        return Icons.medication;
    }
  }

  // Category colors
  Color getCategoryColor(String category) {
    switch (category) {
      case "Pain Relief":
        return Color(0xFFFF6B6B);
      case "Antibiotics":
        return Color(0xFF4ECDC4);
      case "Vitamins":
        return Color(0xFFFFE66D);
      case "Heart & BP":
        return Color(0xFFFF6B9D);
      case "Diabetes":
        return Color(0xFF95E1D3);
      default:
        return Color(0xFF2E96B2);
    }
  }

  // Enhanced search function that searches both name and category
  List<Medication> searchMedications(String query) {
    if (query.isEmpty) {
      return _medications;
    }

    final lowercaseQuery = query.toLowerCase();

    return _medications.where((med) {
      // Search in medication name
      final nameMatch = med.name.toLowerCase().contains(lowercaseQuery);

      // Search in category name
      final categoryMatch = med.category?.toLowerCase().contains(lowercaseQuery) ?? false;

      // Also check if query matches common category keywords
      final categoryKeywordsMatch = _matchesCategoryKeywords(med.category, lowercaseQuery);

      return nameMatch || categoryMatch || categoryKeywordsMatch;
    }).toList();
  }

  // Helper function to match category keywords
  bool _matchesCategoryKeywords(String? category, String query) {
    if (category == null) return false;

    final categoryMap = {
      "diabetes": ["diabetes", "sugar", "glucose", "metformin", "insulin"],
      "pain relief": ["pain", "relief", "headache", "ache", "ibuprofen", "aspirin"],
      "antibiotics": ["antibiotics", "infection", "bacterial", "amoxicillin"],
      "vitamins": ["vitamins", "vitamin", "supplement", "health"],
      "heart & bp": ["heart", "blood pressure", "bp", "pressure", "cardio"],
    };

    final categoryLower = category.toLowerCase();
    final keywords = categoryMap[categoryLower];

    if (keywords != null) {
      return keywords.any((keyword) => keyword.contains(query) || query.contains(keyword));
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    var meds = searchMedications(searchQuery);

    // Apply category filter to search results
    if (selectedCategory != "All") {
      meds = meds.where((med) =>
      med.category == selectedCategory ||
          (med.category == null && selectedCategory == "Other")
      ).toList();
    }

    // Calculate statistics
    final totalMeds = _medications.length;
    final lowStockCount = _medications.where((m) =>
    m.stock <= m.refillThreshold
    ).length;

    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      body: Column(
        children: [
          // MODERN HEADER
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2E96B2), Color(0xFF3AA8C6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF2E96B2).withOpacity(0.3),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Bar
                    Row(
                      children: [
                        // Modern Back Button
                        _buildModernBackButton(),
                        Spacer(),
                        Text(
                          "My Medications",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Spacer(),
                        // Refresh Button
                        _buildRefreshButton(),
                        SizedBox(width: 8),
                        // Modern Report Button
                        _buildModernReportButton(),
                      ],
                    ),
                    SizedBox(height: 24),

                    // Statistics Cards
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.medication_liquid,
                            count: totalMeds.toString(),
                            label: "Total",
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.warning_amber_rounded,
                            count: lowStockCount.toString(),
                            label: "Low Stock",
                            color: lowStockCount > 0
                                ? Colors.orange[100]!
                                : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Loading Indicator
          if (_isLoading)
            LinearProgressIndicator(
              backgroundColor: Color(0xFF2E96B2).withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2E96B2)),
            ),

          // SEARCH BAR
          Container(
            margin: EdgeInsets.fromLTRB(24, 20, 24, 16),
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search medications or categories...",
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: Color(0xFF2E96B2),
                  size: 28,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                  icon: Icon(
                    Icons.clear_rounded,
                    color: Colors.grey[400],
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      searchQuery = "";
                    });
                  },
                )
                    : null,
                border: InputBorder.none,
                hintStyle: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 16,
                ),
                contentPadding: EdgeInsets.symmetric(vertical: 16),
              ),
              onChanged: (v) => setState(() => searchQuery = v),
            ),
          ),

          // CATEGORY CHIPS
          Container(
            height: 50,
            margin: EdgeInsets.only(bottom: 16),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 20),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final isSelected = selectedCategory == category;

                return GestureDetector(
                  onTap: () => setState(() => selectedCategory = category),
                  child: Container(
                    margin: EdgeInsets.only(right: 12),
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(
                        colors: [Color(0xFF2E96B2), Color(0xFF3AA8C6)],
                      )
                          : null,
                      color: isSelected ? null : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? Color(0xFF2E96B2).withOpacity(0.3)
                              : Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          getCategoryIcon(category),
                          size: 20,
                          color: isSelected ? Colors.white : Color(0xFF2E96B2),
                        ),
                        SizedBox(width: 8),
                        Text(
                          category,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Color(0xFF2E96B2),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // RESULTS COUNT
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedCategory == "All"
                          ? "All Medications"
                          : selectedCategory,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    if (searchQuery.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Search: "$searchQuery"',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF2E96B2),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Color(0xFF2E96B2).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "${meds.length} ${meds.length == 1 ? 'item' : 'items'}",
                    style: TextStyle(
                      color: Color(0xFF2E96B2),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // MEDICATION LIST
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : meds.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              itemCount: meds.length,
              itemBuilder: (context, index) {
                final med = meds[index];
                final lowStock = med.stock <= med.refillThreshold;
                final criticalStock = med.stock <= (med.refillThreshold * 0.5);

                return Container(
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 15,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MedicationDetailPage(
                              medication: med,
                              onMedicationUpdated: _loadMedications,
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Row(
                          children: [
                            // Icon Container
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: lowStock
                                      ? [Colors.redAccent, Colors.orangeAccent]
                                      : [
                                    getCategoryColor(med.category ?? "Other"),
                                    getCategoryColor(med.category ?? "Other").withOpacity(0.7),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Icon(
                                getCategoryIcon(med.category ?? "Other"),
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                            SizedBox(width: 16),

                            // Content
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    med.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: Colors.grey[800],
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    med.dosage,
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.inventory_2_outlined,
                                        size: 16,
                                        color: Colors.grey[500],
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        "Stock: ${med.stock}",
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      SizedBox(width: 12),
                                      if (lowStock)
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: criticalStock
                                                ? Colors.red[50]
                                                : Colors.orange[50],
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: criticalStock
                                                  ? Colors.red.withOpacity(0.3)
                                                  : Colors.orange.withOpacity(0.3),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.warning_amber_rounded,
                                                size: 12,
                                                color: criticalStock
                                                    ? Colors.red
                                                    : Colors.orange,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                criticalStock ? "Critical" : "Low",
                                                style: TextStyle(
                                                  color: criticalStock
                                                      ? Colors.red
                                                      : Colors.orange,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                  // Show category tag
                                  if (searchQuery.isNotEmpty && med.category?.toLowerCase().contains(searchQuery.toLowerCase()) == true)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Color(0xFF2E96B2).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          "Category: ${med.category}",
                                          style: TextStyle(
                                            color: Color(0xFF2E96B2),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),

                            // Delete Button
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: IconButton(
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.red[400],
                                  size: 22,
                                ),
                                onPressed: () => _showDeleteDialog(med),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),

      // FLOATING ACTION BUTTON
      floatingActionButton: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2E96B2), Color(0xFF3AA8C6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(34),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF2E96B2).withOpacity(0.4),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(34),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AddMedicationNamePage()),
              );
              // Reload medications after adding new one
              await _loadMedications();
            },
            child: Icon(
              Icons.add_rounded,
              size: 36,
              color: Colors.white,
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  // Modern Back Button Widget
  Widget _buildModernBackButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomePage()),
        ),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1A1A1A),
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  // Refresh Button Widget
  Widget _buildRefreshButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _loadMedications,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.refresh_rounded,
              color: Color(0xFF2E96B2),
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  // Modern Report Button Widget
  Widget _buildModernReportButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          _showSummaryReport(context);
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.analytics_outlined,
              color: Color(0xFF2E96B2),
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  void _showSummaryReport(BuildContext context) {
    final totalMeds = _medications.length;
    final lowStockCount = _medications.where((m) => m.stock <= m.refillThreshold).length;
    final criticalStockCount = _medications.where((m) => m.stock <= (m.refillThreshold * 0.5)).length;

    // Calculate category distribution
    final categoryCounts = <String, int>{};
    for (final med in _medications) {
      final category = med.category ?? "Other";
      categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E96B2).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.analytics_rounded,
                        color: Color(0xFF2E96B2),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "Medication Summary",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Quick Stats
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryStat(
                        value: totalMeds.toString(),
                        label: "Total Medications",
                        color: Color(0xFF2E96B2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryStat(
                        value: lowStockCount.toString(),
                        label: "Low Stock",
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryStat(
                        value: criticalStockCount.toString(),
                        label: "Critical Stock",
                        color: Color(0xFFFF6B6B),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryStat(
                        value: "${_medications.fold(0, (sum, med) => sum + med.stock)}",
                        label: "Total Stock",
                        color: Color(0xFF4ECDC4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Category Distribution
                const Text(
                  "Category Distribution",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 12),
                ...categoryCounts.entries.map((entry) =>
                    _buildCategoryRow(entry.key, entry.value, totalMeds)
                ).toList(),

                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E96B2),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text("Close Summary"),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryStat({
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color.withOpacity(0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryRow(String category, int count, int total) {
    final percentage = (count / total * 100).toStringAsFixed(1);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: getCategoryColor(category).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              getCategoryIcon(category),
              size: 16,
              color: getCategoryColor(category),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              category,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ),
          Text(
            "$count ($percentage%)",
            style: TextStyle(
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String count,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Color(0xFF2E96B2).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Color(0xFF2E96B2), size: 24),
          ),
          SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                count,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: Color(0xFF2E96B2),
          ),
          SizedBox(height: 16),
          Text(
            "Loading medications...",
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Color(0xFF2E96B2).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.medication_outlined,
              size: 60,
              color: Color(0xFF2E96B2).withOpacity(0.5),
            ),
          ),
          SizedBox(height: 24),
          Text(
            searchQuery.isNotEmpty || selectedCategory != "All"
                ? "No medications found"
                : "No medications yet",
            style: TextStyle(
              fontSize: 20,
              color: Colors.grey[700],
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            searchQuery.isNotEmpty || selectedCategory != "All"
                ? "Try adjusting your search or filter"
                : "Tap the + button to add your first medication",
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          if (searchQuery.isNotEmpty || selectedCategory != "All")
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    searchQuery = "";
                    selectedCategory = "All";
                  });
                },
                icon: Icon(Icons.clear_all, color: Color(0xFF2E96B2)),
                label: Text(
                  "Clear filters",
                  style: TextStyle(color: Color(0xFF2E96B2)),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Color(0xFF2E96B2).withOpacity(0.1),
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showDeleteDialog(Medication med) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.delete_outline_rounded, color: Colors.red),
            ),
            SizedBox(width: 12),
            Text(
              "Delete Medication",
              style: TextStyle(fontSize: 18),
            ),
          ],
        ),
        content: Text(
          "Are you sure you want to delete ${med.name}? This action cannot be undone.",
          style: TextStyle(color: Colors.grey[600]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Cancel",
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              try {
                await _deleteMedication(med.id);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("${med.name} deleted successfully"),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Failed to delete medication"),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: Text("Delete"),
          ),
        ],
      ),
    );
  }
}