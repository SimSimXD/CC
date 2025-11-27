import 'package:flutter/material.dart';
import '../medicationModel.dart';
import 'addDosage.dart';

class MedCategoryPage extends StatefulWidget {
  final Medication medication;

  const MedCategoryPage({super.key, required this.medication});

  @override
  State<MedCategoryPage> createState() => _MedCategoryPageState();
}

class _MedCategoryPageState extends State<MedCategoryPage> {
  final TextEditingController searchCtrl = TextEditingController();

  // Original list of categories
  List<String> categories = ['Supplement', 'Morning', 'Allergy', 'Diabetes'];
  List<String> filteredCategories = [];

  // Track selected categories
  List<String> selectedCategories = [];

  @override
  void initState() {
    super.initState();
    filteredCategories = List.from(categories);

    // Listen to search changes
    searchCtrl.addListener(() {
      final query = searchCtrl.text.toLowerCase();
      setState(() {
        filteredCategories = categories
            .where((cat) => cat.toLowerCase().contains(query))
            .toList();
      });
    });
  }

  // Add new category
  void _addNewCategory(String newCategory) {
    if (newCategory.isNotEmpty && !categories.contains(newCategory)) {
      setState(() {
        categories.add(newCategory);
        filteredCategories = List.from(categories);
        searchCtrl.text = '';
        selectedCategories.add(newCategory); // select it automatically
      });
    }
  }

  // Toggle category selection
  void _toggleCategory(String category) {
    setState(() {
      if (selectedCategories.contains(category)) {
        selectedCategories.remove(category);
      } else {
        selectedCategories.add(category);
      }
    });
  }

  // Navigate to next page
  void _goNext() {
    widget.medication.categories = selectedCategories; // assign all selected
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MedDosagePage(medication: widget.medication),
      ),
    );
  }

  // Build the category list
  Widget buildList() {
    final query = searchCtrl.text.trim();

    // If user typed something and no match found
    if (query.isNotEmpty && filteredCategories.isEmpty) {
      return ListTile(
        leading: const Icon(Icons.add),
        title: Text('Add "$query"'),
        onTap: () => _addNewCategory(query),
      );
    }

    // Show filtered categories
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: filteredCategories.length,
      itemBuilder: (context, index) {
        final title = filteredCategories[index];
        final isSelected = selectedCategories.contains(title);

        return InkWell(
          onTap: () => _toggleCategory(title), // toggle selection
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.medical_services_outlined),
                title: Text(title),
                trailing: isSelected
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : null,
              ),
              Divider(
                color: Colors.grey.shade300,
                thickness: 1,
                height: 2.5,
              ),
            ],
          ),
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
                  padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
                        "What are you taking for?",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // White container for content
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
                          // Search box
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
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
                                  const Icon(Icons.search, color: Colors.grey),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: searchCtrl,
                                      decoration: const InputDecoration(
                                        hintText:
                                        "Search or Add Medication Category",
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Category list
                          Expanded(child: buildList()),

                          // Next button
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: ElevatedButton(
                              onPressed:
                              selectedCategories.isNotEmpty ? _goNext : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2E96B2),
                                minimumSize: const Size.fromHeight(50),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Next',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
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
