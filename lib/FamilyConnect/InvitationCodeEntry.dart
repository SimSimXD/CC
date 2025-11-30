// InvitationCodeEntry.dart
import 'package:flutter/material.dart';

import 'AcceptInvitationScreen.dart';

class InvitationCodeEntry extends StatefulWidget {
  const InvitationCodeEntry({super.key});

  @override
  State<InvitationCodeEntry> createState() => _InvitationCodeEntryState();
}

class _InvitationCodeEntryState extends State<InvitationCodeEntry> {
  final TextEditingController _codeController = TextEditingController();
  final Color primaryColor = const Color(0xFF2E96B2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Enter Invitation Code'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 40),
            Text(
              'Enter Invitation Code',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the 6-digit code you received via SMS',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 40),
            TextField(
              controller: _codeController,
              decoration: InputDecoration(
                labelText: 'Invitation Code',
                hintText: 'e.g., ABC123',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: Icon(Icons.confirmation_number, color: primaryColor),
              ),
              style: TextStyle(fontSize: 18, letterSpacing: 1.5),
              textAlign: TextAlign.center,
              maxLength: 6,
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (_codeController.text.trim().isNotEmpty) {
                    _validateInvitationCode(_codeController.text.trim());
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () {
                // Navigate back to home
                Navigator.pop(context);
              },
              child: const Text('I don\'t have a code'),
            ),
          ],
        ),
      ),
    );
  }

  void _validateInvitationCode(String code) {
    // Navigate to AcceptInvitationScreen with the code
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AcceptInvitationScreen(invitationId: code),
      ),
    );
  }
}