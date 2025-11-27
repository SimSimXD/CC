import 'package:care_companion/FamilyConnect/ManageDependent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Import your other pages (replace with your actual page names)
import '../AccountManagement/login.dart';
import '../home.dart';
import '../NutritionTrackingAndMealLogging.dart';
import '../FamilyConnect/AddDependent.dart';

class FamilyConnectScreen extends StatefulWidget {
  const FamilyConnectScreen({super.key});

  @override
  State<FamilyConnectScreen> createState() => _FamilyConnectScreenState();
}

class _FamilyConnectScreenState extends State<FamilyConnectScreen> {
  String userName = "User";
  final Color primaryColor = const Color(0xFF2E96B2);
  final Color sosColor = const Color(0xFFC60505);
  bool _showSlideDrawer = false;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    User? user = FirebaseAuth.instance.currentUser;
    print('Current user: ${user?.email}');
    _fetchUserName();
  }

  void _fetchUserName() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        print('✅ User is logged in: ${user.email}');
        QuerySnapshot userQuery = await FirebaseFirestore.instance
            .collection('user')
            .doc(user.uid)
            .collection(user.uid)
            .get();

        if (userQuery.docs.isNotEmpty) {
          DocumentSnapshot userDoc = userQuery.docs.first;
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          setState(() {
            userName = userData['UserName'] ?? user.email ?? "User";
          });
        } else {
          print('⚠️ User document not found, using email as name');
          setState(() {
            userName = user.email ?? "User";
          });
        }
      } else {
        print('❌ No user logged in, using default name');
        setState(() {
          userName = "User";
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => LoginPage()),
          );
        });
      }
    } catch (e) {
      print("❌ Error fetching username: $e");
      setState(() {
        userName = "User";
      });
    }
  }

  void _toggleSlideDrawer() {
    setState(() {
      _showSlideDrawer = !_showSlideDrawer;
    });
  }

  // Build the slide-down drawer
  Widget _buildSlideDownDrawer() {
    return Positioned(
      top: _showSlideDrawer ? 40 : -500, // CHANGED from 0 to 40 to match content padding
      left: 0,
      right: 0,
      child: Material(
        elevation: 8,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF2E96B2),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Drawer Header
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 20),
                      child: Text(
                        "What would you like to add?",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      padding: const EdgeInsets.only(top: 20),
                      icon: const Icon(Icons.close, color: Colors.white, size: 28),
                      onPressed: _toggleSlideDrawer,
                    ),
                  ],
                ),
              ),

              // Action Items
              _buildSlideDrawerItem(
                title: "Add Medicine",
                onTap: () {
                  print('Add Medicine tapped');
                  _toggleSlideDrawer();
                },
              ),
              _buildSlideDrawerItem(
                title: "Add Nutrition Entry",
                onTap: () {
                  print('Add Nutrition Entry tapped');
                  _toggleSlideDrawer();
                },
              ),
              _buildSlideDrawerItem(
                title: "Invite Care Member",
                onTap: () {
                  print('Invite Care Member tapped');
                  _toggleSlideDrawer();
                },
              ),
              _buildSlideDrawerItem(
                title: "Add Dependent",
                onTap: () {
                  _toggleSlideDrawer();   // instantly hides
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddDependent()),
                  );
                },
              ),
              _buildSlideDrawerItem(
                title: "Add Reminder",
                onTap: () {
                  print('Add Reminder tapped');
                  _toggleSlideDrawer();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildSlideDrawerItem({
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 0),
          alignment: Alignment.centerLeft,
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      drawer: _buildDrawer(),
      body: Stack(
        children: [
          // Main content with proper top padding
          GestureDetector(
            behavior: HitTestBehavior.translucent,   // ← FIX
            onTap: () {
              if (_showSlideDrawer) {
                _toggleSlideDrawer();
              }
            },
            child: Container(
              padding: const EdgeInsets.only(top: 40), // Added top padding of 40
              child: Column(
                children: [
                  // Header with User Info
                  _buildHeader(),
                  const SizedBox(height: 20),

                  // SOS Section
                  _buildSOSSection(),
                  const SizedBox(height: 40),

                  // Menu Options
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildMenuOptionsContent(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Overlay to close drawer when tapping outside
          if (_showSlideDrawer)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,   // ← FIX
                onTap: _toggleSlideDrawer,
                child: Container(color: Colors.transparent),
              )
            ),

          // Slide-down Drawer
          _buildSlideDownDrawer(),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _buildBottomNavigationBar(),
      ),
    );
  }

  // Rest of your methods remain exactly the same...
  // Navigation methods
  void _navigateToHomePage(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => HomePage()),
    );
  }

  void _navigateToNutritionPage(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => NutritionMealPage()),
    );
  }

  void _navigateToFamilyConnect(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('You are already on Family Connect')),
    );
  }

  // Build the drawer/sidebar content
  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Info Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF2E96B2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: SvgPicture.asset(
                      'assets/icons/user.svg',
                      width: 36,
                      height: 37,
                      color: const Color(0xFF2E96B2),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    userName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Primary User',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),

            // My Profile Section
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                    child: Text(
                      "My Profile",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E96B2),
                        shape: BoxShape.circle,
                      ),
                    ),
                    title: Text(
                      userName,
                      style: const TextStyle(fontSize: 14),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(height: 20),
                ],
              ),
            ),

            // Dependents Section
            _buildDrawerSection(
              title: "Dependent",
              items: const ["Mother", "Father", "Grandfather"],
              icon: Icons.family_restroom,
            ),

            // Care Team Section
            _buildDrawerSection(
              title: "Care Team",
              items: const ["Lau"],
              icon: Icons.medical_services,
            ),

            const Spacer(),

            // Logout Button
            Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.red),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red, size: 24),
                  title: const Text(
                    'Logout',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _logout(context);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerSection({
    required String title,
    required List<String> items,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            child: Row(
              children: [
                Icon(icon, color: const Color(0xFF2E96B2), size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
          ...items.map((item) => ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0xFF2E96B2),
                shape: BoxShape.circle,
              ),
            ),
            title: Text(
              item,
              style: const TextStyle(fontSize: 14),
            ),
            onTap: () {
              print('Tapped on: $item');
              Navigator.pop(context);
            },
          )).toList(),
          const Divider(height: 20),
        ],
      ),
    );
  }

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                FirebaseAuth.instance.signOut();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => LoginPage()),
                );
              },
              child: const Text('Logout', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  // Separate the menu options content from the Expanded widget
  Widget _buildMenuOptionsContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          _buildMenuOption(
            iconPath: 'assets/icons/ManageDependent.svg',
            title: "Manage Dependent",
            iconWidth: 51,
            iconHeight: 51,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ManageDependent()),
              );
            },
          ),
          const SizedBox(height: 20),
          _buildMenuOption(
            iconPath: 'assets/icons/MyCareTeam.svg',
            title: "My Care Team",
            iconWidth: 43,
            iconHeight: 43,
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          // User Icon - Now opens the drawer using the GlobalKey
          GestureDetector(
            onTap: () {
              _scaffoldKey.currentState?.openDrawer();
            },
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(1),
                    blurRadius: 3,
                    spreadRadius: 0,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/user.svg',
                  width: 36,
                  height: 37,
                  color: primaryColor,
                ),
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
              'assets/icons/Bell.svg',
              width: 35,
              height: 35,
              color: primaryColor,
            ),
            onPressed: () {},
          ),

          // Add Icon - Now opens the slide-down drawer
          IconButton(
            icon: SvgPicture.asset(
              'assets/icons/Plus.svg',
              width: 40,
              height: 40,
              color: primaryColor,
            ),
            onPressed: _toggleSlideDrawer,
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
            width: 233,
            height: 233,
            decoration: BoxDecoration(
              color: sosColor,
              shape: BoxShape.circle,
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'SOS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 64,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 20,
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
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuOption({
    required String iconPath,
    required String title,
    required VoidCallback onTap,
    double iconWidth = 51,
    double iconHeight = 51,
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
              color: Colors.black.withOpacity(0.5),
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon with individual size
            SvgPicture.asset(
              iconPath,
              width: iconWidth,
              height: iconHeight,
              color: primaryColor,
            ),

            Expanded(
              child: Center(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      height: 120,
      decoration: const BoxDecoration(
        color: Colors.white,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Home (Outline) - Custom size
          _buildBottomNavItem(
            iconPath: 'assets/icons/homeOutline.svg',
            label: "Home",
            iconWidth: 37,
            iconHeight: 37,
            onTap: () => _navigateToHomePage(context),
          ),

          // Nutrition (Outline) - Different size
          _buildBottomNavItem(
            iconPath: 'assets/icons/nutritionOutline.svg',
            label: "Nutrition",
            iconWidth: 34,
            iconHeight: 34,
            onTap: () => _navigateToNutritionPage(context),
          ),

          // Family Connect with manual line break
          _buildFamilyConnectItem(
            onTap: () => _navigateToFamilyConnect(context),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavItem({
    required String iconPath,
    required String label,
    required VoidCallback onTap,
    double iconWidth = 37,
    double iconHeight = 37,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            iconPath,
            width: iconWidth,
            height: iconHeight,
            color: const Color(0xFF2E96B2),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF2E96B2),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildFamilyConnectItem({
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            'assets/icons/familyconnect.svg',
            width: 44,
            height: 44,
            color: const Color(0xFF2E96B2),
          ),
          const SizedBox(height: 2),
          const Column(
            children: [
              Text(
                "Family",
                style: TextStyle(
                  color: Color(0xFF2E96B2),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                "Connect",
                style: TextStyle(
                  color: Color(0xFF2E96B2),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}