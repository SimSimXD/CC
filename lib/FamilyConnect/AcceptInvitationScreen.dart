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
        setState(() {
          _invitationData = invitationDoc.data() as Map<String, dynamic>;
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
    if (_invitationData == null) return;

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

      // Update invitation status
      await FirebaseFirestore.instance
          .collection('invitations')
          .doc(widget.invitationId)
          .update({
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
        'acceptedUserId': currentUser.uid,
      });

      if (targetUserType == 'elderly') {
        // User is accepting to become elderly for the sender
        await _createElderlyConnection(currentUser.uid, fromUserId);
      } else {
        // User is accepting to become caregiver for the sender
        await _createCaregiverConnection(currentUser.uid, fromUserId);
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

  Future<void> _createElderlyConnection(String elderlyUserId, String caregiverUserId) async {
    // Get caregiver user data
    DocumentSnapshot caregiverDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(caregiverUserId)
        .get();

    Map<String, dynamic> caregiverData = caregiverDoc.data() as Map<String, dynamic>;

    // Add elderly to caregiver's elderlyConnections
    await FirebaseFirestore.instance
        .collection('users')
        .doc(caregiverUserId)
        .collection('elderlyConnections')
        .doc(elderlyUserId)
        .set({
      'elderlyUserId': elderlyUserId,
      'elderlyName': _invitationData!['targetName'],
      'elderlyEmail': _invitationData!['toEmail'],
      'elderlyPhone': _invitationData!['targetPhone'],
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
      'invitationId': widget.invitationId,
    });

    // Add caregiver to elderly's caregiverConnections
    await FirebaseFirestore.instance
        .collection('users')
        .doc(elderlyUserId)
        .collection('caregiverConnections')
        .doc(caregiverUserId)
        .set({
      'caregiverUserId': caregiverUserId,
      'caregiverName': caregiverData['UserName'] ?? 'Caregiver',
      'caregiverEmail': caregiverData['UserEmail'] ?? '',
      'accessLevel': 'manage', // Caregivers get manage access by default
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
      'invitationId': widget.invitationId,
    });
  }

  Future<void> _createCaregiverConnection(String caregiverUserId, String elderlyUserId) async {
    // Get elderly user data
    DocumentSnapshot elderlyDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(elderlyUserId)
        .get();

    Map<String, dynamic> elderlyData = elderlyDoc.data() as Map<String, dynamic>;
    final String accessLevel = _invitationData!['accessLevel'] ?? 'view';

    // Add caregiver to elderly's caregiverConnections
    await FirebaseFirestore.instance
        .collection('users')
        .doc(elderlyUserId)
        .collection('caregiverConnections')
        .doc(caregiverUserId)
        .set({
      'caregiverUserId': caregiverUserId,
      'caregiverName': _invitationData!['targetName'],
      'caregiverEmail': _invitationData!['toEmail'],
      'accessLevel': accessLevel,
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
      'invitationId': widget.invitationId,
    });

    // Add elderly to caregiver's elderlyConnections
    await FirebaseFirestore.instance
        .collection('users')
        .doc(caregiverUserId)
        .collection('elderlyConnections')
        .doc(elderlyUserId)
        .set({
      'elderlyUserId': elderlyUserId,
      'elderlyName': elderlyData['UserName'] ?? 'Elderly',
      'elderlyEmail': elderlyData['UserEmail'] ?? '',
      'status': 'connected',
      'connectedAt': FieldValue.serverTimestamp(),
      'invitationId': widget.invitationId,
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Widget _buildInvitationDetails() {
    final isElderlyInvitation = _invitationData!['targetUserType'] == 'elderly';
    final role = isElderlyInvitation ? 'Elderly' : 'Caregiver';
    final description = isElderlyInvitation
        ? 'You are being invited to become an elderly under their care'
        : 'You are being invited to become a caregiver with ${_invitationData!['accessLevel'] == 'manage' ? 'manage' : 'view'} access';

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
              isElderlyInvitation ? Icons.elderly : Icons.health_and_safety,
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
          'You are being invited to connect as $role',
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
                  style: TextStyle(fontSize: 14, color: Colors.grey[700], fontStyle: FontStyle.italic),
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