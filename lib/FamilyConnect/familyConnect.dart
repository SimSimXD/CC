import 'package:care_companion/FamilyConnect/InvitationCodeEntry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Import your other pages
import '../AccountManagement/StartPage.dart';
import '../AccountManagement/login.dart';
import '../home.dart';
import '../NutritionTrackingAndMealLogging.dart';
import '../AccountManagement/profile.dart';
import 'ManageConnections.dart';
import 'ElderlyMedicationDashboard.dart';

class FamilyConnectScreen extends StatefulWidget {
  const FamilyConnectScreen({super.key});

  @override
  State<FamilyConnectScreen> createState() => _FamilyConnectScreenState();
}

class _FamilyConnectScreenState extends State<FamilyConnectScreen> {
  String userName = "User";
  final Color primaryColor = const Color(0xFF2E96B2);
  final Color sosColor = const Color(0xFFC60505);

  // Data from Firestore
  List<Map<String, dynamic>> _elderlyConnections = [];
  List<Map<String, dynamic>> _caregiverConnections = [];
  bool _isLoading = true;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  void _fetchUserData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _redirectToLogin();
        return;
      }

      // Fetch user name
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        Map<String, dynamic> data = userDoc.data() as Map<String, dynamic>;
        setState(() {
          userName = data['UserName'] ?? user.email ?? "User";
        });
      }

      // Fetch connections data for drawer
      await _fetchConnections(user.uid);

    } catch (e) {
      print("Error fetching user data: $e");
      setState(() {
        userName = "User";
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchConnections(String userId) async {
    try {
      // Fetch elderly connections
      final elderlySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('elderlyConnections')
          .get();

      // Fetch caregiver connections
      final caregiverSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('caregiverConnections')
          .get();

      setState(() {
        _elderlyConnections = elderlySnapshot.docs.map((doc) => doc.data()).toList();
        _caregiverConnections = caregiverSnapshot.docs.map((doc) => doc.data()).toList();
        _isLoading = false;
      });
    } catch (e) {
      print("Error fetching connections: $e");
      setState(() => _isLoading = false);
    }
  }

  void _redirectToLogin() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => LoginPage()),
        );
      }
    });
  }

  void _showSOSDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text(
              "Emergency SOS",
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Are you sure you want to activate emergency SOS?",
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 16),
            Text(
              "This will:",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text("• Notify all your emergency contacts"),
            Text("• Share your location with caregivers"),
            Text("• Call emergency services if enabled"),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel", style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () {
              Navigator.pop(context);
              _activateSOS();
            },
            child: Text("ACTIVATE SOS", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _activateSOS() {
    // Implement actual SOS functionality
    print("SOS Activated!");

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("SOS Alert activated! Help is on the way."),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 5),
        action: SnackBarAction(
          label: "Dismiss",
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );

    // TODO: Implement actual SOS logic:
    // - Notify emergency contacts
    // - Share location
    // - Call emergency services
    // - Send push notifications
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Color(0xFFF8FAFB),
      drawer: _buildDrawer(),
      body: _familyConnectContent(),
    );
  }

  // ---------------- FAMILY CONNECT CONTENT ----------------
  Widget _familyConnectContent() {
    return SafeArea(
      child: Column(
        children: [
          // Fixed height header section
          Container(
            padding: const EdgeInsets.all(20),
            child: _modernHeader(),
          ),
          // Scrollable content section
          Expanded(
            child: SingleChildScrollView(
              physics: BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  children: [
                    _buildSOSSection(),
                    const SizedBox(height: 40),
                    _buildMenuOptionsContent(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- MODERN HEADER ----------------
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

        // User Name in the middle
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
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
                SizedBox(height: 2),
              ],
            ),
          ),
        ),

        // Notifications icon
        IconButton(
          icon: Icon(Icons.notifications_none_outlined, color: Color(0xFF2E96B2), size: 35),
          onPressed: () {
            // TODO: Handle notifications tap
          },
        ),
      ],
    );
  }

  // ---------------- DRAWER ----------------
  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // User Info Section - Fixed height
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
                  // User Icon
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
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
                        child: Icon(
                          Icons.person,
                          size: 40,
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

                  // User Type Badge - FIXED: Check if field exists
                  FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .doc(FirebaseAuth.instance.currentUser?.uid)
                        .get(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "Loading...",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }

                      if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "User",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }

                      final data = snapshot.data!.data() as Map<String, dynamic>?;
                      String userType = "User";

                      // Safe check for UserType field
                      if (data != null && data.containsKey('UserType')) {
                        userType = data['UserType'] ?? "User";
                      }

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          userType.replaceFirst(userType[0], userType[0].toUpperCase()),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.9),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Scrollable connections section
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator(color: primaryColor))
                  : (_elderlyConnections.isEmpty && _caregiverConnections.isEmpty)
                  ? _buildEmptyDrawerState()
                  : SingleChildScrollView(
                physics: BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    // Elderly Connections Section
                    if (_elderlyConnections.isNotEmpty)
                      _buildDrawerSection(
                        title: "Elderly Connections",
                        icon: Icons.elderly,
                        items: _elderlyConnections
                            .map((elderly) => elderly['elderlyName']?.toString() ?? 'Unknown')
                            .toList(),
                      ),

                    // Caregiver Connections Section
                    if (_caregiverConnections.isNotEmpty)
                      _buildDrawerSection(
                        title: "Care Team",
                        icon: Icons.medical_services,
                        items: _caregiverConnections
                            .map((caregiver) => caregiver['caregiverName']?.toString() ?? 'Unknown')
                            .toList(),
                      ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Fixed height logout button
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

  Widget _buildEmptyDrawerState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 60, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              "No connections yet",
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 8),
            Text(
              "Add elderly or invite caregivers to get started",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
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

          // Section Items - Limited to show only a few items
          ...items.take(5).map((item) => Container(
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
                Navigator.pop(context);
                // Find the elderly ID from the connections list
                final elderlyConnection = _elderlyConnections.firstWhere(
                      (elderly) => elderly['elderlyName'] == item,
                  orElse: () => {},
                );

                if (elderlyConnection.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ElderlyMedicationDashboard(
                        elderlyId: elderlyConnection['elderlyId'] ?? '',
                        elderlyName: item,
                      ),
                    ),
                  );
                }
              },
            ),
          )).toList(),

          // Show "more" indicator if there are more items
          if (items.length > 5)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                "+ ${items.length - 5} more...",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),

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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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

  Widget _buildMenuOptionsContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Column(
        children: [
          _buildMenuOption(
            iconPath: 'assets/icons/ManageElderly.svg',
            title: "Manage Connections",
            subtitle: "Elderly & Caregivers",
            iconWidth: 51,
            iconHeight: 51,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ManageConnections()),
              );
            },
          ),

          const SizedBox(height: 20),

          // Invitation Code Button - FIXED VERSION
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => InvitationCodeEntry()),
              );
            },
            child: Container(
              height: 90, // Increased from 80 to 90
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), // Adjusted padding
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Color(0xFFE5E5E5), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Icon
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.qr_code,
                        color: primaryColor,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Text with overflow handling
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title with overflow handling
                        Text(
                          "I HAVE AN INVITATION CODE",
                          style: TextStyle(
                            fontSize: 15, // Reduced from 16 to 15
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                            height: 1.2, // Adjusted line height
                          ),
                          maxLines: 2, // Allow wrapping to 2 lines
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        // Subtitle
                        Text(
                          "Join as caregiver using a code",
                          style: TextStyle(
                            fontSize: 13, // Reduced from 14 to 13
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Icon(Icons.chevron_right, color: Colors.grey, size: 24),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ---------------- SOS SECTION ----------------
  Widget _buildSOSSection() {
    return Column(
      children: [
        // SOS Circle Button - Made smaller and responsive
        Center(
          child: GestureDetector(
            onTap: _showSOSDialog,
            child: Container(
              width: 120, // Further reduced
              height: 120, // Further reduced
              decoration: BoxDecoration(
                color: sosColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: sosColor.withOpacity(0.4),
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.emergency, color: Colors.white, size: 32),
                  SizedBox(height: 6),
                  Text(
                    'SOS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Instruction Text
        const Center(
          child: Text(
            'Tap to activate emergency alert',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 14,
              fontWeight: FontWeight.w500,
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
    String? subtitle,
    double iconWidth = 51,
    double iconHeight = 51,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 80,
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
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: SvgPicture.asset(
                  iconPath,
                  width: iconWidth * 0.6,
                  height: iconHeight * 0.6,
                  color: primaryColor,
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Text Content
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Chevron icon
            Icon(Icons.chevron_right, color: Colors.grey[400], size: 24),
          ],
        ),
      ),
    );
  }
}