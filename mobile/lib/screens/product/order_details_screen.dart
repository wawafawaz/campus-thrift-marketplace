import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../report/complaint_screen.dart';

class OrderDetailsScreen extends StatelessWidget {
  final String orderId;

  const OrderDetailsScreen({
    super.key,
    required this.orderId,
  });

  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  Map<String, dynamic> _toMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  String _text(
      dynamic value, [
        String fallback = 'Not available',
      ]) {
    if (value == null || value.toString().trim().isEmpty) {
      return fallback;
    }

    return value.toString();
  }

  double _price(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatDate(dynamic value) {
    final timestamp = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');

    if (timestamp == null || timestamp <= 0) {
      return 'Date unavailable';
    }

    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending payment':
        return Colors.orange;
      case 'paid':
      case 'processing':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      case 'refunded':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: child,
    );
  }

  Widget _heading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _infoRow(
      String label,
      String value, {
        bool last = false,
      }) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: last ? 0 : 12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, Map<String, dynamic> order) {
    final productName = _text(
      order['product_name'],
      'Unnamed product',
    );

    final image = _text(
      order['product_image'],
      '',
    );

    final price = _price(order['price']);

    final status = _text(
      order['status'],
      'Unknown',
    );

    final paymentStatus = _text(
      order['payment_status'],
      'Unknown',
    );

    final address = _toMap(order['delivery_address']);

    final addressParts = [
      address['address_line'],
      address['postcode'],
      address['city'],
      address['state'],
    ];

    final fullAddress = addressParts
        .where(
          (part) =>
      part != null &&
          part.toString().trim().isNotEmpty,
    )
        .join(', ');

    final buyerName = _text(order['buyer_name']);
    final buyerPhone = _text(order['buyer_phone']);

    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    final buyerUid = (order['buyer_uid'] ?? '').toString();
    final sellerUid = (order['seller_uid'] ?? '').toString();

    final canSubmitComplaint = currentUid != null &&
        (currentUid == buyerUid || currentUid == sellerUid);

    final sellerName = _text(
      order['seller_name'],
      'UniThrift seller',
    );

    final cancelledAt = order['cancelled_at'];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Order status and information
        _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Order Status',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _statusColor(status).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: _statusColor(status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _infoRow(
                'Order ID',
                _text(order['order_id'], orderId),
              ),
              _infoRow(
                'Order date',
                _formatDate(order['created_at']),
              ),
              _infoRow(
                'Payment status',
                paymentStatus,
                last: status != 'Cancelled' || cancelledAt == null,
              ),
              if (status == 'Cancelled' && cancelledAt != null)
                _infoRow(
                  'Cancelled on',
                  _formatDate(cancelledAt),
                  last: true,
                ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        // Product information
        _heading('Product Information'),
        _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: double.infinity,
                  height: 200,
                  child: image.isNotEmpty
                      ? Image.network(
                    image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return const Center(
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          size: 45,
                          color: Colors.grey,
                        ),
                      );
                    },
                  )
                      : const Center(
                    child: Icon(
                      Icons.image_outlined,
                      size: 45,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                productName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'RM ${price.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: primaryColor,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        // Buyer information
        _heading('Buyer Information'),
        _sectionCard(
          child: Column(
            children: [
              _infoRow('Name', buyerName),
              _infoRow(
                'Phone',
                buyerPhone,
                last: true,
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        // Seller information
        _heading('Seller Information'),
        _sectionCard(
          child: _infoRow(
            'Seller',
            sellerName,
            last: true,
          ),
        ),

        const SizedBox(height: 22),

        // Delivery address snapshot
        _heading('Delivery Address'),
        _sectionCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: primaryColor,
                size: 27,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  fullAddress.isEmpty
                      ? 'No delivery address was saved for this order.'
                      : fullAddress,
                  style: const TextStyle(
                    height: 1.6,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        // Payment summary
        _heading('Payment Summary'),
        _sectionCard(
          child: Column(
            children: [
              _infoRow(
                'Product subtotal',
                'RM ${price.toStringAsFixed(2)}',
              ),
              const Divider(height: 24),
              _infoRow(
                'Total',
                'RM ${price.toStringAsFixed(2)}',
                last: true,
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Online payment is not available yet. '
                      'Please refer to the payment status above.',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (canSubmitComplaint) ...[
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ComplaintScreen(
                      orderId: orderId,
                      order: Map<String, dynamic>.from(order),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.report_problem_outlined),
              label: const Text('Submit Complaint'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Order Details',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: FirebaseDatabase.instance
            .ref('orders/$orderId')
            .onValue,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Unable to load order details. '
                      'Please check your Firebase Database Rules.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final value = snapshot.data?.snapshot.value;

          if (value == null || value is! Map) {
            return const Center(
              child: Text('This order could not be found.'),
            );
          }

          final order = _toMap(value);
          order['order_id'] ??= orderId;

          return _buildContent(context,order);
        },
      ),
    );
  }
}
