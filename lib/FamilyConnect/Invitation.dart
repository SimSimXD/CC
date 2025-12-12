import 'dart:math';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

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

  // Country code dropdown
  String _selectedCountryCode = '60'; // Default: Malaysia (+60)
  final List<Map<String, String>> _countryCodes = [
    {'code': '60', 'name': 'Malaysia (+60)'},
    {'code': '65', 'name': 'Singapore (+65)'},
    {'code': '62', 'name': 'Indonesia (+62)'},
    {'code': '63', 'name': 'Philippines (+63)'},
    {'code': '66', 'name': 'Thailand (+66)'},
    {'code': '84', 'name': 'Vietnam (+84)'},
    {'code': '91', 'name': 'India (+91)'},
    {'code': '86', 'name': 'China (+86)'},
    {'code': '1', 'name': 'USA/Canada (+1)'},
    {'code': '44', 'name': 'UK (+44)'},
    {'code': '61', 'name': 'Australia (+61)'},
    {'code': '64', 'name': 'New Zealand (+64)'},
  ];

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

  // Generate 6-digit alphanumeric code
  String _generateInvitationCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        6,
            (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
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
      // Generate 6-digit invitation code
      final String invitationCode = _generateInvitationCode();

      // Combine country code with phone number
      final String fullPhoneNumber = '+$_selectedCountryCode${_phoneController.text.trim().replaceAll(RegExp(r'[^0-9]'), '')}';

      // Create invitation data matching your Firestore structure
      final Map<String, dynamic> invitationData = {
        'fromUserId': _currentUserId,
        'toEmail': _emailController.text.trim().toLowerCase(),
        'targetUserType': widget.targetUserType,
        'targetName': _nameController.text.trim(),
        'targetPhone': fullPhoneNumber,
        'countryCode': _selectedCountryCode,
        'accessLevel': _accessLevel,
        'message': _messageController.text.trim().isEmpty
            ? 'Please join me on CareCompanion to manage health together'
            : _messageController.text.trim(),
        'status': 'pending',
        'invitationCode': invitationCode, // Store the 6-digit code
        'sentAt': FieldValue.serverTimestamp(),
        'expiresAt': DateTime.now().add(Duration(days: 7)),
      };

      // Store in global invitations collection
      await FirebaseFirestore.instance
          .collection('invitations')
          .doc(invitationCode) // Use invitation code as document ID
          .set(invitationData);

      // Store in user's sentInvitations subcollection
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .collection('sentInvitations')
          .doc(invitationCode)
          .set(invitationData);

      // Send WhatsApp invitation
      await _sendWhatsAppInvitation(
        fullPhoneNumber,
        invitationCode,
      );

      if (!mounted) return;
      _showSuccessDialog(invitationCode);
    } catch (e) {
      print("Error sending invitation: $e");
      _showError('Failed to send invitation. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendWhatsAppInvitation(String phone, String invitationCode) async {
    try {
      String message =
          "Hello! You have been invited to join CareCompanion as a ${widget.targetUserType}. "
          "Install the app and use invitation code: $invitationCode to connect with your family.\n\n"
          "Invitation Code: $invitationCode";

      // Remove + from phone number for wa.me
      final formattedPhone = phone.replaceAll('+', '');

      final url = "https://wa.me/$formattedPhone?text=${Uri.encodeComponent(message)}";

      // Use launchUrl for newer versions
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      } else {
        // Try alternative format
        final altUrl = "https://wa.me/+$formattedPhone?text=${Uri.encodeComponent(message)}";
        await launchUrl(
          Uri.parse(altUrl),
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (e) {
      print("WhatsApp launch error: $e");
      _showError("Failed to open WhatsApp. Please check the phone number.");
    }
  }

  void _showSuccessDialog(String invitationCode) {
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
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor),
              ),
              child: Column(
                children: [
                  Text(
                    "Invitation Code",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    invitationCode,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "Share this code with the recipient",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12),
            Text(
              "They will receive the invitation through WhatsApp or any messaging app you select.",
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
    // Remove any non-digit characters for validation
    final digitsOnly = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return digitsOnly.length >= 7; // At least 7 digits after country code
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
                      // Name Field
                      _buildNameField(),
                      SizedBox(height: 16),

                      // Phone Number Field with Country Code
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
        Row(
          children: [
            // Country Code Dropdown
            Container(
              height: 56,
              width: 120,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCountryCode,
                    isExpanded: true,
                    icon: Icon(Icons.arrow_drop_down, color: primaryColor, size: 24),
                    style: TextStyle(fontSize: 16, color: Colors.black87),
                    items: _countryCodes.map((country) {
                      return DropdownMenuItem<String>(
                        value: country['code'],
                        child: Text(
                          '+${country['code']}',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCountryCode = value!;
                      });
                    },
                  ),
                ),
              ),
            ),
            SizedBox(width: 12),
            // Phone Number Input
            Expanded(
              child: Container(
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
                          hintText: 'Phone number',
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
            ),
          ],
        ),
        SizedBox(height: 8),
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey),
          ),
          child: Row(
            children: [
              Icon(Icons.info, color: primaryColor, size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Full number: +$_selectedCountryCode ${_phoneController.text}',
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 13,
                  ),
                ),
              ),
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