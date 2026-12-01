
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import 'transaction_history_screen.dart';
import 'order_success_screen.dart';

class PaymentScreen extends StatefulWidget {
  final String orderId;

  const PaymentScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  final DatabaseReference _database = FirebaseDatabase.instance.ref();
  final ImagePicker _picker = ImagePicker();

  // ImgBB API key
  final String imgbbApiKey = '6365eb158e42f9b5b2189a5c9e3b4420';

  bool _isLoading = true;
  bool _isSubmitting = false;

  Map<String, dynamic> _order = {};

  String? _errorMessage;
  String? _sellerQrUrl;

  File? _paymentProofImage;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Map<String, dynamic> _toMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  String _text(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;
    return value.toString();
  }

  double _price(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  bool get _isQrPayment {
    return _text(_order['payment_method'])
        .toLowerCase()
        .contains('qr');
  }

  bool get _isCodPayment {
    final method = _text(_order['payment_method']).toLowerCase();
    return method == 'cod' || method.contains('cash');
  }

  bool get _canPay {
    final paymentStatus = _text(_order['payment_status']);

    return _text(_order['status']) == 'Pending Payment' &&
        (paymentStatus == 'Unpaid' ||
            paymentStatus == 'Not Received');
  }

  bool get _hasSubmittedPayment {
    return _text(_order['payment_status']) == 'Submitted';
  }

  Map<String, dynamic> get _latestSubmission {
    final submissions = _toMap(_order['payment_submissions']);
    final latestId = _text(_order['latest_payment_submission_id']);

    if (latestId.isNotEmpty) {
      return _toMap(submissions[latestId]);
    }

    if (submissions.isNotEmpty) {
      final entries = submissions.entries.toList();
      return _toMap(entries.last.value);
    }

    return {};
  }

  String get _rejectionReason {
    final reason = _text(
      _latestSubmission['seller_reason'],
    );

    if (reason.isNotEmpty) return reason;

    return _text(_order['payment_rejection_reason']);
  }

  Future<void> _loadOrder() async {
    if (_uid.isEmpty) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Please log in to continue.';
      });
      return;
    }

    try {
      final snapshot =
      await _database.child('orders/${widget.orderId}').get();

      if (!snapshot.exists) {
        throw Exception('Order not found.');
      }

      final order = _toMap(snapshot.value);

      // Only the buyer who owns this order can access payment.
      if (_text(order['buyer_uid']) != _uid) {
        throw Exception(
          'You do not have permission to access this order.',
        );
      }

      String? qrUrl;

      // Get the seller's QR code from their Payment Settings.
      final sellerUid = _text(order['seller_uid']);

      if (sellerUid.isNotEmpty &&
          _text(order['payment_method'])
              .toLowerCase()
              .contains('qr')) {
        final qrSnapshot = await _database
            .child('users/$sellerUid/payment/qr_image')
            .get();

        if (qrSnapshot.exists) {
          final value = qrSnapshot.value?.toString() ?? '';
          if (value.isNotEmpty) {
            qrUrl = value;
          }
        }
      }

      if (!mounted) return;

      setState(() {
        _order = order;
        _sellerQrUrl = qrUrl;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // Navigate to Order Success Screen.
  void _goToOrderSuccess({
    required String paymentMethod,
    required String paymentStatus,
  }) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => OrderSuccessScreen(
          orderId: widget.orderId,
          productName: _text(
            _order['product_name'],
            'Unnamed product',
          ),
          productImage: _text(_order['product_image']),
          totalAmount: _price(_order['price']),
          paymentMethod: paymentMethod,
          paymentStatus: paymentStatus,
        ),
      ),
    );
  }

  // Select payment receipt from gallery.
  Future<void> _pickPaymentProof() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (picked != null && mounted) {
        setState(() {
          _paymentProofImage = File(picked.path);
        });
      }
    } catch (e) {
      _showMessage('Unable to select image: $e');
    }
  }

  // Upload payment receipt to ImgBB.
  Future<String> _uploadPaymentProof(File file) async {
    final url = Uri.parse(
      'https://api.imgbb.com/1/upload?key=$imgbbApiKey',
    );

    final request = http.MultipartRequest('POST', url);

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        file.path,
      ),
    );

    final response = await request.send();
    final resBody = await response.stream.bytesToString();
    final data = json.decode(resBody);

    if (response.statusCode == 200 &&
        data['success'] == true) {
      return data['data']['url'].toString();
    }

    throw Exception('Image upload failed. Please try again.');
  }

  // Submit payment proof.
  // This does NOT mark payment as Paid.
  Future<void> _submitPaymentNotice() async {
    if (_uid.isEmpty || _isSubmitting) return;

    if (_paymentProofImage == null) {
      _showMessage('Please upload your payment receipt first.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final orderRef = _database.child('orders/${widget.orderId}');
      final snapshot = await orderRef.get();

      if (!snapshot.exists) {
        throw Exception('Order not found.');
      }

      final latestOrder = _toMap(snapshot.value);

      if (_text(latestOrder['buyer_uid']) != _uid) {
        throw Exception(
          'You do not have permission to update this order.',
        );
      }

      if (_text(latestOrder['status']) != 'Pending Payment') {
        throw Exception(
          'This order is no longer awaiting payment.',
        );
      }

      if (!_text(latestOrder['payment_method'])
          .toLowerCase()
          .contains('qr')) {
        throw Exception('This order does not use QR payment.');
      }

      final currentPaymentStatus =
      _text(latestOrder['payment_status']);

      if (currentPaymentStatus != 'Unpaid' &&
          currentPaymentStatus != 'Not Received') {
        throw Exception(
          'Payment has already been submitted or confirmed.',
        );
      }

      // Upload image first.
      final proofUrl = await _uploadPaymentProof(
        _paymentProofImage!,
      );

      // Create a new payment submission record.
      final submissionRef =
      orderRef.child('payment_submissions').push();

      final submissionId = submissionRef.key;

      if (submissionId == null) {
        throw Exception(
          'Unable to create payment submission.',
        );
      }

      final submissionData = {
        'proof_image': proofUrl,
        'submitted_at': ServerValue.timestamp,
        'status': 'Submitted',
        'seller_reason': '',
      };

      // Save submission and update order payment status.
      await _database.update({
        'orders/${widget.orderId}/payment_submissions/$submissionId':
        submissionData,
        'orders/${widget.orderId}/payment_status': 'Submitted',
        'orders/${widget.orderId}/buyer_payment_submitted': true,
        'orders/${widget.orderId}/buyer_payment_submitted_at':
        ServerValue.timestamp,
        'orders/${widget.orderId}/latest_payment_submission_id':
        submissionId,
        'orders/${widget.orderId}/payment_rejection_reason': '',
      });

      if (!mounted) return;

      setState(() {
        _order['payment_status'] = 'Submitted';
        _order['buyer_payment_submitted'] = true;
        _order['latest_payment_submission_id'] = submissionId;
        _order['buyer_payment_submitted_at'] =
            DateTime.now().millisecondsSinceEpoch;

        final submissions =
        _toMap(_order['payment_submissions']);

        submissions[submissionId] = {
          'proof_image': proofUrl,
          'submitted_at':
          DateTime.now().millisecondsSinceEpoch,
          'status': 'Submitted',
          'seller_reason': '',
        };

        _order['payment_submissions'] = submissions;
        _order['payment_rejection_reason'] = '';

        _paymentProofImage = null;
      });

      // Navigate only after Firebase successfully saves the proof.
      _goToOrderSuccess(
        paymentMethod: 'E-Wallet QR',
        paymentStatus: 'Submitted',
      );
    } catch (e) {
      _showMessage(
        'Unable to submit: '
            '${e.toString().replaceFirst('Exception: ', '')}',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // Confirm COD order.
  // Payment remains Unpaid until the seller receives the cash.
  void _confirmCodOrder() {
    if (!_canPay || !_isCodPayment) return;

    _goToOrderSuccess(
      paymentMethod: 'COD',
      paymentStatus: 'Unpaid',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Continue Payment',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 52,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _loadOrder,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      )
          : _buildPaymentContent(),
    );
  }

  Widget _buildPaymentContent() {
    final status = _text(_order['status'], 'Unknown');
    final paymentStatus =
    _text(_order['payment_status'], 'Unknown');
    final paymentMethod =
    _text(_order['payment_method'], 'Not selected');

    final productName =
    _text(_order['product_name'], 'Unnamed product');

    final image = _text(_order['product_image']);
    final amount = _price(_order['price']);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildOrderSummary(
          productName,
          image,
          amount,
          status,
          paymentStatus,
          paymentMethod,
        ),

        const SizedBox(height: 20),

        if (_isQrPayment) ...[
          _buildQrPaymentSection(),
        ] else if (_isCodPayment) ...[
          _buildCodPaymentSection(),
        ] else ...[
          _buildNotice(
            'Unsupported payment method. Please contact the seller.',
            Colors.red,
            Icons.error_outline,
          ),
        ],

        const SizedBox(height: 24),

        SizedBox(
          height: 48,
          child: OutlinedButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                  const TransactionHistoryScreen(),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryColor,
              side: const BorderSide(color: primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Back to Transactions'),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderSummary(
      String productName,
      String image,
      double amount,
      String status,
      String paymentStatus,
      String paymentMethod,
      ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                color: primaryColor,
                size: 25,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Order Summary',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 100,
                  height: 100,
                  child: image.isNotEmpty
                      ? Image.network(
                    image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                    const Icon(
                      Icons.image_not_supported_outlined,
                      size: 35,
                    ),
                  )
                      : const Icon(
                    Icons.image_outlined,
                    size: 35,
                  ),
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      productName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'RM ${amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: primaryColor,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Seller: ${_text(_order['seller_name'], 'UniThrift seller')}',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 32),

          _infoRow('Order ID', widget.orderId),
          const SizedBox(height: 12),
          _infoRow('Order Status', status),
          const SizedBox(height: 12),
          _infoRow('Payment Status', paymentStatus),
          const SizedBox(height: 12),
          _infoRow('Payment Method', paymentMethod),

          if (_text(_order['deal_method']).toLowerCase() ==
              'meet-up') ...[
            const SizedBox(height: 12),
            _infoRow(
              'Meet-up Location',
              _text(_order['meetup_location'], 'Not provided'),
            ),
          ],

          const Divider(height: 32),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Amount',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'RM ${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: primaryColor,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQrPaymentSection() {
    final paymentStatus = _text(_order['payment_status']);

    // Already submitted: show the submitted proof and waiting status.
    if (_hasSubmittedPayment) {
      final proofUrl =
      _text(_latestSubmission['proof_image']);

      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.hourglass_top_rounded,
              color: Colors.orange,
              size: 42,
            ),
            const SizedBox(height: 12),
            const Text(
              'Payment Proof Submitted',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            _buildNotice(
              'Your payment proof has been sent to the seller. '
                  'Please wait for the seller to verify the payment.',
              Colors.orange,
              Icons.info_outline,
            ),

            if (proofUrl.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Submitted Receipt',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  proofUrl,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                  const Text('Unable to load receipt image.'),
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (!_canPay) {
      return _buildNotice(
        'This order is no longer awaiting payment.',
        Colors.grey,
        Icons.info_outline,
      );
    }

    if (_sellerQrUrl == null || _sellerQrUrl!.isEmpty) {
      return _buildNotice(
        'The seller has not uploaded a payment QR code yet. '
            'Please contact the seller.',
        Colors.orange,
        Icons.qr_code_2,
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.qr_code_2,
            color: primaryColor,
            size: 32,
          ),
          const SizedBox(height: 10),

          const Text(
            'Scan to Pay',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Scan the seller\'s QR code using your banking '
                'or e-wallet application.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Image.network(
              _sellerQrUrl!,
              width: 230,
              height: 230,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox(
                width: 230,
                height: 230,
                child: Center(
                  child: Text('Unable to load seller QR code.'),
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'Amount to pay: RM ${_price(_order['price']).toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),

          const SizedBox(height: 20),

          // Show rejection reason when seller rejects previous proof.
          if (paymentStatus == 'Not Received') ...[
            _buildNotice(
              _rejectionReason.isNotEmpty
                  ? 'Previous payment proof was rejected.\n\nReason: $_rejectionReason'
                  : 'Previous payment proof was not accepted. '
                  'Please upload a new receipt.',
              Colors.red,
              Icons.error_outline,
            ),
            const SizedBox(height: 18),
          ],

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Upload Payment Receipt',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Image preview.
          if (_paymentProofImage != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                _paymentProofImage!,
                width: double.infinity,
                height: 220,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Select image button.
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _isSubmitting
                  ? null
                  : _pickPaymentProof,
              icon: const Icon(Icons.upload_file),
              label: Text(
                _paymentProofImage == null
                    ? 'Choose Receipt Image'
                    : 'Change Receipt Image',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,
                side: const BorderSide(color: primaryColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Submit payment proof button.
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isSubmitting ||
                  _paymentProofImage == null
                  ? null
                  : _submitPaymentNotice,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Text(
                'Submit Payment Proof',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'Important: Uploading a receipt does not automatically '
                'confirm your payment. The seller must verify that the '
                'money has been received before the payment is marked as Paid.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodPaymentSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.payments_outlined,
            color: primaryColor,
            size: 42,
          ),

          const SizedBox(height: 12),

          const Text(
            'Cash on Delivery (COD)',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'You have selected cash payment. '
                'Please prepare the exact amount and pay the seller '
                'during your meet-up.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 20),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Meet-up Location',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _text(
                    _order['meetup_location'],
                    'No meet-up location provided.',
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'Amount to prepare: RM ${_price(_order['price']).toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),

          const SizedBox(height: 18),

          _buildNotice(
            'Do not mark this order as paid yourself. '
                'The seller will confirm payment after receiving your cash.',
            Colors.orange,
            Icons.info_outline,
          ),

          const SizedBox(height: 20),

          // Confirm COD order button.
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _canPay && !_isSubmitting
                  ? _confirmCodOrder
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Confirm COD Order',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotice(
      String message,
      Color color,
      IconData icon,
      ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 115,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
