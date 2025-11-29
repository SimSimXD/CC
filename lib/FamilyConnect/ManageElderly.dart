import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'AddElderly.dart';

class ManageElderly extends StatefulWidget {
  const ManageElderly({super.key});

  @override
  State<ManageElderly> createState() => _ManageElderlyState();
}

class _ManageElderlyState extends State<ManageElderly> {
  final Color primaryColor = const Color(0xFF2E96B2);
  List<Map<String, dynamic>> _elderlyConnections = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadElderlyConnections();
  }

  Future<void> _loadElderlyConnections() async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final elderlyConnectionsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('elderlyConnections')
          .get();

      setState(() {
        _elderlyConnections = elderlyConnectionsSnapshot.docs
            .map((doc) => doc.data())
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      print("Error loading elderly connections: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _removeElderlyConnection(String elderlyUserId) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Remove from user's elderlyConnections
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('elderlyConnections')
          .doc(elderlyUserId)
          .delete();

      // Remove from elderly's caregiverConnections
      await FirebaseFirestore.instance
          .collection('users')
          .doc(elderlyUserId)
          .collection('caregiverConnections')
          .doc(user.uid)
          .delete();

      // Reload the list
      await _loadElderlyConnections();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Elderly connection removed successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print("Error removing elderly connection: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to remove connection'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showRemoveDialog(String elderlyUserId, String elderlyName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.person_remove, color: Colors.red),
            ),
            SizedBox(width: 12),
            Text(
              "Remove Connection",
              style: TextStyle(fontSize: 18),
            ),
          ],
        ),
        content: Text(
          "Are you sure you want to remove $elderlyName from your elderly connections?",
          style: TextStyle(color: Colors.grey[600]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Cancel",
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              Navigator.pop(context);
              await _removeElderlyConnection(elderlyUserId);
            },
            child: Text("Remove"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Top colored area - Fixed height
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
                    child: Center(
                      child: Icon(Icons.arrow_back, color: primaryColor),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 6),
                      Text(
                        'Manage Elderly',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'View and manage your elderly connections',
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

          // Main content area - Takes remaining space
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Color(0xFFF8FAFB),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                children: [
                  // Statistics Card
                  Container(
                    margin: EdgeInsets.all(20),
                    padding: EdgeInsets.all(16), // Reduced padding
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 15,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.people_alt,
                            count: _elderlyConnections.length.toString(),
                            label: "Connected Elderly",
                            color: primaryColor.withOpacity(0.1),
                          ),
                        ),
                        SizedBox(width: 12), // Reduced spacing
                        Expanded(
                          child: _buildStatCard(
                            icon: Icons.pending_actions,
                            count: _elderlyConnections
                                .where((elderly) => elderly['status'] == 'pending')
                                .length
                                .toString(),
                            label: "Pending",
                            color: Colors.orange.withOpacity(0.1),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // List Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Elderly Connections",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "${_elderlyConnections.length} ${_elderlyConnections.length == 1 ? 'person' : 'people'}",
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),

                  // Elderly List - Takes remaining space
                  Expanded(
                    child: _isLoading
                        ? _buildLoadingState()
                        : _elderlyConnections.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
                      itemCount: _elderlyConnections.length,
                      itemBuilder: (context, index) {
                        final elderly = _elderlyConnections[index];
                        final elderlyName = elderly['elderlyName'] ?? 'Unknown';
                        final elderlyUserId = elderly['elderlyUserId'] ?? '';
                        final status = elderly['status'] ?? 'connected';

                        return Container(
                          margin: EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 15,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: EdgeInsets.all(16),
                            leading: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: primaryColor.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.person,
                                color: primaryColor,
                                size: 24,
                              ),
                            ),
                            title: Text(
                              elderlyName,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.grey[800],
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: 4),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: status == 'pending'
                                        ? Colors.orange.withOpacity(0.1)
                                        : Colors.green.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    status == 'pending' ? 'Pending' : 'Connected',
                                    style: TextStyle(
                                      color: status == 'pending' ? Colors.orange : Colors.green,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            trailing: status == 'connected'
                                ? IconButton(
                              icon: Icon(Icons.more_vert, color: Colors.grey),
                              onPressed: () => _showActionMenu(elderlyUserId, elderlyName),
                            )
                                : Container(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Waiting',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2E96B2), Color(0xFF3AA8C6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF2E96B2).withOpacity(0.4),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AddElderly()),
              ).then((_) => _loadElderlyConnections());
            },
            child: Icon(Icons.add, size: 30, color: Colors.white),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String count,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: EdgeInsets.all(12), // Reduced padding
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min, // Important: Allow the row to shrink
        children: [
          Container(
            padding: EdgeInsets.all(6), // Reduced padding
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primaryColor, size: 18), // Reduced icon size
          ),
          SizedBox(width: 8), // Reduced spacing
          Expanded( // Added Expanded to constrain text content
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  count,
                  style: TextStyle(
                    fontSize: 18, // Slightly reduced font size
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                  overflow: TextOverflow.ellipsis, // Prevent text overflow
                ),
                SizedBox(height: 2), // Reduced spacing
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11, // Slightly reduced font size
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis, // Prevent text overflow
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: primaryColor),
          SizedBox(height: 16),
          Text(
            "Loading elderly connections...",
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.people_outline,
              size: 60,
              color: primaryColor.withOpacity(0.5),
            ),
          ),
          SizedBox(height: 24),
          Text(
            "No Elderly Connections",
            style: TextStyle(
              fontSize: 20,
              color: Colors.grey[700],
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            "Add elderly family members to manage\ntheir health and medications",
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AddElderly()),
              ).then((_) => _loadElderlyConnections());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              "Add Elderly",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showActionMenu(String elderlyUserId, String elderlyName) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 20),
            ListTile(
              leading: Icon(Icons.visibility, color: primaryColor),
              title: Text("View Profile"),
              onTap: () {
                Navigator.pop(context);
                // TODO: Navigate to elderly profile
              },
            ),
            ListTile(
              leading: Icon(Icons.medication, color: primaryColor),
              title: Text("View Medications"),
              onTap: () {
                Navigator.pop(context);
                // TODO: Navigate to elderly medications
              },
            ),
            ListTile(
              leading: Icon(Icons.health_and_safety, color: primaryColor),
              title: Text("Health Data"),
              onTap: () {
                Navigator.pop(context);
                // TODO: Navigate to elderly health data
              },
            ),
            Divider(),
            ListTile(
              leading: Icon(Icons.person_remove, color: Colors.red),
              title: Text(
                "Remove Connection",
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _showRemoveDialog(elderlyUserId, elderlyName);
              },
            ),
            SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}