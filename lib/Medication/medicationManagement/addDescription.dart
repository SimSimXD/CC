import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'addRefillAlert.dart';
import '../medicationModel.dart';

class MedDescriptionPage extends StatefulWidget {
  final Medication medication;

  const MedDescriptionPage({super.key, required this.medication});

  @override
  State<MedDescriptionPage> createState() => _MedDescriptionPageState();
}

class _MedDescriptionPageState extends State<MedDescriptionPage> {
  final TextEditingController descriptionCtrl = TextEditingController();
  File? imageFile;
  final ImagePicker _picker = ImagePicker();

  final List<IconData> medicineIcons = [
    Icons.local_hospital,
    Icons.medical_services,
    Icons.healing,
    Icons.local_pharmacy,
  ];

  final List<Color> medicineColors = [
    Colors.blue,
    Colors.red,
    Colors.green,
    Colors.orange,
  ];

  IconData? selectedIcon;
  Color? selectedColor;
  bool _hasEnteredContent=false;

  void _checkIfContentEntered() {
    final hasContent = descriptionCtrl.text.trim().isNotEmpty ||
        imageFile != null ||
        selectedIcon != null ||
        selectedColor != null;

    if (_hasEnteredContent != hasContent) {
      setState(() {
        _hasEnteredContent = hasContent;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    descriptionCtrl.addListener(_checkIfContentEntered);
  }

  Future<void> pickImage(ImageSource source) async {
    final XFile? pickedFile =
    await _picker.pickImage(source: source, imageQuality: 70);

    if (pickedFile != null) {
      setState(() {
        imageFile = File(pickedFile.path);
      });
      _checkIfContentEntered();
    }
  }

  Widget iconSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Choose Icon",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: medicineIcons.map((icon) {
            bool isSelected = icon == selectedIcon;
            return GestureDetector(
              onTap: () {
                setState(() => selectedIcon = icon);
                _checkIfContentEntered();
              },
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.grey.shade300 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 28),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget colorSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Choose Color",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: medicineColors.map((color) {
            bool isSelected = color == selectedColor;
            return GestureDetector(
              onTap: () {
                setState(() => selectedColor = color);
                _checkIfContentEntered();
              },
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: isSelected
                      ? Border.all(width: 3, color: Colors.black)
                      : null,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  void saveToMedication() {
    widget.medication.description = descriptionCtrl.text;
    widget.medication.icon = selectedIcon?.codePoint;
    widget.medication.color = selectedColor?.value;

    if (imageFile != null) {
      widget.medication.imagePath = imageFile!.path;
    }
  }

  void _showValidationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("No Content Added"),
        content: const Text("Please add at least one item: description, photo, icon, or color before proceeding."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2E96B2),
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Container(
            height: 250,
            width: double.infinity,
            color: const Color(0xFF2E96B2),
          ),

          Column(
            children: [
              SafeArea(
                bottom: false,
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
                            widget.medication.name ?? "Medicine",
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
                        "Do you want to add description of this med?",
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

              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                  child: Container(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            iconSelector(),
                            const SizedBox(height: 16),
                            colorSelector(),
                            const SizedBox(height: 20),

                            // description field
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: TextField(
                                controller: descriptionCtrl,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                  hintText: "Enter description (optional)",
                                  border: InputBorder.none,
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // photo picker
                            GestureDetector(
                              onTap: () {
                                showModalBottomSheet(
                                  context: context,
                                  builder: (context) => SizedBox(
                                    height: 120,
                                    child: Column(
                                      children: [
                                        ListTile(
                                          leading: const Icon(Icons.camera_alt),
                                          title: const Text("Take Photo"),
                                          onTap: () {
                                            Navigator.pop(context);
                                            pickImage(ImageSource.camera);
                                          },
                                        ),
                                        ListTile(
                                          leading: const Icon(Icons.photo_library),
                                          title: const Text("Choose from Gallery"),
                                          onTap: () {
                                            Navigator.pop(context);
                                            pickImage(ImageSource.gallery);
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                height: 150,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade300),
                                  image: imageFile != null
                                      ? DecorationImage(
                                    image: FileImage(imageFile!),
                                    fit: BoxFit.cover,
                                  )
                                      : null,
                                ),
                                child: imageFile == null
                                    ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.camera_alt_outlined,
                                          size: 40, color: Colors.grey),
                                      const SizedBox(height: 10),
                                      const Text(
                                        "Take Photo or Upload",
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                                    : null,
                              ),
                            ),

                            const SizedBox(height: 30),

                            // Buttons row
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () {
                                      saveToMedication();
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => MedRefillPage(
                                            medication: widget.medication,
                                          ),
                                        ),
                                      );
                                    },
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: Color(0xFF2E96B2), width: 2),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: const Text(
                                      "Skip",
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Color(0xFF2E96B2),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _hasEnteredContent ? () {
                                      saveToMedication();
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => MedRefillPage(
                                            medication: widget.medication,
                                          ),
                                        ),
                                      );
                                    } : _showValidationDialog,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _hasEnteredContent 
                                          ? const Color(0xFF2E96B2) 
                                          : Colors.grey.shade400,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Text(
                                      "Next",
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: _hasEnteredContent ? Colors.white : Colors.grey.shade700,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 30),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
