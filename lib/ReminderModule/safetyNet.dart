import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'reminderModel.dart';
import 'notificationService.dart';

/// Safety Net Service - Handles time-sensitive follow-up logic for unacknowledged reminders
class SafetyNetService {
  static final SafetyNetService _instance = SafetyNetService._internal();
  factory SafetyNetService() => _instance;
  SafetyNetService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();
  Timer? _safetyNetTimer;

  // Configuration
  static const Duration acknowledgmentWindow = Duration(minutes: 15); // Time window before safety net triggers
  static const Duration persistentNotificationInterval = Duration(minutes: 5); // Retry interval for persistent notifications
  static const int maxRetries = 6; // Maximum retry attempts (30 minutes total)

  /// Start monitoring for unacknowledged notifications
  void startMonitoring() {
    _safetyNetTimer?.cancel();
    _safetyNetTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _checkUnacknowledgedReminders();
    });
  }

  /// Stop monitoring
  void stopMonitoring() {
    _safetyNetTimer?.cancel();
  }

  /// Check for reminders that haven't been acknowledged
  Future<void> _checkUnacknowledgedReminders() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final now = DateTime.now();
      final windowStart = now.subtract(acknowledgmentWindow);

      // Get all pending notifications
      final pendingSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('pendingNotifications')
          .where('scheduledTime', isGreaterThanOrEqualTo: Timestamp.fromDate(windowStart))
          .where('scheduledTime', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .get();

      for (var doc in pendingSnapshot.docs) {
        final pending = PendingNotification(
          reminderId: doc.data()['reminderId'],
          reminderName: doc.data()['reminderName'],
          dosage: doc.data()['dosage'],
          scheduledTime: (doc.data()['scheduledTime'] as Timestamp).toDate(),
          isCritical: doc.data()['isCritical'] ?? false,
          notificationId: doc.data()['notificationId'],
          createdAt: (doc.data()['createdAt'] as Timestamp).toDate(),
          retryCount: doc.data()['retryCount'] ?? 0,
        );

        final timeSinceScheduled = now.difference(pending.scheduledTime);

        // Check if acknowledgment window has passed
        if (timeSinceScheduled >= acknowledgmentWindow) {
          await _handleUnacknowledgedReminder(pending);
        } else if (pending.retryCount < maxRetries) {
          // Send persistent notification if within retry limit
          final timeSinceLastRetry = now.difference(pending.createdAt);
          if (timeSinceLastRetry >= persistentNotificationInterval) {
            await _sendPersistentNotification(pending);
          }
        }
      }
    } catch (e) {
      print('Error checking unacknowledged reminders: $e');
    }
  }

  /// Handle unacknowledged reminder based on criticality
  Future<void> _handleUnacknowledgedReminder(PendingNotification pending) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      if (pending.isCritical) {
        // Critical: Trigger urgent alert to caregivers
        await _triggerCriticalAlert(pending, user.uid);
      } else {
        // Non-critical: Send gentle reminder and log as Missed
        await _sendGentleReminder(pending);
        await _logMissedDose(pending);
      }

      // Remove from pending notifications
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('pendingNotifications')
          .doc(pending.reminderId)
          .delete();
    } catch (e) {
      print('Error handling unacknowledged reminder: $e');
    }
  }

  /// Send persistent notification (every 5 minutes until acknowledged)
  Future<void> _sendPersistentNotification(PendingNotification pending) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Increment retry count
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('pendingNotifications')
          .doc(pending.reminderId)
          .update({
        'retryCount': pending.retryCount + 1,
        'createdAt': Timestamp.now(),
      });

      // Send notification
      await _notificationService.scheduleImmediate(
        id: pending.notificationId + 10000 + pending.retryCount,
        title: "Reminder: ${pending.reminderName}",
        body: "Please acknowledge your medication reminder",
        isCritical: pending.isCritical,
        medicationName: pending.reminderName,
        dosage: pending.dosage,
      );
    } catch (e) {
      print('Error sending persistent notification: $e');
    }
  }

  /// Send gentle reminder for non-critical medications
  Future<void> _sendGentleReminder(PendingNotification pending) async {
    await _notificationService.scheduleImmediate(
      id: pending.notificationId + 20000,
      title: "Gentle Reminder: ${pending.reminderName}",
      body: "You haven't acknowledged your medication reminder yet",
      isCritical: false,
      medicationName: pending.reminderName,
      dosage: pending.dosage,
    );
  }

  /// Log missed dose
  Future<void> _logMissedDose(PendingNotification pending) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final log = AdherenceLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        reminderId: pending.reminderId,
        reminderName: pending.reminderName,
        scheduledTime: pending.scheduledTime,
        status: 'Missed',
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('adherenceLogs')
          .doc(log.id)
          .set(log.toMap());
    } catch (e) {
      print('Error logging missed dose: $e');
    }
  }

  /// Trigger critical alert to caregivers via Family Connect
  Future<void> _triggerCriticalAlert(PendingNotification pending, String userId) async {
    try {
      // Create urgent alert in Family Connect module
      final alertData = {
        'type': 'medication_missed',
        'severity': 'critical',
        'elderlyUserId': userId,
        'reminderId': pending.reminderId,
        'reminderName': pending.reminderName,
        'scheduledTime': Timestamp.fromDate(pending.scheduledTime),
        'status': 'active',
        'createdAt': Timestamp.now(),
        'resolvedAt': null,
        'resolvedBy': null,
      };

      // Store in urgent alerts collection
      await _firestore
          .collection('urgentAlerts')
          .add(alertData);

      // Get caregiver connections
      final connectionsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('caregiverConnections')
          .get();

      // Notify each caregiver
      for (var connectionDoc in connectionsSnapshot.docs) {
        final caregiverId = connectionDoc.id;

        // Send push notification to caregiver
        await _notificationService.sendToCaregiver(
          caregiverId: caregiverId,
          title: "URGENT: Medication Not Acknowledged",
          body: "${pending.reminderName} was not acknowledged by the elderly user",
          alertType: 'critical_medication',
        );

        // Store notification in caregiver's alerts
        await _firestore
            .collection('users')
            .doc(caregiverId)
            .collection('caregiverAlerts')
            .add({
          'elderlyUserId': userId,
          'alertType': 'critical_medication',
          'reminderName': pending.reminderName,
          'scheduledTime': Timestamp.fromDate(pending.scheduledTime),
          'status': 'unread',
          'createdAt': Timestamp.now(),
        });
      }

      // Log as missed with critical flag
      await _logMissedDose(pending);
    } catch (e) {
      print('Error triggering critical alert: $e');
    }
  }

  /// Mark notification as acknowledged (called when user responds)
  Future<void> acknowledgeNotification(String reminderId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('pendingNotifications')
          .doc(reminderId)
          .delete();
    } catch (e) {
      print('Error acknowledging notification: $e');
    }
  }

  /// Resolve urgent alert (called by caregiver)
  Future<void> resolveUrgentAlert(String alertId, String caregiverId) async {
    try {
      await _firestore
          .collection('urgentAlerts')
          .doc(alertId)
          .update({
        'status': 'resolved',
        'resolvedBy': caregiverId,
        'resolvedAt': Timestamp.now(),
      });
    } catch (e) {
      print('Error resolving urgent alert: $e');
    }
  }
}

