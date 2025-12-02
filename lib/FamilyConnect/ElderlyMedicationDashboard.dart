import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ElderlyMedicationDashboard extends StatefulWidget {
  final String elderlyId;
  final String elderlyName;

  const ElderlyMedicationDashboard({
    super.key,
    required this.elderlyId,
    required this.elderlyName,
  });

  @override
  State<ElderlyMedicationDashboard> createState() => _ElderlyMedicationDashboardState();
}

class _ElderlyMedicationDashboardState extends State<ElderlyMedicationDashboard> {
  final Color primaryColor = const Color(0xFF2E96B2);
  List<Map<String, dynamic>> _medications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMedications();
  }

  Future<void> _fetchMedications() async {
    try {
      // Query medications for this elderly
      final snapshot = await FirebaseFirestore.instance
          .collection('medication')
          .where('UserID', isEqualTo: widget.elderlyId)
          .get();

      setState(() {
        _medications = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            ...data,
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      print("Error fetching medications: $e");
      setState(() => _isLoading = false);
    }
  }

  Widget _buildMedicationCard(Map<String, dynamic> medication) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Medication Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    medication['MedName'] ?? 'No Name',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getMealTimeColor(medication['MealTime']),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    medication['MealTime'] ?? 'Anytime',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Dosage Information
            Row(
              children: [
                Icon(Icons.medical_services, color: primaryColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  '${medication['DosageQuantity'] ?? ''} ${medication['DosageUnit'] ?? ''}',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Frequency
            Row(
              children: [
                Icon(Icons.access_time, color: primaryColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  medication['Frequency'] ?? 'No frequency',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Date Range
            Row(
              children: [
                Icon(Icons.calendar_today, color: primaryColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_formatDate(medication['StartDate'])} - ${_formatDate(medication['EndDate'])}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ),

            if (medication['Description'] != null && medication['Description'].toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  medication['Description'].toString(),
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getMealTimeColor(String? mealTime) {
    switch (mealTime?.toLowerCase()) {
      case 'breakfast':
        return const Color(0xFFF9A826);
      case 'lunch':
        return const Color(0xFF4CAF50);
      case 'dinner':
        return const Color(0xFF2196F3);
      case 'before meal':
        return const Color(0xFF9C27B0);
      case 'after meal':
        return const Color(0xFF795548);
      default:
        return const Color(0xFF607D8B);
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return dateString;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medication_liquid,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 20),
          Text(
            'No Medications Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No medication schedule has been set up\nfor ${widget.elderlyName}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF8FAFB),
      appBar: AppBar(
        title: Text(
          '${widget.elderlyName}\'s Medication',
          style: const TextStyle(fontSize: 18),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E96B2)))
          : _medications.isEmpty
          ? _buildEmptyState()
          : Column(
        children: [
          // Summary Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem(
                  icon: Icons.medical_services,
                  label: 'Total Medications',
                  value: _medications.length.toString(),
                ),
                _buildSummaryItem(
                  icon: Icons.today,
                  label: 'Active Today',
                  value: _getActiveTodayCount().toString(),
                ),
                _buildSummaryItem(
                  icon: Icons.warning,
                  label: 'To Refill',
                  value: _getToRefillCount().toString(),
                ),
              ],
            ),
          ),

          // Medications List
          Expanded(
            child: ListView.builder(
              itemCount: _medications.length,
              itemBuilder: (context, index) {
                return _buildMedicationCard(_medications[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Center(
            child: Icon(icon, color: primaryColor, size: 24),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  int _getActiveTodayCount() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return _medications.where((med) {
      try {
        final endDate = DateTime.parse(med['EndDate'] ?? '');
        return endDate.isAfter(today) ||
            endDate.year == today.year &&
                endDate.month == today.month &&
                endDate.day == today.day;
      } catch (e) {
        return false;
      }
    }).length;
  }

  int _getToRefillCount() {
    final now = DateTime.now();
    final weekFromNow = now.add(const Duration(days: 7));

    return _medications.where((med) {
      try {
        final endDate = DateTime.parse(med['EndDate'] ?? '');
        return endDate.isBefore(weekFromNow) && endDate.isAfter(now);
      } catch (e) {
        return false;
      }
    }).length;
  }
}