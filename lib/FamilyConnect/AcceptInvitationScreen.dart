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
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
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
      if (currentUser.email?.toLowerCase() != _invitationData!['elderlyEmail']) {
        _showError('This invitation is for a different email address');
        return;
      }

      // Update invitation status
      await FirebaseFirestore.instance
          .collection('invitations')
          .doc(widget.invitationId)
          .update({
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
        'elderlyUserId': currentUser.uid,
      });

      // Add elderly to sender's elderlyConnections
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_invitationData!['senderUserId'])
          .collection('elderlyConnections')
          .doc(currentUser.uid)
          .set({
        'elderlyUserId': currentUser.uid,
        'elderlyName': _invitationData!['elderlyName'],
        'elderlyEmail': _invitationData!['elderlyEmail'],
        'elderlyPhone': _invitationData!['elderlyPhone'],
        'connectedAt': FieldValue.serverTimestamp(),
        'invitationId': widget.invitationId,
      });

      // Add sender to elderly's caregiverConnections
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('caregiverConnections')
          .doc(_invitationData!['senderUserId'])
          .set({
        'caregiverUserId': _invitationData!['senderUserId'],
        'caregiverName': _invitationData!['senderName'],
        'caregiverEmail': _invitationData!['senderEmail'],
        'connectedAt': FieldValue.serverTimestamp(),
        'invitationId': widget.invitationId,
      });

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invitation accepted successfully!'), backgroundColor: Colors.green),
      );

      Navigator.popUntil(context, (route) => route.isFirst);

    } catch (e) {
      _showError('Failed to accept invitation. Please try again.');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accept Invitation'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _invitationData == null
          ? const Center(child: Text('Invitation not found or expired'))
          : Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Connection Request',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              'From: ${_invitationData!['senderName']}',
              style: const TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 30),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Elderly Information:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Text('Name: ${_invitationData!['elderlyName']}'),
                    Text('Phone: ${_invitationData!['elderlyPhone']}'),
                    Text('Email: ${_invitationData!['elderlyEmail']}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'By accepting, you allow ${_invitationData!['senderName']} to view your health information and assist with medication management.',
              style: const TextStyle(color: Colors.grey),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _acceptInvitation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E96B2),
                  padding: const EdgeInsets.symmetric(vertical: 15),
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
          ],
        ),
      ),
    );
  }
}