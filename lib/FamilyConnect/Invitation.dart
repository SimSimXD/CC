import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// In Invitation.dart
class InvitationScreen extends StatefulWidget {
  final String targetUserType; // 'elderly' or 'caregiver'

  const InvitationScreen({super.key, this.targetUserType = 'elderly'});

  @override
  State<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends State<InvitationScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  String? _currentUserId;
  bool _isLoading = false;
  String _accessLevel = 'view'; // 'view' or 'manage' - for caregivers

  // Form validation
  final _formKey = GlobalKey<FormState>();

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
    }
  }

  Future<void> _sendInvitation() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_currentUserId == null) {
      _showError('No user logged in. Please log in again.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String invitationId = FirebaseFirestore.instance.collection('invitations').doc().id;

      // Create invitation data matching your Firestore structure
      final Map<String, dynamic> invitationData = {
        'fromUserId': _currentUserId,
        'toEmail': _emailController.text.trim().toLowerCase(),
        'targetUserType': widget.targetUserType,
        'targetName': _nameController.text.trim(),
        'targetPhone': _phoneController.text.trim(),
        'accessLevel': _accessLevel,
        'message': _messageController.text.trim().isEmpty
            ? 'Please join me on CareCompanion to manage health together'
            : _messageController.text.trim(),
        'status': 'pending',
        'sentAt': FieldValue.serverTimestamp(),
        'expiresAt': DateTime.now().add(Duration(days: 7)),
      };

      // Store in global invitations collection
      await FirebaseFirestore.instance
          .collection('invitations')
          .doc(invitationId)
          .set(invitationData);

      // Store in user's sentInvitations subcollection
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .collection('sentInvitations')
          .doc(invitationId)
          .set(invitationData);

      // Send SMS invitation
      await _sendSMSInvitation(_phoneController.text.trim(), invitationId);

      if (!mounted) return;
      _showSuccessDialog();
    } catch (e) {
      print("Error sending invitation: $e");
      _showError('Failed to send invitation. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendSMSInvitation(String phoneNumber, String invitationId) async {
    String message = 'Hello! You have been invited to join CareCompanion as a ${widget.targetUserType}. '
        'Download the app and use invitation code: $invitationId to create your account and connect.';

    print('SMS to: $phoneNumber');
    print('Message: $message');
    print('Invitation ID: $invitationId');

    // Store SMS log
    await FirebaseFirestore.instance.collection('smsLogs').add({
      'to': phoneNumber,
      'invitationId': invitationId,
      'message': message,
      'sentAt': FieldValue.serverTimestamp(),
      'status': 'sent',
    });
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 12),
            Text(
              "Invitation Sent!",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Your invitation has been sent successfully to ${_nameController.text}.",
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 16),
            Text(
              "They will receive an SMS with the invitation code to create their account.",
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("OK", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    ).then((_) => Navigator.pop(context));
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  bool _isValidPhone(String phone) {
    final phoneRegex = RegExp(r'^[+]*[(]{0,1}[0-9]{1,4}[)]{0,1}[-\s\./0-9]*$');
    return phoneRegex.hasMatch(phone) && phone.length >= 10;
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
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

  @override
  Widget build(BuildContext context) {
    final isElderly = widget.targetUserType == 'elderly';
    final title = isElderly ? 'Invite Elderly' : 'Invite Caregiver';
    final description = isElderly
        ? 'Send invitation to elderly family member'
        : 'Invite caregiver to help manage elderly health';

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header with background color
          Container(
            height: 200,
            color: primaryColor,
            padding: const EdgeInsets.only(top: 40, left: 20, right: 20),
            child: Column(
              children: [
                // Back button and title row
                Row(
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
                        child: Center(
                          child: Icon(Icons.arrow_back, color: primaryColor),
                        ),
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 6),
                          Text(
                            title,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            description,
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
                // Icon in the header
                Expanded(
                  child: Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 8,
                              offset: Offset(0, 4)
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          isElderly ? Icons.elderly : Icons.health_and_safety,
                          size: 36,
                          color: primaryColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Form content
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isElderly
                            ? 'Send invitation to elderly to connect their account'
                            : 'Invite caregiver to help manage elderly health data',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 24),

                      // Name Field
                      _buildNameField(),
                      SizedBox(height: 16),

                      // Phone Number Field
                      _buildPhoneField(),
                      SizedBox(height: 16),

                      // Email Field
                      _buildEmailField(),
                      SizedBox(height: 16),

                      // Access Level Section (for caregivers only)
                      if (!isElderly) ...[
                        _buildAccessLevelSection(),
                        SizedBox(height: 16),
                      ],

                      // Optional Message Field
                      _buildMessageField(),
                      SizedBox(height: 24),

                      // Information Box
                      _buildInformationBox(isElderly),
                      SizedBox(height: 24),

                      // Send Button
                      _buildSendButton(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.targetUserType == 'elderly' ? 'Elderly' : 'Caregiver'} Name *',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        Container(
          height: 56,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              SizedBox(width: 16),
              Icon(Icons.person, color: primaryColor, size: 22),
              SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'Enter full name',
                    border: InputBorder.none,
                    hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                  ),
                  style: TextStyle(fontSize: 16),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a name';
                    }
                    if (value.trim().length < 2) {
                      return 'Name must be at least 2 characters';
                    }
                    return null;
                  },
                ),
              ),
              SizedBox(width: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Phone Number *',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        Container(
          height: 56,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              SizedBox(width: 16),
              Icon(Icons.phone, color: primaryColor, size: 22),
              SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    hintText: 'Enter phone number',
                    border: InputBorder.none,
                    hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                  ),
                  style: TextStyle(fontSize: 16),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a phone number';
                    }
                    if (!_isValidPhone(value.trim())) {
                      return 'Please enter a valid phone number';
                    }
                    return null;
                  },
                ),
              ),
              SizedBox(width: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Email Address *',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        Container(
          height: 56,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              SizedBox(width: 16),
              Icon(Icons.email, color: primaryColor, size: 22),
              SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: 'Enter email address',
                    border: InputBorder.none,
                    hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                  ),
                  style: TextStyle(fontSize: 16),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter an email address';
                    }
                    if (!_isValidEmail(value.trim())) {
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),
              ),
              SizedBox(width: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMessageField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Optional Message',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              SizedBox(width: 16),
              Icon(Icons.message, color: primaryColor, size: 22),
              SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _messageController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Add a personal message (optional)',
                    border: InputBorder.none,
                    hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                  ),
                  style: TextStyle(fontSize: 16),
                ),
              ),
              SizedBox(width: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAccessLevelSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Access Level *',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _accessLevel,
                isExpanded: true,
                icon: Icon(Icons.arrow_drop_down, color: primaryColor, size: 28),
                style: TextStyle(fontSize: 16, color: Colors.black87),
                items: [
                  DropdownMenuItem(
                    value: 'view',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('View Only', style: TextStyle(fontWeight: FontWeight.w600)),
                        SizedBox(height: 2),
                        Text(
                          'Can view elderly health data',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'manage',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Manage Access', style: TextStyle(fontWeight: FontWeight.w600)),
                        SizedBox(height: 2),
                        Text(
                          'Can view and manage health data',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _accessLevel = value!),
              ),
            ),
          ),
        ),
        SizedBox(height: 8),
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: primaryColor.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Icon(
                _accessLevel == 'view' ? Icons.visibility : Icons.edit,
                color: primaryColor,
                size: 16,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  _accessLevel == 'view'
                      ? 'Caregiver can view health data but cannot make changes'
                      : 'Caregiver can view and manage health data including medications',
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInformationBox(bool isElderly) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primaryColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info, color: primaryColor, size: 20),
              SizedBox(width: 8),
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
          SizedBox(height: 12),
          Text(
            isElderly
                ? '• An invitation SMS will be sent with a unique code\n'
                '• The elderly needs to download CareCompanion app\n'
                '• They create their account as "Elderly" type\n'
                '• They enter the invitation code to connect\n'
                '• You can then manage their health data'
                : '• An invitation SMS will be sent with a unique code\n'
                '• The caregiver needs to download CareCompanion app\n'
                '• They create their account as "Caregiver" type\n'
                '• They enter the invitation code to connect\n'
                '• They can access elderly health data based on access level',
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSendButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _sendInvitation,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
          shadowColor: primaryColor.withOpacity(0.3),
        ),
        child: _isLoading
            ? SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.send, size: 20),
            SizedBox(width: 8),
            Text(
              'Send Invitation',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}