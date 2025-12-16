import 'dart:async';
import 'package:care_companion/NutritionTracking/NutritionTrackingAndMealLogging.dart';
import 'package:care_companion/NutritionTracking/NutritionTrackingAndMealLogging.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'FamilyConnect/familyConnect.dart';
import 'FamilyConnect/NotificationsScreen.dart';
import 'package:care_companion/NutritionTracking/HydrationTracker.dart';
import 'NutritionTracking/HydrationTracker.dart';
import 'Medication/medicationHome.dart';
import '../ReminderModule/notificationEntry.dart';


class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DateTime _selectedDate = DateTime.now();
  DateTime _today = DateTime.now();
  PageController _weekController = PageController(initialPage: 1000);

  String userName = "";
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    fetchUserName();
  }

  Future<void> fetchUserName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    setState(() {
      userName = doc.data()?["userName"] ?? "User";
    });
  }

  // Generate 7 days (Mon–Sun)
  List<DateTime> _generateWeek(DateTime reference) {
    final monday = reference.subtract(Duration(days: reference.weekday - 1));
    return List.generate(7, (i) => monday.add(Duration(days: i)));
  }

  // ---------------- MAIN BUILD ----------------
  @override
  Widget build(BuildContext context) {
    final pages = [
      _homeContent(),
      NutritionMealPage(),
      HydrationTrackerPage(),
      FamilyConnectScreen(),
    ];

    return Scaffold(
      backgroundColor: Color(0xFFF8FAFB),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: _modernBottomNav(),
    );
  }

  // ---------------- HOME CONTENT ----------------
  Widget _homeContent() {
    return SafeArea(
      child: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _modernHeader(),
              const SizedBox(height: 24),
              _welcomeCard(),
              const SizedBox(height: 24),
              _modernCalendar(),
              const SizedBox(height: 28),
              _medicationSchedule(),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- MODERN HEADER ----------------
  Widget _modernHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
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
        // Spacer
        const SizedBox(width: 12),
        // Greeting in the middle (flexible)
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

        // Bell icon with SOS alert badge on the RIGHT
        _buildNotificationBell(),
      ],
    );
  }

  // ---------------- NOTIFICATION BELL WITH BADGE ----------------
  Widget _buildNotificationBell() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return IconButton(
        icon: Icon(Icons.notifications_none_outlined, color: Color(0xFF2E96B2), size: 35),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => NotificationsScreen()),
          );
        },
      );
    }

    // Query notifications with active SOS alerts
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .where('type', isEqualTo: 'sos_alert')
          .snapshots(),
      builder: (context, snapshot) {
        int activeSOSCount = 0;
        
        if (snapshot.hasData && snapshot.data != null) {
          // Count notifications where sosData.status is 'active'
          activeSOSCount = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final sosData = data['sosData'] as Map<String, dynamic>?;
            final status = sosData?['status'] as String?;
            return status == 'active';
          }).length;
        }
        
        return _buildBellIcon(activeSOSCount);
      },
    );
  }

  Widget _buildBellIcon(int count) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: Icon(
            Icons.notifications_none_outlined,
            color: Color(0xFF2E96B2),
            size: 35,
          ),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => NotificationsScreen()),
            );
          },
        ),
        if (count > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              constraints: BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Center(
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        // Notifications entry
        const NotificationEntryButton(),
      ],
    );
  }

  // ---------------- WELCOME CARD ----------------
  Widget _welcomeCard() {
    return GestureDetector(
      onTap: () {
        // Navigate to medication page
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => MedicationHomePage()), // Replace with your actual medication page
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2E96B2), Color(0xFF3AA8C6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF2E96B2).withOpacity(0.3),
              blurRadius: 15,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Click here to view your medication",
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "Your Medication Records",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.medication_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- MODERN CALENDAR ----------------
  Widget _modernCalendar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 12),
          child: Text(
            "Schedule",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ),
        Container(
          height: 170,
          child: PageView.builder(
            controller: _weekController,
            scrollDirection: Axis.horizontal,
            onPageChanged: (page) {
              setState(() {
                _selectedDate = _today.add(Duration(days: (page - 1000) * 7));
              });
            },
            itemBuilder: (context, pageIndex) {
              final referenceDate = _today.add(
                Duration(days: (pageIndex - 1000) * 7),
              );
              final weekDates = _generateWeek(referenceDate);

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.fromLTRB(10, 25, 10, 0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 15,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Week days header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (i) {
                        final date = weekDates[i];
                        final isToday = DateUtils.isSameDay(date, _today);
                        final isSelected = DateUtils.isSameDay(
                          date,
                          _selectedDate,
                        );

                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedDate = date),
                            child: Column(
                              children: [
                                Text(
                                  DateFormat("E").format(date),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Color(0xFF2E96B2)
                                        : Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: isToday || isSelected
                                        ? LinearGradient(
                                            colors: isToday
                                                ? [
                                                    Color(0xFF2E96B2),
                                                    Color(0xFF3AA8C6),
                                                  ]
                                                : [
                                                    Color(
                                                      0xFF2E96B2,
                                                    ).withOpacity(0.1),
                                                    Color(
                                                      0xFF3AA8C6,
                                                    ).withOpacity(0.1),
                                                  ],
                                          )
                                        : null,
                                    color: !isToday && !isSelected
                                        ? Colors.grey[50]
                                        : null,
                                    border: isSelected && !isToday
                                        ? Border.all(
                                            color: Color(0xFF2E96B2),
                                            width: 2,
                                          )
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    date.day.toString(),
                                    style: TextStyle(
                                      color: isToday
                                          ? Colors.white
                                          : isSelected
                                          ? Color(0xFF2E96B2)
                                          : Colors.grey[700],
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 13),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: Color(0xFF2E96B2).withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          DateFormat("EEEE, MMMM d").format(_selectedDate),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2E96B2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ---------------- MEDICATION SCHEDULE ----------------
  Widget _medicationSchedule() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Medications",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Color(0xFF2E96B2).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "2 Remaining",
                  style: TextStyle(
                    color: Color(0xFF2E96B2),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Vertical timeline
        _timelineSection(),
      ],
    );
  }

// ---------------- VERTICAL TIMELINE SECTION ----------------
  Widget _timelineSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _timelineGroup(
          time: "8:00 AM",
          meds: [
            _modernMedCard("Biomega", "1 pill", Icons.medication_liquid_rounded, Color(0xFF2E96B2)),
            _modernMedCard("Adrenaline", "0.5 ml", Icons.vaccines_rounded, Color(0xFF4ECDC4)),
          ],
        ),
        const SizedBox(height: 24),
        _timelineGroup(
          time: "9:00 PM",
          meds: [
            _modernMedCard("Vitamin D", "1 pill", Icons.energy_savings_leaf_rounded, Color(0xFFFFA726)),
          ],
        ),
      ],
    );
  }

  Widget _timelineGroup({
    required String time,
    required List<Widget> meds,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline line and dot
          Column(
            children: [
              SizedBox(height: 10),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF2E96B2), Color(0xFF3AA8C6)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF2E96B2).withOpacity(0.3),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: 2,
                  color: Color(0xFF2E96B2).withOpacity(0.3), // Solid color, no gradient fade
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),

          // Time & Medicine Cards
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Color(0xFF2E96B2).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    time,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2E96B2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...meds,
              ],
            ),
          ),
        ],
      ),
    );
  }

// Modern medication card (keep your existing one)
  Widget _modernMedCard(String title, String dosage, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dosage,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Color(0xFF10B981).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              "Take",
              style: TextStyle(
                color: Color(0xFF10B981),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- MODERN BOTTOM NAV ----------------
  Widget _modernBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(Icons.home_rounded, 'Home', 0),
              _navItem(Icons.restaurant_rounded, 'Meal', 1),
              _navItem(Icons.water_drop_rounded, 'Hydration', 2),
              _navItem(Icons.group_rounded, 'Family', 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final isSelected = _selectedIndex == index;

    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Color(0xFF2E96B2).withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: isSelected ? 26 : 22,
              color: isSelected ? Color(0xFF2E96B2) : Colors.grey[500],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Color(0xFF2E96B2) : Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
