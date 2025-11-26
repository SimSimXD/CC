import 'package:flutter/material.dart';
import 'addCategory.dart';
import '../medicationModel.dart';

class MedFormPage extends StatefulWidget {
  final Medication medication;

  const MedFormPage({super.key, required this.medication}); // <- require it

  @override
  State<MedFormPage> createState() => _MedFormPageState();
}

class _MedFormPageState extends State<MedFormPage> {
  final TextEditingController searchCtrl = TextEditingController();

  // Original list of forms
  List<String> forms = ['Pill', 'Injection', 'Solution (fluid)', 'Syrup', 'Tablet'];
  List<String> filteredForms = [];

  @override
  void initState() {
    super.initState();
    filteredForms = List.from(forms);

    // Listen to search changes
    searchCtrl.addListener(() {
      final query = searchCtrl.text.toLowerCase();
      setState(() {
        filteredForms = forms
            .where((form) => form.toLowerCase().contains(query))
            .toList();
      });
    });
  }

  // Add new form and show success message
  void _addNewForm(String newForm) {
    if (newForm.isNotEmpty && !forms.contains(newForm)) {
      setState(() {
        forms.add(newForm);
        filteredForms = List.from(forms);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully added "$newForm"!'),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.green,
        ),
      );

      Future.delayed(const Duration(seconds: 2), () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => MedCategoryPage(medication: widget.medication)),
        );
      });
    }
  }

  // Build list with matching icons
  Widget buildList() {
    final query = searchCtrl.text.trim();

    // Map each form to a matching icon
    Map<String, IconData> formIcons = {
      'Pill': Icons.local_hospital,
      'Injection': Icons.healing,
      'Solution (fluid)': Icons.science,
      'Syrup': Icons.local_drink,
      'Tablet': Icons.medication,
    };

    if (query.isNotEmpty && filteredForms.isEmpty) {
      // No match, show option to add new
      return ListTile(
        leading: const Icon(Icons.add),
        title: Text('Add "$query"'),
        onTap: () => _addNewForm(query),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: filteredForms.length,
      itemBuilder: (context, index) {
        final form = filteredForms[index];
        final icon = formIcons[form] ?? Icons.medical_services_outlined;

        return Column(
          children: [
            ListTile(
              leading: Icon(icon, color: Colors.grey),
              title: Text(form),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => MedCategoryPage(medication: widget.medication)),
                );
              },
            ),
            Divider(
              color: Colors.grey.shade300,
              thickness: 1,
              height: 2.5,
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Blue background
          Container(
            height: 250,
            width: double.infinity,
            color: const Color(0xFF2E96B2),
          ),
          SafeArea(
            child: Column(
              children: [
                // Header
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
                            style: TextStyle(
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
                        "What Form is this Med?",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // White container
                Expanded(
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
                          // Search bar
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade300),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.search),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: searchCtrl,
                                      decoration: const InputDecoration(
                                        hintText: "Search or Add Med Form",
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Form list
                          Expanded(child: buildList()),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
