import 'package:care_companion/HydrationTracker.dart';
import 'package:flutter/material.dart';
import 'Medication/medicationHome.dart';
import 'NutritionTrackingAndMealLogging.dart';
import 'FamilyConnect/familyConnect.dart';

class HomePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Health Dashboard")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            _buildDashboardCard(
              icon: Icons.medication,
              title: "Medication",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => MedicationHomePage()),
                );
              },
            ),
            _buildDashboardCard(
              icon: Icons.emoji_food_beverage,
              title: "Nutrition and Meal",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NutritionMealPage(),
                  ),
                );
              },
            ),
            _buildDashboardCard(
              icon: Icons.family_restroom,
              title: "Family Connect",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => FamilyConnectScreen()),
                );
              },
            ),
            _buildDashboardCard(
              icon: Icons.water_drop,
              title: "Hydration",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => HydrationTrackerPage()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.blue.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Colors.blue.shade900),
            SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            )
          ],
        ),
      ),
    );
  }
}