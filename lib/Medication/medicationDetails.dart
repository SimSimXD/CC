import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'medicationModel.dart';

class MedicationDetailPage extends StatefulWidget {
  final Medication medication;
  final VoidCallback onMedicationUpdated;
  const MedicationDetailPage({
    required this.medication,
    required this.onMedicationUpdated,
    Key? key,
  }) : super(key: key);

  @override
  State<MedicationDetailPage> createState() => _MedicationDetailPageState();
}

class _MedicationDetailPageState extends State<MedicationDetailPage> {
  late Medication _medication;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _medication = widget.medication;
    // If categories is null, initialize it as empty list
    if (_medication.categories == null) {
      _medication.categories = [];
    }
  }

  Future<void> _updateMedicationInFirebase() async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No user logged in");

      final medsCollection = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('medications');

      final medMap = _medication.toMap();
      medMap['intakeHistory'] = _medication.intakeHistory
          .map((dt) => Timestamp.fromDate(dt))
          .toList();

      // Make sure categories is stored as array in Firestore
      medMap['categories'] = _medication.categories;

      await medsCollection.doc(_medication.id).update(medMap);
      widget.onMedicationUpdated();
    } catch (e) {
      print("Error updating medication: $e");
      rethrow;
    }
  }
  Future<void> _updateStock(int newStock) async {
    setState(() {
      _medication.stock = newStock;
    });
    await _updateMedicationInFirebase();
  }

  void _toggleEditMode() {
    setState(() {
      _isEditing = !_isEditing;
    });
  }

  void _saveChanges() async {
    await _updateMedicationInFirebase();
    setState(() {
      _isEditing = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("${_medication.name} updated successfully"),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _cancelEdit() {
    setState(() {
      _medication = widget.medication;
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2E96B2),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 8),
          child: _buildModernBackButton(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8),
            child: Container(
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
              child: _isEditing
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.check_rounded,
                            color: Color(0xFF10B981),
                            size: 24,
                          ),
                          onPressed: _saveChanges,
                          tooltip: 'Save Changes',
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFFEF4444),
                            size: 24,
                          ),
                          onPressed: _cancelEdit,
                          tooltip: 'Cancel',
                        ),
                      ],
                    )
                  : IconButton(
                      icon: const Icon(
                        Icons.edit_note_rounded,
                        color: Color(0xFF2E96B2),
                        size: 24,
                      ),
                      onPressed: _toggleEditMode,
                      tooltip: 'Edit Medication',
                    ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 220),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF2E96B2), Color(0xFF2E96B2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFB),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 100, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildEditableField(
                        value: _medication.name,
                        onChanged: (value) =>
                            setState(() => _medication.name = value),
                        isEditing: _isEditing,
                        hintText: "Medication Name",
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1A),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      _buildEditableChip(
                        values: _medication.categories ?? [],  // Change to singular
                        onChanged: (newCategories) => setState(() => _medication.categories = newCategories),
                        isEditing: _isEditing,
                      ),
                      const SizedBox(height: 30),
                      Row(
                        children: [
                          Expanded(
                            child: _buildEditableInfoCard(
                              title: "Dosage",
                              value:
                                  "${_medication.dosageQuantity} ${_medication.dosageUnit}",
                              icon: Icons.water_drop_outlined,
                              accentColor: const Color(0xFF6366F1),
                              onTap: _isEditing
                                  ? () => _showDosageEditDialog(context)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildEditableInfoCard(
                              title: "Stock",
                              value: _medication.stock.toString(),
                              icon: Icons.inventory_2_outlined,
                              accentColor: const Color(0xFF8B5CF6),
                              onTap: _isEditing
                                  ? () => _showUpdateStockDialog(context)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildEditableInfoCard(
                              title: "Frequency",
                              value: _medication.frequency,
                              icon: Icons.access_time_rounded,
                              accentColor: const Color(0xFF10B981),
                              onTap: _isEditing
                                  ? () => _showFrequencyEditDialog(context)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildEditableInfoCard(
                              title: "Refill At",
                              value: _medication.refillThreshold.toString(),
                              icon: Icons.refresh_rounded,
                              accentColor: const Color(0xFFEC4899),
                              onTap: _isEditing
                                  ? () => _showRefillEditDialog(context)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if ((_medication.mealTiming != null && _medication.mealTiming!.isNotEmpty) ||
                          (_medication.duration != null && _medication.duration!.isNotEmpty) ||
                          _isEditing)
                        Row(
                          children: [
                            if (_medication.mealTiming != null && _medication.mealTiming!.isNotEmpty || _isEditing)
                              Expanded(
                                child: _buildEditableInfoCard(
                                  title: "Meal Timing",
                                  value: _medication.mealTiming ?? "Not set",
                                  icon: Icons.restaurant_rounded,
                                  accentColor: const Color(0xFF8B5CF6),
                                  onTap: _isEditing ? () => _showMealTimingEditDialog(context) : null,
                                ),
                              ),
                            if (_medication.mealTiming != null && _medication.mealTiming!.isNotEmpty || _isEditing)
                              const SizedBox(width: 16),
                            if (_medication.duration != null && _medication.duration!.isNotEmpty || _isEditing)
                              Expanded(
                                child: _buildEditableInfoCard(
                                  title: "Duration",
                                  value: _formatDuration(_medication.duration ?? {}),
                                  icon: Icons.calendar_today_rounded,
                                  accentColor: const Color(0xFFF59E0B),
                                  onTap: _isEditing ? () => _showDurationEditDialog(context) : null,
                                ),
                              ),
                            // If only one card is visible, add an empty Expanded to maintain layout
                            if ((_medication.mealTiming != null && _medication.mealTiming!.isNotEmpty || _isEditing) ^
                            (_medication.duration != null && _medication.duration!.isNotEmpty || _isEditing))
                              Expanded(child: Container()),
                          ],
                        ),
                      if ((_medication.mealTiming != null && _medication.mealTiming!.isNotEmpty) ||
                          (_medication.duration != null && _medication.duration!.isNotEmpty) ||
                          _isEditing)
                        const SizedBox(height: 16),
                      // Description Section - only show if description exists OR we're editing
                      if (_medication.description != null && _medication.description!.isNotEmpty || _isEditing) ...[
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 24,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2E96B2),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              "Description",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1A1A1A),
                                letterSpacing: -0.5,
                              ),
                            ),
                            if (_isEditing) ...[
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.edit, color: Color(0xFF2E96B2), size: 20),
                                onPressed: () => _showDescriptionEditDialog(context),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: _isEditing
                              ? TextField(
                            controller: TextEditingController(text: _medication.description ?? ''),
                            onChanged: (value) => setState(() => _medication.description = value),
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText: "Enter medication description...",
                              border: InputBorder.none,
                            ),
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[700],
                              height: 1.5,
                            ),
                          )
                              : Text(
                            _medication.description ?? "No description",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[700],
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 40),
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 24,
                            decoration: BoxDecoration(
                              color: const Color(0xFF2E96B2),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            "Intake History",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A1A),
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _medication.intakeHistory.isEmpty
                          ? _buildEmptyState()
                          : Column(
                              children: _medication.intakeHistory
                                  .asMap()
                                  .entries
                                  .map(
                                    (entry) => _buildModernTimelineItem(
                                      entry.value,
                                      entry.key ==
                                          _medication.intakeHistory.length - 1,
                                    ),
                                  )
                                  .toList(),
                            ),
                      const SizedBox(height: 40),
                      Center(
                        child: ElevatedButton(
                          onPressed: () => _showSuspendDialog(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF59E0B),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 48,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            "Suspend",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
                Positioned(
                  top: -140,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 230,
                      height: 230,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          Icons.medication_rounded,
                          size: 80,
                          color: const Color(0xFF2E96B2),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryEditDialog(BuildContext context, List<String> currentCategories, ValueChanged<List<String>> onChanged) {
    final List<String> defaultCategories = [
      "Supplement",
      "Diabetes",
      "Blood Pressure",
      "Cholesterol",
      "Pain Relief",
      "Antibiotic",
      "Allergy",
      "Mental Health",
      "Heart Condition",
      "Vitamins"
    ];

    List<String> selectedCategories = List.from(currentCategories);
    final customCategoryController = TextEditingController();
    final Set<String> allCategories = {...defaultCategories, ...currentCategories};

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Icon(Icons.category_rounded, color: const Color(0xFF2E96B2)),
                const SizedBox(width: 12),
                const Text(
                  "Select Categories",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Custom category input
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: customCategoryController,
                          decoration: const InputDecoration(
                            labelText: "Add custom category",
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.add_rounded, color: Color(0xFF2E96B2)),
                        onPressed: () {
                          final customCategory = customCategoryController.text.trim();
                          if (customCategory.isNotEmpty && !allCategories.contains(customCategory)) {
                            setDialogState(() {
                              allCategories.add(customCategory);
                              selectedCategories.add(customCategory);
                              customCategoryController.clear();
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Selected categories preview
                  if (selectedCategories.isNotEmpty) ...[
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: selectedCategories.map((category) {
                          return Chip(
                            label: Text(category),
                            deleteIcon: const Icon(Icons.close_rounded, size: 16),
                            onDeleted: () {
                              setDialogState(() {
                                selectedCategories.remove(category);
                              });
                            },
                            backgroundColor: const Color(0xFF2E96B2),
                            labelStyle: const TextStyle(color: Colors.white),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Categories list
                  Text(
                    "Available Categories:",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 200,
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: allCategories.toList().map((category) {
                          final isSelected = selectedCategories.contains(category);
                          return FilterChip(
                            label: Text(category),
                            selected: isSelected,
                            onSelected: (selected) {
                              setDialogState(() {
                                if (selected) {
                                  selectedCategories.add(category);
                                } else {
                                  selectedCategories.remove(category);
                                }
                              });
                            },
                            selectedColor: const Color(0xFF2E96B2),
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : const Color(0xFF2E96B2),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              // In the _showCategoryEditDialog, update the save button:
              // In the _showCategoryEditDialog, update the save button:
              ElevatedButton(
                onPressed: () async {
                  onChanged(selectedCategories);
                  // Save to Firebase
                  try {
                    await _updateMedicationInFirebase();
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Categories updated successfully"),
                        backgroundColor: Colors.green,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  } catch (e) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Error updating categories: $e"),
                        backgroundColor: Colors.red,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E96B2),
                ),
                child: const Text("Save Categories"),
              ),
            ],
          );
        },
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    final lowerCategory = category.toLowerCase();

    if (lowerCategory.contains('supplement') || lowerCategory.contains('vitamin')) {
      return Icons.nature_people_rounded;
    } else if (lowerCategory.contains('diabetes')) {
      return Icons.monitor_heart_rounded;
    } else if (lowerCategory.contains('blood pressure') || lowerCategory.contains('heart')) {
      return Icons.favorite_rounded;
    } else if (lowerCategory.contains('cholesterol')) {
      return Icons.water_drop_rounded;
    } else if (lowerCategory.contains('pain')) {
      return Icons.sick_rounded;
    } else if (lowerCategory.contains('antibiotic')) {
      return Icons.medical_services_rounded;
    } else if (lowerCategory.contains('allergy')) {
      return Icons.air_rounded;
    } else if (lowerCategory.contains('mental')) {
      return Icons.psychology_rounded;
    } else {
      return Icons.category_rounded;
    }
  }

  Widget _buildEditableField({
    required String value,
    required ValueChanged<String> onChanged,
    required bool isEditing,
    String? hintText,
    TextStyle? style,
    TextAlign? textAlign,
  }) {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (isEditing)
          TextField(
            controller: TextEditingController(text: value),
            onChanged: onChanged,
            textAlign: textAlign ?? TextAlign.center,
            style: style,
            decoration: InputDecoration(
              hintText: hintText,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          )
        else
          Text(value, style: style, textAlign: textAlign),

        if (isEditing)
          Positioned(
            right: 0,
            child: GestureDetector(
              onTap: () => _showNameEditDialog(context),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.edit, size: 16, color: Color(0xFF2E96B2)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEditableChip({
    required List<String> values,
    required ValueChanged<List<String>> onChanged,
    required bool isEditing,
  }) {
    return isEditing
        ? Stack(
      alignment: Alignment.center,
      children: [
        GestureDetector(
          onTap: () => _showCategoryEditDialog(context, values, onChanged),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE0E7FF),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: const Color(0xFF2E96B2).withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (values.isEmpty)
                  Text(
                    "Select Categories",
                    style: TextStyle(
                      color: const Color(0xFF2E96B2).withOpacity(0.7),
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    children: values.take(2).map((category) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E96B2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          category,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                if (values.length > 2)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E96B2).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '+${values.length - 2}',
                      style: const TextStyle(
                        color: Color(0xFF2E96B2),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_drop_down_rounded,
                  color: Color(0xFF2E96B2),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 8,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.edit, size: 16, color: Color(0xFF2E96B2)),
          ),
        ),
      ],
    )
        : values.isEmpty
        ? Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE0E7FF).withOpacity(0.5),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        "No categories",
        style: TextStyle(
          color: const Color(0xFF2E96B2).withOpacity(0.7),
          fontWeight: FontWeight.w600,
        ),
      ),
    )
        : Wrap(
      spacing: 8,
      children: values.map((category) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFE0E7FF),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            category,
            style: const TextStyle(
              color: Color(0xFF2E96B2),
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEditableInfoCard({
    required String title,
    required String value,
    required IconData icon,
    required Color accentColor,
    VoidCallback? onTap,
  }) {
    return Stack(
      children: [
        Container(
          height:170,
          width: 200,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[600],
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
        if (onTap != null)
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(Icons.edit, size: 16, color: accentColor),
              ),
            ),
          ),
      ],
    );
  }

  void _showNameEditDialog(BuildContext context) {
    final nameController = TextEditingController(text: _medication.name);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.medication_rounded, color: const Color(0xFF2E96B2)),
            const SizedBox(width: 12),
            const Text("Edit Medication Name", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: "Medication Name",
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isNotEmpty) {
                setState(() {
                  _medication.name = nameController.text.trim();
                });
                // Save to Firebase
                try {
                  await _updateMedicationInFirebase();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Name updated to ${nameController.text}"),
                      backgroundColor: Colors.green,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                } catch (e) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Error updating name: $e"),
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E96B2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text("Save Name"),
          ),
        ],
      ),
    );
  }

  void _showDosageEditDialog(BuildContext context) {
    final dosageQuantityController = TextEditingController(text: _medication.dosageQuantity.toString());
    final dosageUnitController = TextEditingController(text: _medication.dosageUnit);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.water_drop_outlined, color: const Color(0xFF2E96B2)),
            const SizedBox(width: 12),
            const Text("Edit Dosage", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dosageQuantityController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Dosage Quantity"),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: dosageUnitController,
              decoration: const InputDecoration(labelText: "Dosage Unit (e.g., tablets, mg)"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _medication.dosageQuantity = int.tryParse(dosageQuantityController.text) ?? _medication.dosageQuantity;
                _medication.dosageUnit = dosageUnitController.text;
              });
              // Save to Firebase
              try {
                await _updateMedicationInFirebase();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Dosage updated successfully"),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error updating dosage: $e"),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E96B2)),
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showFrequencyEditDialog(BuildContext context) {
    final frequencyController = TextEditingController(text: _medication.frequency);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.access_time_rounded, color: const Color(0xFF2E96B2)),
            const SizedBox(width: 12),
            const Text("Edit Frequency", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: TextField(
          controller: frequencyController,
          decoration: const InputDecoration(labelText: "Frequency (e.g., Once daily, Twice daily)"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _medication.frequency = frequencyController.text;
              });
              // Save to Firebase
              try {
                await _updateMedicationInFirebase();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Frequency updated successfully"),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error updating frequency: $e"),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E96B2)),
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showRefillEditDialog(BuildContext context) {
    final refillController = TextEditingController(
      text: _medication.refillThreshold.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.refresh_rounded, color: const Color(0xFF2E96B2)),
            const SizedBox(width: 12),
            const Text(
              "Edit Refill Threshold",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: TextField(
          controller: refillController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: "Refill Threshold"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _medication.refillThreshold =
                    int.tryParse(refillController.text) ??
                        _medication.refillThreshold;
              });
              // Save to Firebase
              try {
                await _updateMedicationInFirebase();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Refill threshold updated successfully"),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error updating refill threshold: $e"),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E96B2),
            ),
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showMealTimingEditDialog(BuildContext context) {
    final mealTimingController = TextEditingController(
      text: _medication.mealTiming,
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.restaurant_rounded, color: const Color(0xFF2E96B2)),
            const SizedBox(width: 12),
            const Text(
              "Edit Meal Timing",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: TextField(
          controller: mealTimingController,
          decoration: const InputDecoration(
            labelText: "Meal Timing (e.g., Before meals, After meals)",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _medication.mealTiming = mealTimingController.text;
              });
              // Save to Firebase
              try {
                await _updateMedicationInFirebase();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Meal timing updated successfully"),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error updating meal timing: $e"),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E96B2),
            ),
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showDurationEditDialog(BuildContext context) {
    final durationTypeController = TextEditingController(
      text: _medication.duration?['type'] ?? '',
    );
    final durationValueController = TextEditingController(
      text: _medication.duration?['value']?.toString() ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.calendar_today_rounded, color: const Color(0xFF2E96B2)),
            const SizedBox(width: 12),
            const Text(
              "Edit Duration",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: durationTypeController,
              decoration: const InputDecoration(
                labelText: "Duration Type (e.g., days, weeks, months)",
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: durationValueController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Duration Value"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _medication.duration = {
                  'type': durationTypeController.text,
                  'value': int.tryParse(durationValueController.text),
                };
              });
              // Save to Firebase
              try {
                await _updateMedicationInFirebase();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Duration updated successfully"),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error updating duration: $e"),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E96B2),
            ),
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showDescriptionEditDialog(BuildContext context) {
    final descriptionController = TextEditingController(
      text: _medication.description ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.description, color: const Color(0xFF2E96B2)),
            const SizedBox(width: 12),
            const Text(
              "Edit Description",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: TextField(
          controller: descriptionController,
          maxLines: 5,
          decoration: const InputDecoration(labelText: "Description"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _medication.description = descriptionController.text.isEmpty
                    ? null
                    : descriptionController.text;
              });
              // Save to Firebase
              try {
                await _updateMedicationInFirebase();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Description updated successfully"),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Error updating description: $e"),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E96B2),
            ),
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showUpdateStockDialog(BuildContext context) {
    final stockController = TextEditingController(
      text: _medication.stock.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: Color(0xFFF59E0B),
              ),
            ),
            const SizedBox(width: 12),
            const Text("Update Stock", style: TextStyle(fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Enter the current stock level for ${_medication.name}",
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: stockController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration( // Remove const to allow dynamic properties
                labelText: "Stock Quantity",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300), // Add explicit border color
                ),
                enabledBorder: OutlineInputBorder( // Add for enabled state
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder( // Add for focused state
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2E96B2), width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E96B2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              final newStock =
                  int.tryParse(stockController.text) ?? _medication.stock;
              await _updateStock(newStock);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Stock updated to $newStock"),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  void _showSuspendDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.pause_circle_outline_rounded,
                  size: 40,
                  color: const Color(0xFFF59E0B),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Suspend Medication?",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          content: const Text(
            "This will temporarily pause all reminders and tracking for this medication. You can resume it anytime.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text("Cancel"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${_medication.name} suspended'),
                          backgroundColor: const Color(0xFFF59E0B),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text("Suspend"),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildModernBackButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pop(context),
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

  Widget _buildModernTimelineItem(DateTime t, bool isLast) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2E96B2), Color(0xFF1E7A8F)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2E96B2).withOpacity(0.3),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 55,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF2E96B2).withOpacity(0.3),
                        Colors.grey.withOpacity(0.1),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.grey.withOpacity(0.1),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E96B2).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: const Color(0xFF2E96B2),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "${t.day}/${t.month}/${t.year}",
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "${t.hour}:${t.minute.toString().padLeft(2, '0')}",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withOpacity(0.1), width: 1),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.history_rounded,
              size: 50,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "No intake recorded yet",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Tap the button below to add your first intake",
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _formatDuration(Map<String, dynamic> duration) {
    if (duration['type'] == 'days') {
      return '${duration['value']} days';
    } else if (duration['type'] == 'weeks') {
      return '${duration['value']} weeks';
    } else if (duration['type'] == 'months') {
      return '${duration['value']} months';
    } else if (duration['type'] == 'ongoing') {
      return 'Ongoing';
    }
    return 'Not set';
  }
}
