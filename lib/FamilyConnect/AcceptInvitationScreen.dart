import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AcceptInvitationScreen extends StatefulWidget {
  final String invitationId;

  const AcceptInvitationScreen({super.key, required this.invitationId});

  @override
  State<AcceptInvitationScreen> createState() => _AcceptInvitationScreenState();
}

class _AcceptInvitationScreenState extends State<AcceptInvitationScreen> {
  Map<String, dynamic>? _invitationData;
  Map<String, dynamic>? _inviterData;
  bool _isLoading = true;
  bool _isProcessing = false;
  final Color primaryColor = const Color(0xFF2E96B2);

  @override
  void initState() {
    super.initState();
    _fetchInvitationData();
  }

  Future<void> _fetchInvitationData() async {
    try {
      DocumentSnapshot invitationDoc = await FirebaseFirestore.instance
          .collection('invitations')
          .doc(widget.invitationId)
          .get();

      if (invitationDoc.exists) {
        _invitationData = invitationDoc.data() as Map<String, dynamic>;

        // Also fetch inviter's data
        if (_invitationData!['fromUserId'] != null) {
          DocumentSnapshot inviterDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(_invitationData!['fromUserId'])
              .get();

          if (inviterDoc.exists) {
            _inviterData = inviterDoc.data() as Map<String, dynamic>;
          }
        }

        setState(() {
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
        _showError('Invitation not found or expired');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error loading invitation');
    }
  }

  Future<void> _acceptInvitation() async {
    if (_invitationData == null || _inviterData == null) return;

    setState(() => _isProcessing = true);

    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        _showError('Please log in to accept invitation');
        return;
      }

      // Verify current user matches invitation email
      if (currentUser.email?.toLowerCase() != _invitationData!['toEmail']?.toLowerCase()) {
        _showError('This invitation is for ${_invitationData!['toEmail']}. '
            'Please log in with that email address.');
        return;
      }

      // Check if invitation is still pending
      if (_invitationData!['status'] != 'pending') {
        _showError('This invitation has already been ${_invitationData!['status']}');
        return;
      }

      final String targetUserType = _invitationData!['targetUserType'] ?? 'elderly';
      final String fromUserId = _invitationData!['fromUserId'];
      final String currentUserId = currentUser.uid;

      // Get current user data from users collection
      DocumentSnapshot currentUserDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .get();

      if (!currentUserDoc.exists) {
        _showError('User profile not found. Please complete your profile first.');
        return;
      }

      Map<String, dynamic> currentUserData = currentUserDoc.data() as Map<String, dynamic>;

      // Update invitation status
      await FirebaseFirestore.instance
          .collection('invitations')
          .doc(widget.invitationId)
          .update({
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
        'acceptedUserId': currentUserId,
      });

      if (targetUserType == 'elderly') {
        // U00001 invites U00003 as elderly
        // Current user becomes elderly for the inviter
        await _createElderlyConnection(currentUserId, fromUserId, currentUserData);
      } else {
        // U00001 invites U00002 as caregiver
        // Both users are caregivers - they connect as fellow caregivers
        await _createCaregiverConnection(currentUserId, fromUserId, currentUserData);
      }

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invitation accepted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate to home screen
      Navigator.popUntil(context, (route) => route.isFirst);

    } catch (e) {
      print("Error accepting invitation: $e");
      _showError('Failed to accept invitation. Please try again.');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _createElderlyConnection(
      String elderlyUserId,
      String caregiverUserId,
      Map<String, dynamic> elderlyUserData
      ) async {
    // Current user becomes elderly for the inviter (who is caregiver)

    // 1. Add elderly (current user) to inviter's elderlyConnections
    await FirebaseFirestore.instance
        .collection('users')
        .doc(caregiverUserId)
        .collection('elderlyConnections')
        .doc(elderlyUserId)
        .set({
      'elderlyUserId': elderlyUserId,
      'elderlyName': _invitationData!['targetName'] ?? elderlyUserData['UserName'] ?? 'Elderly',
      'elderlyEmail': elderlyUserData['UserEmail'] ?? '',
      'elderlyPhone': _invitationData!['targetPhone'] ?? elderlyUserData['phone'] ?? '',
      'userType': 'elderly',
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
      'invitationId': widget.invitationId,
    });

    // 2. Add inviter (caregiver) to elderly's caregiverConnections
    await FirebaseFirestore.instance
        .collection('users')
        .doc(elderlyUserId)
        .collection('caregiverConnections')
        .doc(caregiverUserId)
        .set({
      'caregiverUserId': caregiverUserId,
      'caregiverName': _inviterData!['UserName'] ?? 'Caregiver',
      'caregiverEmail': _inviterData!['UserEmail'] ?? '',
      'userType': 'caregiver',
      'accessLevel': 'manage', // Elderly's caregiver gets manage access
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
      'invitationId': widget.invitationId,
    });
  }

  Future<void> _createCaregiverConnection(
      String caregiverUserId,
      String inviterUserId,
      Map<String, dynamic> caregiverUserData
      ) async {
    final String accessLevel = _invitationData!['accessLevel'] ?? 'view';
    final String inviterName = _inviterData!['UserName'] ?? 'Caregiver';

    // Both users are caregivers - creating peer-to-peer caregiver connection

    // 1. Add current user (caregiver) to inviter's caregiverConnections
    await FirebaseFirestore.instance
        .collection('users')
        .doc(inviterUserId)
        .collection('caregiverConnections')
        .doc(caregiverUserId)
        .set({
      'caregiverUserId': caregiverUserId,
      'caregiverName': _invitationData!['targetName'] ?? caregiverUserData['UserName'] ?? 'Caregiver',
      'caregiverEmail': caregiverUserData['UserEmail'] ?? '',
      'caregiverPhone': _invitationData!['targetPhone'] ?? caregiverUserData['phone'] ?? '',
      'userType': 'caregiver',
      'accessLevel': accessLevel,
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
      'invitationId': widget.invitationId,
      'connectionType': 'peer_caregiver', // To identify this is a caregiver-to-caregiver connection
    });

    // 2. Add inviter (caregiver) to current user's caregiverConnections
    // For symmetry and easier querying
    await FirebaseFirestore.instance
        .collection('users')
        .doc(caregiverUserId)
        .collection('caregiverConnections')
        .doc(inviterUserId)
        .set({
      'caregiverUserId': inviterUserId,
      'caregiverName': inviterName,
      'caregiverEmail': _inviterData!['UserEmail'] ?? '',
      'userType': 'caregiver',
      'accessLevel': 'manage', // Give reciprocal manage access by default
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
      'invitationId': widget.invitationId,
      'connectionType': 'peer_caregiver',
      'isReciprocal': true, // Mark this as the reciprocal connection
    });

    // 3. Share existing elderly connections between caregivers
    await _shareElderlyConnections(inviterUserId, caregiverUserId, inviterName);
  }

  Future<void> _shareElderlyConnections(
      String inviterUserId,
      String newCaregiverUserId,
      String inviterName
      ) async {
    try {
      // Get all elderly that the inviter is caring for
      final elderlyConnectionsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(inviterUserId)
          .collection('elderlyConnections')
          .get();

      // For each elderly that the inviter cares for, add the new caregiver
      for (var doc in elderlyConnectionsSnapshot.docs) {
        final elderlyData = doc.data();
        final elderlyUserId = doc.id;

        // Add new caregiver to elderly's caregiverConnections (with view access by default)
        await FirebaseFirestore.instance
            .collection('users')
            .doc(elderlyUserId)
            .collection('caregiverConnections')
            .doc(newCaregiverUserId)
            .set({
          'caregiverUserId': newCaregiverUserId,
          'caregiverName': _invitationData!['targetName'] ?? 'Caregiver',
          'caregiverEmail': _invitationData!['toEmail'] ?? '',
          'userType': 'caregiver',
          'accessLevel': 'view', // New caregivers get view access by default for shared elderly
          'status': 'connected',
          'connectedAt': FieldValue.serverTimestamp(),
          'sharedBy': inviterUserId,
          'invitationId': widget.invitationId,
        });

        // Add elderly to new caregiver's elderlyConnections
        await FirebaseFirestore.instance
            .collection('users')
            .doc(newCaregiverUserId)
            .collection('elderlyConnections')
            .doc(elderlyUserId)
            .set({
          'elderlyUserId': elderlyUserId,
          'elderlyName': elderlyData['elderlyName'] ?? 'Elderly',
          'elderlyEmail': elderlyData['elderlyEmail'] ?? '',
          'userType': 'elderly',
          'status': 'connected',
          'connectedAt': FieldValue.serverTimestamp(),
          'sharedBy': inviterUserId,
          'invitationId': widget.invitationId,
        });
      }
    } catch (e) {
      print("Error sharing elderly connections: $e");
      // Don't fail the whole process if sharing fails
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Widget _buildInvitationDetails() {
    if (_invitationData == null || _inviterData == null) {
      return Container();
    }

    final isElderlyInvitation = _invitationData!['targetUserType'] == 'elderly';
    final role = isElderlyInvitation ? 'Elderly' : 'Caregiver';
    final inviterName = _inviterData!['UserName'] ?? 'Inviter';

    String description;
    if (isElderlyInvitation) {
      description = '$inviterName is inviting you to join as their elderly family member';
    } else {
      description = '$inviterName is inviting you to join as a fellow caregiver\n\n'
          'You will be able to:'
          '\n• Collaborate on care plans'
          '\n• View shared elderly profiles'
          '\n• ${_invitationData!['accessLevel'] == 'manage' ? 'Manage medication schedules' : 'View medication schedules'}'
          '\n• Coordinate care activities';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isElderlyInvitation ? Icons.elderly : Icons.people,
              size: 40,
              color: primaryColor,
            ),
          ),
        ),
        const SizedBox(height: 20),

        Text(
          'Connection Invitation',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey[800]),
        ),
        const SizedBox(height: 8),

        Text(
          isElderlyInvitation
              ? 'You are being invited by $inviterName to join as elderly'
              : '$inviterName wants you to join as a caregiver',
          style: TextStyle(fontSize: 16, color: Colors.grey[600]),
        ),
        const SizedBox(height: 30),

        // Invitation Details Card
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invitation Details:',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor),
                ),
                const SizedBox(height: 16),

                _buildDetailRow('Invited By:', inviterName),
                _buildDetailRow('Your Role:', role),
                _buildDetailRow('Your Name:', _invitationData!['targetName'] ?? 'Not provided'),
                _buildDetailRow('Your Email:', _invitationData!['toEmail'] ?? 'Not provided'),
                if (_invitationData!['targetPhone'] != null)
                  _buildDetailRow('Your Phone:', _invitationData!['targetPhone']),

                if (!isElderlyInvitation) ...[
                  const SizedBox(height: 8),
                  _buildDetailRow('Access Level:',
                      _invitationData!['accessLevel'] == 'manage' ? 'Manage Access' : 'View Only'),
                ],

                const SizedBox(height: 12),
                Divider(),
                const SizedBox(height: 8),

                Text(
                  description,
                  style: TextStyle(fontSize: 14, color: Colors.grey[700], height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey[700]),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[800]),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Accept Invitation'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _invitationData == null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Invitation Not Found',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              'This invitation may have expired or been cancelled',
              style: TextStyle(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      )
          : Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInvitationDetails(),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _acceptInvitation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: _isProcessing
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(color: Colors.white),
                )
                    : const Text(
                  'Accept Invitation',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: _isProcessing ? null : () => Navigator.pop(context),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}