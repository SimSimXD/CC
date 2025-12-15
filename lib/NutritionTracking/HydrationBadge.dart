import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HydrationBadgePage extends StatefulWidget {
  const HydrationBadgePage({super.key});

  @override
  State<HydrationBadgePage> createState() => _HydrationBadgePageState();
}

class _HydrationBadgePageState extends State<HydrationBadgePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _userBadges = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserBadges();
  }

  Future<void> _loadUserBadges() async {
    setState(() => _isLoading = true);

    try {
      final User? user = _auth.currentUser;
      if (user == null) return;

      // Load user's unlocked badges
      final userBadgesSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('userBadges')
          .orderBy('unlockedAt', descending: true)
          .get();

      _userBadges = userBadgesSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['badgeName'] ?? 'Unknown Badge',
          'icon': data['badgeIcon'] ?? '🏆',
          'color': data['badgeColor'] ?? '#2E96B2',
          'description': data['description'] ?? 'Achievement unlocked!',
          'unlockedAt': data['unlockedAt'],
        };
      }).toList();

      print("Loaded ${_userBadges.length} badges");

    } catch (e) {
      print('Error loading badges: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Color _parseColor(String colorString) {
    try {
      final hexCode = colorString.replaceAll('#', '');
      final hexInt = int.parse(hexCode, radix: 16);
      return Color(hexInt).withOpacity(1.0);
    } catch (e) {
      return Color(0xFF2E96B2);
    }
  }

  Widget _buildBadgeItem(Map<String, dynamic> badge, int index) {
    final color = _parseColor(badge['color'] as String);

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Badge Icon
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                badge['icon'] as String,
                style: TextStyle(fontSize: 32),
              ),
            ),
          ),
          SizedBox(width: 16),

          // Badge Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        badge['name'] as String,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ),
                    Icon(
                      Icons.verified_rounded,
                      color: Colors.green,
                      size: 20,
                    ),
                  ],
                ),
                SizedBox(height: 6),
                Text(
                  badge['description'] as String,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: Colors.green,
                        size: 14,
                      ),
                      SizedBox(width: 6),
                      Text(
                        "EARNED",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      body: Column(
        children: [
          // Simple Header
          Container(
            decoration: BoxDecoration(
              color: Color(0xFF2E96B2),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                child: Column(
                  children: [
                    // Back Button and Title
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                            size: 24,
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                          },
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "My Achievements",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.refresh_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                          onPressed: _loadUserBadges,
                        ),
                      ],
                    ),
                    SizedBox(height: 20),

                    // Badge Count
                    Container(
                      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.emoji_events_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                          SizedBox(width: 12),
                          Text(
                            "${_userBadges.length} Badges Earned",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Badges List
          Expanded(
            child: _isLoading
                ? Center(
              child: CircularProgressIndicator(
                color: Color(0xFF2E96B2),
              ),
            )
                : _userBadges.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.emoji_events_outlined,
                    size: 80,
                    color: Colors.grey.shade300,
                  ),
                  SizedBox(height: 20),
                  Text(
                    "No Badges Yet",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      "Drink water and reach your goals to earn badges!",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ),
                  SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF2E96B2),
                      padding: EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      "Go Back to Tracker",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            )
                : RefreshIndicator(
              color: Color(0xFF2E96B2),
              onRefresh: _loadUserBadges,
              child: ListView.builder(
                padding: EdgeInsets.only(top: 20, bottom: 20),
                itemCount: _userBadges.length,
                itemBuilder: (context, index) {
                  return _buildBadgeItem(_userBadges[index], index);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}