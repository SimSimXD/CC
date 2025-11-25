import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FamilyConnectScreen extends StatefulWidget {
  const FamilyConnectScreen({super.key});

  @override
  State<FamilyConnectScreen> createState() => _FamilyConnectScreenState();
}

class _FamilyConnectScreenState extends State<FamilyConnectScreen> {
  String userName = "User"; // Default name
  final Color primaryColor = const Color(0xFF2E96B2);
  final Color sosColor = const Color(0xFFC60505);

  @override
  void initState() {
    super.initState();
    _fetchUserName();
  }

  void _fetchUserName() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists && userDoc.data() != null) {
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          setState(() {
            userName = userData['UserName'] ?? "User";
          });
        }
      }
    } catch (e) {
      print("Error fetching username: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header with User Info
            _buildHeader(),
            const SizedBox(height: 20),

            // SOS Section
            _buildSOSSection(),
            const SizedBox(height: 40),

            // Menu Options
            _buildMenuOptions(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          // User Icon
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/user.svg', // Make sure you have user.svg in assets
                width: 24,
                height: 24,
                color: primaryColor,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // User Name
          Expanded(
            child: Text(
              userName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),

          // Bell Icon
          IconButton(
            icon: SvgPicture.asset(
              'assets/icons/Bell.svg', // Make sure you have bell.svg in assets
              width: 24,
              height: 24,
              color: primaryColor,
            ),
            onPressed: () {},
          ),

          // Add Icon
          IconButton(
            icon: SvgPicture.asset(
              'assets/icons/Plus.svg', // Make sure you have plus.svg in assets
              width: 24,
              height: 24,
              color: primaryColor,
            ),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildSOSSection() {
    return Column(
      children: [
        // SOS Circle Button
        GestureDetector(
          onTap: () {
            // SOS functionality
          },
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: sosColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: sosColor.withOpacity(0.3),
                  blurRadius: 15,
                  spreadRadius: 5,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'SOS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // ACTIVATE SOS ALERT Text
        const Text(
          'ACTIVATE SOS ALERT',
          style: TextStyle(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuOptions() {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            _buildMenuOption(
              iconPath: 'assets/icons/ManageDependent.svg',
              title: "Manage Dependent",
              onTap: () {},
            ),
            const SizedBox(height: 20),
            _buildMenuOption(
              iconPath: 'assets/icons/MyCareTeam.svg',
              title: "My Care Team",
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuOption({
    required String iconPath,
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 70,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: const Color(0xFFE5E5E5),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon
            SvgPicture.asset(
              iconPath,
              width: 28,
              height: 28,
              color: primaryColor,
            ),
            const SizedBox(width: 16),

            // Title
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),

            const Spacer(),

            // Arrow
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey[400],
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Home (Outline)
          _buildBottomNavItem(
            iconPath: 'assets/icons/homeOutline.svg',
            label: "Home",
            isActive: false,
          ),

          // Nutrition (Outline)
          _buildBottomNavItem(
            iconPath: 'assets/icons/nutritionOutline.svg',
            label: "Nutrition",
            isActive: false,
          ),

          // Family Connect (Filled - Active)
          _buildBottomNavItem(
            iconPath: 'assets/icons/familyconnect.svg',
            label: "Family",
            isActive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavItem({
    required String iconPath,
    required String label,
    required bool isActive,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SvgPicture.asset(
          iconPath,
          width: 28,
          height: 28,
          color: isActive ? primaryColor : Colors.grey[400],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isActive ? primaryColor : Colors.grey[400],
            fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}