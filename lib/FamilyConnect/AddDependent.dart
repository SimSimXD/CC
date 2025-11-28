import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddDependent extends StatefulWidget {
  const AddDependent({super.key});

  @override
  State<AddDependent> createState() => _AddDependentState();
}

class _AddDependentState extends State<AddDependent> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  String? _selectedGender;
  DateTime? _selectedDate;
  String? _selectedRelationship;
  String? _currentUserId;
  String? _currentUserEmail;
  bool _isLoading = false;

  static const Color primaryColor = Color(0xFF2E96B2);

  @override
  void initState() {
    super.initState();
    _getCurrentUser();
  }

  void _getCurrentUser() {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _currentUserId = user.uid;
        _currentUserEmail = user.email;
      });
    } else {
      // If no user, go back (or redirect)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  Future<void> _saveDependent() async {
    if (_currentUserId == null) {
      _showError('No user logged in. Please log in again.');
      return;
    }

    if (_firstNameController.text.trim().isEmpty) {
      _showError('Please enter first name');
      return;
    }
    if (_lastNameController.text.trim().isEmpty) {
      _showError('Please enter last name');
      return;
    }
    if (_selectedGender == null) {
      _showError('Please select gender');
      return;
    }
    if (_selectedDate == null) {
      _showError('Please select birth date');
      return;
    }
    if (_selectedRelationship == null) {
      _showError('Please select relationship');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Combine first and last name for DependentName
      String dependentName = '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}';

      final Map<String, dynamic> dependentData = {
        'DependentName': dependentName,  // Changed to DependentName
        'Gender': _selectedGender,        // Changed to Gender
        'DateOfBirth': _selectedDate!.toIso8601String(),  // Changed to DateOfBirth
        'Relationship': _selectedRelationship,  // Added Relationship
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': _currentUserId,
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .collection('dependents')
          .add(dependentData);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dependent added successfully!'), backgroundColor: Colors.green),
      );
      Navigator.pop(context);
    } catch (e) {
      _showError('Failed to save dependent. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showGenderBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              const Text('Select Gender', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Male'),
                onTap: () {
                  setState(() => _selectedGender = 'Male');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Female'),
                onTap: () {
                  setState(() => _selectedGender = 'Female');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Other'),
                onTap: () {
                  setState(() => _selectedGender = 'Other');
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _showRelationshipBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              const Text('Select Relationship', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Mother'),
                onTap: () {
                  setState(() => _selectedRelationship = 'Mother');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Father'),
                onTap: () {
                  setState(() => _selectedRelationship = 'Father');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Grandfather'),
                onTap: () {
                  setState(() => _selectedRelationship = 'Grandfather');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Grandmother'),
                onTap: () {
                  setState(() => _selectedRelationship = 'Grandmother');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Son'),
                onTap: () {
                  setState(() => _selectedRelationship = 'Son');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Daughter'),
                onTap: () {
                  setState(() => _selectedRelationship = 'Daughter');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Spouse'),
                onTap: () {
                  setState(() => _selectedRelationship = 'Spouse');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                title: const Text('Other'),
                onTap: () {
                  setState(() => _selectedRelationship = 'Other');
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      // Use Stack to create colored top and white card below with overlapping circle
      body: Stack(
        children: [
          // Top colored area
          Container(
            height: 200,
            color: primaryColor,
            padding: const EdgeInsets.only(top: 40, left: 20, right: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Back square button
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Icon(Icons.arrow_back, color: primaryColor),
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                // Title & subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SizedBox(height: 6),
                      Text(
                        'Add Dependent',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Manage meds for your family members',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // White card area below (rounded top)
          Positioned(
            top: 150,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 24), // 60 to leave space for avatar overlap
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Helper text (below avatar)
                    const SizedBox(height: 4),
                    const Text(
                      'Add a new family member to manage their medications',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                    const SizedBox(height: 24),

                    // First Name
                    _buildInputField(
                      iconAsset: null,
                      iconData: Icons.person,
                      hint: 'First Name',
                      controller: _firstNameController,
                    ),
                    const SizedBox(height: 16),

                    // Last Name
                    _buildInputField(
                      iconAsset: null,
                      iconData: Icons.person_outline,
                      hint: 'Last Name',
                      controller: _lastNameController,
                    ),
                    const SizedBox(height: 16),

                    // Gender
                    _buildSelectionField(
                      iconData: Icons.wc,
                      hint: 'Gender',
                      value: _selectedGender,
                      onTap: _showGenderBottomSheet,
                    ),
                    const SizedBox(height: 16),

                    // Birth Date
                    _buildSelectionField(
                      iconData: Icons.cake,
                      hint: 'Birth Date',
                      value: _selectedDate != null
                          ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                          : null,
                      onTap: _selectDate,
                    ),

                    const SizedBox(height: 16),

                    // Relationship
                    _buildSelectionField(
                      iconData: Icons.people,
                      hint: 'Relationship',
                      value: _selectedRelationship,
                      onTap: _showRelationshipBottomSheet,
                    ),

                    const SizedBox(height: 36),

                    // Done button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveDependent,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                            : const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Circular avatar overlapping top and card
          Positioned(
            top: 120,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 8, offset: const Offset(0, 4))],
                ),
                child: const Center(
                  child: Icon(Icons.person, size: 36, color: primaryColor),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    IconData? iconData,
    String? iconAsset,
    required String hint,
    required TextEditingController controller,
  }) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          if (iconAsset != null)
            SvgPicture.asset(iconAsset, width: 20, height: 20)
          else if (iconData != null)
            Icon(iconData, color: primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                hintStyle: TextStyle(color: Colors.grey.shade500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionField({
    required IconData iconData,
    required String hint,
    String? value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            Icon(iconData, color: primaryColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value ?? hint,
                style: TextStyle(color: value == null ? Colors.grey : Colors.black),
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: Colors.grey),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}