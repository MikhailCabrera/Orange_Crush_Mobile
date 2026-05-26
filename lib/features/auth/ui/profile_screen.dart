import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/features/auth/data/auth_repository.dart';
import 'package:orange_crush_mobile/features/auth/ui/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = AuthRepository();
  final _firestoreService = FirestoreService();
  final _licController = TextEditingController(text: sessionUser.licenseNumber);
  bool _isUploading = false;
  DateTime? _licenseExpiryDate;

  Future<void> _pickExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _licenseExpiryDate ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.orange,
              onPrimary: Colors.white,
              surface: AppTheme.darkCard,
              onSurface: AppTheme.text,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _licenseExpiryDate = picked);
  }

  void _submitKyc() async {
    if (_licController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Driver license number is required.'), backgroundColor: AppTheme.yellow),
      );
      return;
    }

    if (_licenseExpiryDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ License expiration date is required.'), backgroundColor: AppTheme.yellow),
      );
      return;
    }

    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);

    if (image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ A photo of your Driver\'s License is required.'), backgroundColor: AppTheme.yellow),
      );
      return;
    }

    setState(() => _isUploading = true);

    final success = await _auth.submitKyc(
      licenseNumber: _licController.text.trim(),
      filePath: image.path,
      licenseExpiryDate: _licenseExpiryDate!,
    );

    if (!mounted) return;
    setState(() => _isUploading = false);

    if (success) {
      setState(() {
        sessionUser.licenseNumber = _licController.text.trim();
        sessionUser.kycStatus = 'pending';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ License uploaded! Admin will review shortly.'), backgroundColor: AppTheme.green),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ KYC upload failed. Please try again.'), backgroundColor: AppTheme.red),
      );
    }
  }

  void _handleLogout() async {
    await _auth.logout();
    // Reset global session
    sessionUser = UserProfile();
    userBookings = [];
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  void _showChangePasswordDialog() {
    final passController = TextEditingController();
    final confirmController = TextEditingController();
    bool isChanging = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF191B26),
          title: const Text('Change Password', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Enter your new secure password below.', style: TextStyle(color: Colors.white54, fontSize: 13)),
              const SizedBox(height: 16),
              TextField(
                controller: passController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'New Password',
                  hintStyle: const TextStyle(color: Colors.white24),
                  filled: true,
                  fillColor: AppTheme.dark,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Confirm New Password',
                  hintStyle: const TextStyle(color: Colors.white24),
                  filled: true,
                  fillColor: AppTheme.dark,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: isChanging ? null : () async {
                if (passController.text.isEmpty || passController.text != confirmController.text) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⚠️ Passwords do not match.')));
                  return;
                }
                setDialogState(() => isChanging = true);
                final success = await _auth.changePassword(passController.text);
                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success ? '✅ Password updated!' : '❌ Failed to update password. Try logging in again.'),
                    backgroundColor: success ? AppTheme.green : AppTheme.red,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange, foregroundColor: Colors.white),
              child: isChanging
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile', style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Avatar + Name
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppTheme.orange.withOpacity(0.12),
                    child: Text(
                      sessionUser.firstName.isNotEmpty ? sessionUser.firstName[0].toUpperCase() : 'U',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppTheme.orangeLight),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(sessionUser.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_outline, color: AppTheme.muted, size: 12),
                      const SizedBox(width: 4),
                      Text(sessionUser.email, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            const Text('PERSONAL DETAILS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDim)),
            const SizedBox(height: 12),
            _buildInfoTile('Phone Number', sessionUser.phone.isNotEmpty ? sessionUser.phone : 'N/A'),
            _buildInfoTile('Email Address', sessionUser.email),
            const Divider(color: AppTheme.line),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _showChangePasswordDialog,
              icon: const Icon(Icons.password, size: 18),
              label: const Text('Change Security Password'),
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: AppTheme.orangeLight,
                padding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 24),

            const Text('LICENSE KYC VERIFICATION', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDim)),
            const SizedBox(height: 12),
            StreamBuilder<Map<String, dynamic>>(
              stream: _firestoreService.getUserStream(sessionUser.uid),
              builder: (context, snapshot) {
                final userData = snapshot.data ?? {};
                String kycStatus = userData['kycStatus']?.toString() ?? sessionUser.kycStatus;
                final licenseNumber = userData['licenseNumber']?.toString() ?? sessionUser.licenseNumber;

                // Auto-unverify if license is expired
                if (kycStatus == 'verified' && userData.containsKey('licenseExpiryDate')) {
                  final expiryStr = userData['licenseExpiryDate']?.toString();
                  if (expiryStr != null && expiryStr.isNotEmpty) {
                    final expiryDate = DateTime.tryParse(expiryStr);
                    if (expiryDate != null && expiryDate.isBefore(DateTime.now())) {
                      kycStatus = 'unverified';
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        _firestoreService.updateProfile(sessionUser.uid, {
                          'kycStatus': 'unverified',
                          'kycNote': 'Auto-unverified: license expired on $expiryStr',
                        });
                      });
                    }
                  }
                }

                // Sync global session state so other screens see the update
                sessionUser.kycStatus = kycStatus;
                sessionUser.licenseNumber = licenseNumber;

                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.darkCard,
                    border: Border.all(color: AppTheme.line),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('KYC Driver Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          _buildKycBadge(kycStatus),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (kycStatus == 'unverified') ...[
                        const Text(
                          'Please enter your driver license number and upload a clear photo to complete verification before booking vehicles.',
                          style: TextStyle(color: AppTheme.muted, fontSize: 12),
                        ),
                        const SizedBox(height: 16),
                        TextField(controller: _licController, decoration: const InputDecoration(hintText: 'e.g. N01-23-456789')),
                        const SizedBox(height: 12),
                        // Expiry date picker
                        GestureDetector(
                          onTap: _pickExpiryDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: AppTheme.dark,
                              border: Border.all(
                                color: _licenseExpiryDate == null ? AppTheme.red.withValues(alpha: 0.5) : AppTheme.orange.withValues(alpha: 0.4),
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today,
                                  size: 16,
                                  color: _licenseExpiryDate == null ? AppTheme.muted : AppTheme.orangeLight,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _licenseExpiryDate == null
                                      ? 'License Expiry Date (Required)'
                                      : 'Expires: ${_licenseExpiryDate!.month}/${_licenseExpiryDate!.day}/${_licenseExpiryDate!.year}',
                                  style: TextStyle(
                                    color: _licenseExpiryDate == null ? AppTheme.muted : AppTheme.text,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _isUploading ? null : _submitKyc,
                          icon: _isUploading
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.upload_file, size: 16),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.orange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          label: Text(_isUploading ? 'Uploading...' : 'Pick Image & Upload License'),
                        ),
                      ] else if (kycStatus == 'pending') ...[
                        const Row(
                          children: [
                            Icon(Icons.hourglass_empty, color: AppTheme.yellow, size: 18),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Your documentation is under review by our admin team. This usually takes 5-10 minutes.',
                                style: TextStyle(color: AppTheme.muted, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ] else if (kycStatus == 'rejected') ...[
                        Row(
                          children: [
                            const Icon(Icons.error_outline, color: AppTheme.red, size: 18),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Your documentation was rejected. Please re-upload a clearer photo of your license.',
                                style: TextStyle(color: AppTheme.muted, fontSize: 12),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _firestoreService.updateProfile(sessionUser.uid, {'kycStatus': 'unverified'});
                                setState(() => sessionUser.kycStatus = 'unverified');
                              },
                              child: const Text('RE-TRY', style: TextStyle(color: AppTheme.orange, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ] else ...[
                        Row(
                          children: [
                            const Icon(Icons.verified, color: AppTheme.green, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('License: $licenseNumber', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  const SizedBox(height: 2),
                                  const Text('Verified Self-Drive Renter Account', style: TextStyle(color: AppTheme.muted, fontSize: 11)),
                                  if (userData['licenseExpiryDate'] != null) ...[
                                    const SizedBox(height: 4),
                                    Builder(builder: (ctx) {
                                      final expiryDate = DateTime.tryParse(userData['licenseExpiryDate'].toString());
                                      if (expiryDate == null) return const SizedBox.shrink();
                                      final daysLeft = expiryDate.difference(DateTime.now()).inDays;
                                      final isExpiringSoon = daysLeft <= 30;
                                      return Text(
                                        'Expires: ${expiryDate.month}/${expiryDate.day}/${expiryDate.year}${isExpiringSoon ? '  ⚠️ Expiring soon!' : ''}',
                                        style: TextStyle(
                                          color: isExpiringSoon ? AppTheme.yellow : AppTheme.muted,
                                          fontSize: 11,
                                          fontWeight: isExpiringSoon ? FontWeight.bold : FontWeight.normal,
                                        ),
                                      );
                                    }),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 48),

            ElevatedButton(
              onPressed: _handleLogout,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.darkCard,
                side: const BorderSide(color: AppTheme.red),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Log Out Session', style: TextStyle(color: AppTheme.red, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.muted)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildKycBadge(String status) {
    Color bg;
    Color fg;
    String label;
    switch (status) {
      case 'unverified':
        bg = AppTheme.red.withOpacity(0.12);
        fg = AppTheme.red;
        label = 'UNVERIFIED';
        break;
      case 'pending':
        bg = AppTheme.yellow.withOpacity(0.12);
        fg = AppTheme.yellow;
        label = 'UNDER REVIEW';
        break;
      case 'verified':
        bg = AppTheme.green.withOpacity(0.12);
        fg = AppTheme.green;
        label = 'VERIFIED';
        break;
      default:
        bg = AppTheme.line;
        fg = AppTheme.text;
        label = 'STATUS';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.bold, fontSize: 10)),
    );
  }
}
