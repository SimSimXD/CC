import 'package:flutter/material.dart';
import 'medicationModel.dart';

class EditMedicationPage extends StatefulWidget {
  final Medication medication;
  final Function(Medication) onSave;

  const EditMedicationPage({required this.medication, required this.onSave, Key? key}) : super(key: key);

  @override
  State<EditMedicationPage> createState() => _EditMedicationPageState();
}

class _EditMedicationPageState extends State<EditMedicationPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _dosageController;
  late TextEditingController _stockController;
  late TextEditingController _refillController;
  late TextEditingController _categoryController;
  late TextEditingController _instructionsController;
  late TextEditingController _sideEffectsController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.medication.name);
    _dosageController = TextEditingController(text: widget.medication.dosageQuantity.toString());
    _stockController = TextEditingController(text: widget.medication.stock.toString());
    _refillController = TextEditingController(text: widget.medication.refillThreshold.toString());
    _categoryController = TextEditingController(text: widget.medication.category);
    _instructionsController = TextEditingController(text: widget.medication.description ?? '');
    _sideEffectsController = TextEditingController(); // optional, can be empty
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _stockController.dispose();
    _refillController.dispose();
    _categoryController.dispose();
    _instructionsController.dispose();
    _sideEffectsController.dispose();
    super.dispose();
  }

  void _saveMedication() {
    if (_formKey.currentState!.validate()) {
      final updatedMed = Medication(
        id: widget.medication.id,
        name: _nameController.text.trim(),
        dosageQuantity: int.tryParse(_dosageController.text) ?? widget.medication.dosageQuantity,
        dosageUnit: widget.medication.dosageUnit,       // reuse old value
        frequency: widget.medication.frequency,         // reuse old value
        mealTiming: widget.medication.mealTiming,       // reuse old value
        duration: widget.medication.duration,           // reuse old value
        stock: int.tryParse(_stockController.text) ?? widget.medication.stock,
        refillThreshold: int.tryParse(_refillController.text) ?? widget.medication.refillThreshold,
        category: _categoryController.text.trim(),
        intakeHistory: widget.medication.intakeHistory,
        description: _instructionsController.text.trim(),
        icon: widget.medication.icon,
        color: widget.medication.color,
        imagePath: widget.medication.imagePath,
      );

      widget.onSave(updatedMed);
      Navigator.pop(context);
    }
  }

  Widget _buildTextField(String label, TextEditingController controller,
      {TextInputType keyboardType = TextInputType.text, String? Function(String?)? validator, bool multiline = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: multiline ? null : 1,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: validator,
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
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
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        title: const Text('Edit Medication', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF2E96B2),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionHeader("Basic Info"),
              _buildTextField(
                "Medication Name",
                _nameController,
                validator: (v) => v!.isEmpty ? 'Enter medication name' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                "Dosage Quantity",
                _dosageController,
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? 'Enter dosage quantity' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField("Category (optional)", _categoryController),
              const SizedBox(height: 24),

              _buildSectionHeader("Inventory"),
              _buildTextField(
                "Current Stock",
                _stockController,
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? 'Enter stock' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                "Refill Threshold",
                _refillController,
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? 'Enter threshold' : null,
              ),
              const SizedBox(height: 24),

              _buildSectionHeader("Additional Info"),
              _buildTextField(
                "Instructions / Notes",
                _instructionsController,
                multiline: true,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                "Side Effects / Warnings",
                _sideEffectsController,
                multiline: true,
              ),
              const SizedBox(height: 32),

              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveMedication,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E96B2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("Save Changes", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
