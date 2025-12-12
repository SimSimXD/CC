import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../Medication/medicationModel.dart';
import '../database/medication_database.dart';

class FirebaseService {
  static Future<void> saveMedicationToFirebase(Medication med) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No user logged in");

      final medsCollection = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('medications');

      // Convert medication to map
      final medMap = med.toMap();

      // Ensure databaseEntry is properly serialized
      if (med.databaseEntry != null) {
        medMap['databaseEntry'] = med.databaseEntry;
      }

      await medsCollection.doc(med.id).set(medMap);
      print("Medication saved for user ${user.uid}");
    } catch (e, s) {
      print("Error saving medication: $e");
      print(s);
      rethrow;
    }
  }

  static Future<List<Medication>> getMedicationsFromFirebase() async {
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
        List<DateTime> intakeHistory = [];
        if (data['intakeHistory'] != null) {
          final timestamps = data['intakeHistory'] as List<dynamic>;
          intakeHistory = timestamps.map((ts) {
            if (ts is Timestamp) {
              return ts.toDate();
            }
            return DateTime.now();
          }).toList();
        }

        // Create medication from map
        final medication = Medication.fromMap(data, doc.id);

        // Set the intake history
        medication.intakeHistory = intakeHistory;

        // Convert databaseEntry back to MedicationDatabaseEntry if needed
        if (medication.databaseEntry != null) {
          try {
            // You can optionally convert it back to MedicationDatabaseEntry object
            // For now, we keep it as a Map
          } catch (e) {
            print("Error converting databaseEntry: $e");
          }
        }

        return medication;
      }).toList();
    } catch (e, s) {
      print("Error fetching medications: $e");
      print(s);
      return [];
    }
  }

  // New method to save medication from database entry
  static Future<void> saveMedicationFromDatabaseEntry(
      MedicationDatabaseEntry entry,
      ) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No user logged in");

      // Create medication from database entry
      final medication = Medication.fromDatabaseEntry(entry);

      // Save to Firebase
      await saveMedicationToFirebase(medication);

      print("Medication from database saved: ${entry.name}");
    } catch (e, s) {
      print("Error saving medication from database: $e");
      print(s);
      rethrow;
    }
  }

  // Update medication in Firebase
  static Future<void> updateMedicationInFirebase(Medication med) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No user logged in");

      final medsCollection = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('medications');

      final medMap = med.toMap();
      medMap['updatedAt'] = Timestamp.now();

      await medsCollection.doc(med.id).update(medMap);
      print("Medication updated for user ${user.uid}");
    } catch (e, s) {
      print("Error updating medication: $e");
      print(s);
      rethrow;
    }
  }

  // Delete medication from Firebase
  static Future<void> deleteMedicationFromFirebase(String medicationId) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No user logged in");

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('medications')
          .doc(medicationId)
          .delete();

      print("Medication deleted: $medicationId");
    } catch (e, s) {
      print("Error deleting medication: $e");
      print(s);
      rethrow;
    }
  }
}