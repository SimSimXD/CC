import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import '../../services/firebase_service.dart';
import '../medicationHome.dart';
import '../medicationModel.dart';

class MedReviewPage extends StatefulWidget {
  final Medication medication;

  const MedReviewPage({super.key, required this.medication});

  @override
  State<MedReviewPage> createState() => _MedReviewPageState();
}

class _MedReviewPageState extends State<MedReviewPage> {
  bool _isSaving = false;

  Future<void> _saveAndNavigate() async {
    setState(() => _isSaving = true);
    try {
      await FirebaseService.saveMedicationToFirebase(widget.medication);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Medication added successfully!"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );

      // Wait a bit to show success message
      await Future.delayed(const Duration(seconds: 1));

      if (!mounted) return;
      
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => MedicationHomePage()),
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error saving medication: $e"),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  // Helper method to get IconData
  IconData _getIconFromCodePoint(int? codePoint) {
    if (codePoint == null) return Icons.medication;
    try {
      return IconData(codePoint, fontFamily: 'MaterialIcons');
    } catch (e) {
      return Icons.medication;
    }
  }

  // Helper method to get Color
  Color _getColorFromValue(int? colorValue) {
    if (colorValue == null) return const Color(0xFF2E96B2);
    try {
      return Color(colorValue);
    } catch (e) {
      return const Color(0xFF2E96B2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = const Color(0xFF2E96B2);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Blue Header Background
          Container(
            height: 250,
            width: double.infinity,
            color: themeColor,
          ),
          SafeArea(
            child: Column(
              children: [
                // Header Content
                Padding(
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
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(flex: 2),
                        ],
                      ),
                      const SizedBox(height: 45),
                      const Text(
                        "Confirm New Medication",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Please review the details below",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Content Card
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(30),
                        topRight: Radius.circular(30),
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(left: 24, top: 24, right: 24, bottom: 120),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildMedicationHeader(themeColor),
                          const SizedBox(height: 30),
                          _buildSectionTitle("Schedule & Dosage", themeColor),
                          const SizedBox(height: 16),
                          _buildInfoRow(Icons.access_time_rounded, "Frequency", widget.medication.frequency),
                          _buildInfoRow(Icons.restaurant_rounded, "Timing", widget.medication.mealTiming),
                          _buildInfoRow(Icons.medication_rounded, "Dosage", "${_formatDosageQuantity(widget.medication.dosageQuantity)} ${widget.medication.dosageUnit}"),
                          _buildInfoRow(Icons.calendar_today_rounded, "Duration", _formatDuration(widget.medication.duration)),
                          
                          const SizedBox(height: 30),
                          _buildSectionTitle("Inventory", themeColor),
                          const SizedBox(height: 16),
                          _buildInfoRow(
                            Icons.inventory_2_rounded, 
                            "Current Stock", 
                            "${widget.medication.stock} ${widget.medication.dosageUnit}",
                            onTap: () => _showEditStockDialog(),
                          ),
                          _buildInfoRow(
                            Icons.notifications_active_rounded, 
                            "Refill Alert", 
                            "When below ${widget.medication.refillThreshold} ${widget.medication.dosageUnit}",
                            onTap: () => _showEditRefillDialog(),
                          ),
                          
                          const SizedBox(height: 30),
                          if (widget.medication.categories.isNotEmpty) ...[
                            _buildSectionTitle("Categories", themeColor),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: widget.medication.categories.map((cat) => Chip(
                                label: Text(cat),
                                backgroundColor: themeColor.withOpacity(0.1),
                                labelStyle: TextStyle(color: themeColor, fontWeight: FontWeight.bold),
                              )).toList(),
                            ),
                            const SizedBox(height: 30),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Bottom Action Bar
          if (!_isSaving)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text("Edit", style: TextStyle(color: Colors.grey.shade700, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _saveAndNavigate,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: themeColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text("Confirm & Add", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
          // Loading Overlay
          if (_isSaving)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }



  Widget _buildMedicationHeader(Color color) {
    return Row(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: _getColorFromValue(widget.medication.color).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _getColorFromValue(widget.medication.color).withOpacity(0.3)),
          ),
          child: widget.medication.imagePath.isNotEmpty 
            ? ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.file(
                  File(widget.medication.imagePath),
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => Icon(_getIconFromCodePoint(widget.medication.icon), size: 40, color: _getColorFromValue(widget.medication.color)),
                ),
              )
            : Icon(_getIconFromCodePoint(widget.medication.icon), size: 40, color: _getColorFromValue(widget.medication.color)),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.medication.name,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 4),
              Text(
                widget.medication.dosageForm,
                style: TextStyle(fontSize: 16, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, Color color) {
    return Row(
      children: [
        Container(width: 4, height: 24, color: color),
        const SizedBox(width: 12),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.black87)),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.grey.shade600, size: 22),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                  Text(value, style: const TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.w600)),
                ],
              ),
              if (onTap != null) ...[
                const Spacer(),
                Icon(Icons.edit_rounded, size: 16, color: Colors.grey[400]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showEditStockDialog() {
    final controller = TextEditingController(text: widget.medication.stock.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Stock"),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: "Current Stock"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              setState(() {
                widget.medication.stock = int.tryParse(controller.text) ?? widget.medication.stock;
              });
              Navigator.pop(context);
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  void _showEditRefillDialog() {
    final controller = TextEditingController(text: widget.medication.refillThreshold.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Refill Threshold"),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: "Remind me when below"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              setState(() {
                widget.medication.refillThreshold = int.tryParse(controller.text) ?? widget.medication.refillThreshold;
              });
              Navigator.pop(context);
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  String _formatDosageQuantity(double quantity) {
    return quantity % 1 == 0 ? quantity.toInt().toString() : quantity.toString();
  }

  String _formatDuration(dynamic duration) {
    if (duration is Map) {
      if (duration['type'] == 'Ongoing') return 'Ongoing treatment';
      return "${duration['value']} ${duration['type']}";
    }
    return "Ongoing"; // Fallback
  }
}
