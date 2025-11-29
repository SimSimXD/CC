import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddElderly extends StatefulWidget {
  const AddElderly({super.key});

  @override
  State<AddElderly> createState() => _AddElderlyState();
}

class _AddElderlyState extends State<AddElderly> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  String? _currentUserId;
  bool _isLoading = false;

  // Permission settings
  bool _canManageMeds = true;
  bool _canViewMedical = true;
  bool _canEditMedical = false;
  bool _canReceiveAlerts = true;
  String _relationshipType = 'family';

  static const Color primaryColor = Color(0xFF2E96B2);

  @override
  void initState() {
    super.initState();
    _getCurrentUser();
  }

  void _getCurrentUser() {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _currentUserId = user.uid;
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  Future<void> _sendInvitation() async {
    if (_currentUserId == null) {
      _showError('No user logged in. Please log in again.');
      return;
    }

    if (_nameController.text.trim().isEmpty) {
      _showError('Please enter elderly name');
      return;
    }
    if (_phoneController.text.trim().isEmpty) {
      _showError('Please enter phone number');
      return;
    }
    if (_emailController.text.trim().isEmpty) {
      _showError('Please enter email');
      return;
    }

    if (!_isValidEmail(_emailController.text.trim())) {
      _showError('Please enter a valid email address');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String invitationId = FirebaseFirestore.instance.collection('invitations').doc().id;

      // Create invitation data matching your exact schema
      final Map<String, dynamic> invitationData = {
        'fromUserId': _currentUserId,
        'toEmail': _emailController.text.trim().toLowerCase(),
        'message': _messageController.text.trim().isEmpty
            ? 'Please join me on CareCompanion to manage your health together'
            : _messageController.text.trim(),
        'status': 'pending',
        'permissions': {
          'canViewDependents': [], // Empty for elderly invitations
          'canManageMeds': _canManageMeds,
          'canViewMedical': _canViewMedical,
          'canEditMedical': _canEditMedical,
          'canReceiveAlerts': _canReceiveAlerts,
        },
        'relationshipType': _relationshipType,
        'sentAt': FieldValue.serverTimestamp(),
        'expiresAt': DateTime.now().add(Duration(days: 7)),
      };

      // Store in global invitations collection
      await FirebaseFirestore.instance
          .collection('invitations')
          .doc(invitationId)
          .set(invitationData);

      // Also store in user's sentInvitations subcollection with additional info
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .collection('sentInvitations')
          .doc(invitationId)
          .set({
        ...invitationData,
        'targetUserType': 'elderly',
        'targetName': _nameController.text.trim(),
        'targetPhone': _phoneController.text.trim(),
      });

      // Send SMS invitation
      await _sendSMSToElderly(_phoneController.text.trim(), invitationId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invitation sent successfully!'), backgroundColor: Colors.green),
      );
      Navigator.pop(context);
    } catch (e) {
      _showError('Failed to send invitation. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendSMSToElderly(String phoneNumber, String invitationId) async {
    // Simulate SMS sending - integrate with your SMS service (Twilio, etc.)
    String message = 'Hello! You have been invited to join CareCompanion. '
        'Download the app and use invitation code: $invitationId to create your account and connect.';

    print('SMS to: $phoneNumber');
    print('Message: $message');
    print('Invitation ID: $invitationId');

    // Store SMS log (optional)
    await FirebaseFirestore.instance
        .collection('smsLogs')
        .add({
      'to': phoneNumber,
      'invitationId': invitationId,
      'message': message,
      'sentAt': FieldValue.serverTimestamp(),
      'status': 'simulated',
    });
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Top colored area
          Container(
            height: 200,
            color: primaryColor,
            padding: const EdgeInsets.only(top: 40, left: 20, right: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Icon(Icons.arrow_back, color: primaryColor),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SizedBox(height: 6),
                      Text(
                        'Invite Elderly',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Send invitation to elderly family member',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 150,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 4),
                    const Text(
                      'Send invitation to elderly to connect their account',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                    const SizedBox(height: 24),

                    // Name Field
                    _buildInputField(
                      iconData: Icons.person,
                      hint: 'Elderly Full Name',
                      controller: _nameController,
                      keyboardType: TextInputType.name,
                    ),
                    const SizedBox(height: 16),

                    // Phone Number Field
                    _buildInputField(
                      iconData: Icons.phone,
                      hint: 'Phone Number',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),

                    // Email Field
                    _buildInputField(
                      iconData: Icons.email,
                      hint: 'Email Address',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),

                    // Optional Message Field
                    _buildInputField(
                      iconData: Icons.message,
                      hint: 'Optional Message (optional)',
                      controller: _messageController,
                      keyboardType: TextInputType.text,
                    ),
                    const SizedBox(height: 24),

                    // Permissions Section
                    _buildPermissionsSection(),
                    const SizedBox(height: 24),

                    // Relationship Type
                    _buildRelationshipSection(),
                    const SizedBox(height: 24),

                    // Information Box
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info, color: primaryColor, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'How it works:',
                                style: TextStyle(
                                  color: primaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'An invitation SMS will be sent. The elderly will need to:'
                                '\n• Download CareCompanion app'
                                '\n• Create their own account'
                                '\n• Accept your invitation to connect'
                                '\n• You will see them in your elderly connections',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Send Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _sendInvitation,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                            : const Text('Send Invitation', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 120,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 8, offset: const Offset(0, 4))],
                ),
                child: const Center(
                  child: Icon(Icons.people_alt, size: 36, color: primaryColor),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required IconData iconData,
    required String hint,
    required TextEditingController controller,
    required TextInputType keyboardType,
  }) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(iconData, color: primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                hintStyle: TextStyle(color: Colors.grey.shade500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Permissions:',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        const SizedBox(height: 12),
        _buildPermissionSwitch(
          title: 'Can Manage Medications',
          value: _canManageMeds,
          onChanged: (value) => setState(() => _canManageMeds = value),
        ),
        _buildPermissionSwitch(
          title: 'Can View Medical Information',
          value: _canViewMedical,
          onChanged: (value) => setState(() => _canViewMedical = value),
        ),
        _buildPermissionSwitch(
          title: 'Can Edit Medical Information',
          value: _canEditMedical,
          onChanged: (value) => setState(() => _canEditMedical = value),
        ),
        _buildPermissionSwitch(
          title: 'Can Receive Emergency Alerts',
          value: _canReceiveAlerts,
          onChanged: (value) => setState(() => _canReceiveAlerts = value),
        ),
      ],
    );
  }

  Widget _buildRelationshipSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Relationship Type:',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _relationshipType,
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          items: const [
            DropdownMenuItem(value: 'family', child: Text('Family Member')),
            DropdownMenuItem(value: 'friend', child: Text('Friend')),
            DropdownMenuItem(value: 'caregiver', child: Text('Professional Caregiver')),
            DropdownMenuItem(value: 'other', child: Text('Other')),
          ],
          onChanged: (value) => setState(() => _relationshipType = value!),
        ),
      ],
    );
  }

  Widget _buildPermissionSwitch({
    required String title,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontSize: 14)),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }
}