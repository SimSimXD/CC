import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ManageDependent extends StatefulWidget {
  const ManageDependent({super.key});

  @override
  State<ManageDependent> createState() => _ManageDependentState();
}

class _ManageDependentState extends State<ManageDependent> {
  final List<String> dependents = [
    'Mother',
    'Father',
    'Grandfather'
  ];

  final Color primaryColor = const Color(0xFF2E96B2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: SvgPicture.asset(
            'assets/icons/back_arrow.svg',
            width: 24,
            height: 24,
            color: primaryColor,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Dependent List',
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          children: [
            // Dependent List
            Expanded(
              child: ListView.builder(
                itemCount: dependents.length,
                itemBuilder: (context, index) {
                  return _buildDependentItem(dependents[index]);
                },
              ),
            ),

            // Add Dependent Button
            Container(
              width: double.infinity,
              height: 50,
              margin: const EdgeInsets.only(bottom: 20),
              child: ElevatedButton(
                onPressed: () {
                  // Add dependent functionality
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 3,
                ),
                child: Text(
                  'Add Dependent',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDependentItem(String name) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFE5E5E5),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // User Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/user.svg',
                width: 20,
                height: 20,
                color: primaryColor,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Dependent Name
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
          ),

          // Edit Icon
          IconButton(
            icon: SvgPicture.asset(
              'assets/icons/edit.svg',
              width: 20,
              height: 20,
              color: primaryColor,
            ),
            onPressed: () {
              // Edit dependent functionality
            },
          ),

          // Delete Icon
          IconButton(
            icon: SvgPicture.asset(
              'assets/icons/delete.svg',
              width: 20,
              height: 20,
              color: Colors.red,
            ),
            onPressed: () {
              _showDeleteDialog(name);
            },
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(String name) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Delete Dependent'),
          content: Text('Are you sure you want to delete $name?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteDependent(name);
              },
              child: Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  void _deleteDependent(String name) {
    setState(() {
      dependents.remove(name);
    });
    // Show success message or snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name has been removed'),
        backgroundColor: Colors.green,
      ),
    );
  }
}