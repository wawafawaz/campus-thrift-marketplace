
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class PaymentSettingsScreen extends StatefulWidget {
  const PaymentSettingsScreen({super.key});

  @override
  State<PaymentSettingsScreen> createState() =>
      _PaymentSettingsScreenState();
}

class _PaymentSettingsScreenState extends State<PaymentSettingsScreen> {
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  // Replace with your ImgBB API key.
  // For production, move this key to a secure backend.
  final String imgbbApiKey = '6365eb158e42f9b5b2189a5c9e3b4420';

  final ImagePicker picker = ImagePicker();
  final DatabaseReference database = FirebaseDatabase.instance.ref();

  File? selectedImage;
  String? qrImageUrl;

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadPaymentSettings();
  }

  Future<void> loadPaymentSettings() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final snapshot = await database
          .child('users/${user.uid}/payment/qr_image')
          .get();

      if (!mounted) return;

      setState(() {
        qrImageUrl = snapshot.value?.toString();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      showMessage('Unable to load payment settings: $e');
    }
  }

  Future<void> pickQrImage() async {
    try {
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (picked == null || !mounted) return;

      setState(() {
        selectedImage = File(picked.path);
      });
    } catch (e) {
      showMessage('Unable to select QR image: $e');
    }
  }

  Future<String> uploadQrToImgbb(File file) async {
    final url = Uri.parse(
      'https://api.imgbb.com/1/upload?key=$imgbbApiKey',
    );

    final request = http.MultipartRequest('POST', url);

    request.files.add(
      await http.MultipartFile.fromPath('image', file.path),
    );

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();
    final data = json.decode(responseBody);

    if (response.statusCode == 200 && data['success'] == true) {
      return data['data']['url'].toString();
    }

    throw Exception('QR image upload failed. Please try again.');
  }

  Future<void> saveQrCode() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('Please log in first.');
      return;
    }

    if (selectedImage == null) {
      showMessage('Please select your QR image first.');
      return;
    }

    setState(() => isSaving = true);

    try {
      final uploadedUrl = await uploadQrToImgbb(selectedImage!);

      await database.child('users/${user.uid}/payment').update({
        'qr_image': uploadedUrl,
        'updated_at': ServerValue.timestamp,
      });

      if (!mounted) return;

      setState(() {
        qrImageUrl = uploadedUrl;
        selectedImage = null;
      });

      showMessage('Payment QR saved successfully!');
    } catch (e) {
      showMessage('Unable to save QR code: $e');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> removeQrCode() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove QR Code'),
        content: const Text(
          'Are you sure you want to remove your payment QR code?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await database.child('users/${user.uid}/payment').update({
        'qr_image': null,
        'updated_at': ServerValue.timestamp,
      });

      if (!mounted) return;

      setState(() {
        qrImageUrl = null;
        selectedImage = null;
      });

      showMessage('QR code removed.');
    } catch (e) {
      showMessage('Unable to remove QR code: $e');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasNewImage = selectedImage != null;
    final hasSavedImage = qrImageUrl != null && qrImageUrl!.isNotEmpty;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Payment Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202124),
        surfaceTintColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(color: primaryColor),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Payment QR',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF202124),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload your DuitNow or e-wallet QR code. '
                  'Buyers will use this QR when they choose '
                  'E-Wallet QR during checkout.',
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFEEEEF4)),
              ),
              child: Column(
                children: [
                  if (hasNewImage)
                    Image.file(
                      selectedImage!,
                      height: 260,
                      fit: BoxFit.contain,
                    )
                  else if (hasSavedImage)
                    Image.network(
                      qrImageUrl!,
                      height: 260,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        height: 260,
                        child: Center(
                          child: Text('Unable to display QR image.'),
                        ),
                      ),
                    )
                  else
                    Container(
                      height: 220,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEEDFF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.qr_code_2,
                            size: 65,
                            color: primaryColor,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No payment QR uploaded',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: isSaving ? null : pickQrImage,
                      icon: const Icon(Icons.upload_file),
                      label: Text(
                        hasSavedImage || hasNewImage
                            ? 'Change QR Image'
                            : 'Upload QR Image',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        side: const BorderSide(color: primaryColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEEEDFF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: primaryColor,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Make sure your QR code is clear and belongs '
                          'to your own bank or e-wallet account. '
                          'Always check your account before confirming '
                          'a buyer payment.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isSaving || !hasNewImage
                    ? null
                    : saveQrCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                  primaryColor.withValues(alpha: 0.4),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isSaving
                    ? const CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                )
                    : const Text(
                  'Save Payment QR',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),

            if (hasSavedImage) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: isSaving ? null : removeQrCode,
                  child: const Text(
                    'Remove QR Code',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
