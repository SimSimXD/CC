// lib/services/firebase_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../Medication/medicationModel.dart'; // import your Medication class

Future<void> saveMedicationToFirebase(Medication med) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No user logged in");

      final medsCollection = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('medications');

      final medMap = med.toMap();
      medMap['intakeHistory'] =
          med.intakeHistory.map((dt) => Timestamp.fromDate(dt)).toList();

      await medsCollection.doc(med.id).set(medMap);
      print("Medication saved for user ${user.uid}");
    } catch (e, s) {
      print("Error saving medication: $e");
      print(s);
      rethrow;
    }
  }

Future<List<Medication>> getMedicationsFromFirebase() async {
  try {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception("No user logged in");

    final medsCollection = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('medications');

    final snapshot = await medsCollection.get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      // Convert intakeHistory timestamps back to DateTime
      final intakeHistoryTimestamps = List<Timestamp>.from(data['intakeHistory'] ?? []);
      final intakeHistory = intakeHistoryTimestamps.map((ts) => ts.toDate()).toList();

      return Medication.fromMap(data, doc.id)..intakeHistory = intakeHistory;
    }).toList();
  } catch (e, s) {
    print("Error fetching medications: $e");
    print(s);
    return [];
  }
}