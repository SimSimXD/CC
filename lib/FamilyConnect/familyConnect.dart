import 'package:care_companion/FamilyConnect/ManageElderly.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Import your other pages (replace with your actual page names)
import '../AccountManagement/StartPage.dart';
import '../AccountManagement/login.dart';
import '../home.dart';
import '../NutritionTrackingAndMealLogging.dart';
import '../FamilyConnect/AddDependent.dart';
import '../AccountManagement/profile.dart';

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
        print('Logged in as: ${user.email}');

        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          Map<String, dynamic> data = userDoc.data() as Map<String, dynamic>;

          setState(() {
            userName = data['UserName'] ?? user.email ?? "User";
          });
        } else {
          print('User document not found');
          setState(() {
            userName = user.email ?? "User";
          });
        }
      } else {
        print('No user logged in');
        setState(() => userName = "User");
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => LoginPage()),
          );
        });
      }
    } catch (e) {
      print("Error fetching username: $e");
      setState(() => userName = "User");
    }
  }

  void _toggleSlideDrawer() {
    setState(() {
      _showSlideDrawer = !_showSlideDrawer;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Color(0xFFF8FAFB), // Same background color as HomePage
      drawer: _buildDrawer(),
      body: _familyConnectContent(),
    );
  }

  // ---------------- FAMILY CONNECT CONTENT ----------------
  Widget _familyConnectContent() {
    return SafeArea(
      child: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(20), // Same padding as HomePage
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _modernHeader(),
              const SizedBox(height: 24),
              _buildSOSSection(),
              const SizedBox(height: 40),
              _buildMenuOptionsContent(),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- MODERN HEADER (Same as HomePage) ----------------
  Widget _modernHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // User Icon - Opens drawer
        GestureDetector(
          onTap: () {
            _scaffoldKey.currentState?.openDrawer();
          },
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF2E96B2), Color(0xFF3AA8C6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF2E96B2).withOpacity(0.3),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 24,
              backgroundColor: Colors.transparent,
              child: Icon(Icons.person, color: Colors.white, size: 28),
            ),
          ),
        ),

        // Spacer
        const SizedBox(width: 12),

        // User Name in the middle (flexible)
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                userName,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ],
          ),
        ),

        // Bell icon on the RIGHT
        IconButton(
          icon: Icon(Icons.notifications_none_outlined, color: Color(0xFF2E96B2), size: 35),
          onPressed: () {
            // TODO: Handle notifications tap
          },
        ),
      ],
    );
  }

  // Build the redesigned drawer/sidebar content
  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // Centered User Info Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: const Color(0xFF2E96B2),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  // User Icon - Now tappable for profile
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      // Navigate to profile page
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ProfilePage()));
                    },
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/icons/user.svg',
                          width: 40,
                          height: 41,
                          color: const Color(0xFF2E96B2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // User Name
                  Text(
                    userName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),

                  // Primary User Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Primary User',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Dependents Section
                    _buildDrawerSection(
                      title: "Dependents",
                      icon: Icons.family_restroom,
                      items: const ["Mother", "Father", "Grandfather"],
                    ),

                    // Care Team Section
                    _buildDrawerSection(
                      title: "Care Team",
                      icon: Icons.medical_services,
                      items: const ["Lau", "Dr. Smith", "Nurse Jane"],
                    ),
                  ],
                ),
              ),
            ),

            // Red Logout Button
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              child: ElevatedButton(
                onPressed: () => _logout(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  shadowColor: Colors.red.withOpacity(0.3),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.logout, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Logout',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
    required IconData icon,
    required List<String> items,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: const Color(0xFF2E96B2),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),

          // Section Items with White Cards and Box Shadow
          ...items.map((item) => Container(
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF2E96B2),
                  shape: BoxShape.circle,
                ),
              ),
              title: Text(
                item,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: Colors.grey,
                size: 20,
              ),
              onTap: () {
                print('Tapped on: $item');
                Navigator.pop(context);
                // Add navigation logic here for each dependent/care team member
              },
            ),
          )).toList(),

          const SizedBox(height: 8),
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
                  MaterialPageRoute(builder: (context) => StartPage()),
                );
              },
              child: const Text(
                'Logout',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  // Rest of your existing methods remain the same...
  Widget _buildMenuOptionsContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0), // Remove horizontal padding since parent already has it
      child: Column(
        children: [
          _buildMenuOption(
            iconPath: 'assets/icons/ManageElderly.svg',
            title: "Manage Elderly",
            iconWidth: 51,
            iconHeight: 51,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ManageElderly()),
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

  Widget _buildSOSSection() {
    return Column(
      children: [
        // SOS Circle Button - Centered
        Center(
          child: GestureDetector(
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
        ),
        const SizedBox(height: 20),

        // ACTIVATE SOS ALERT Text - Centered
        const Center(
          child: Text(
            'ACTIVATE SOS ALERT',
            style: TextStyle(
              color: Colors.black,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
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
}