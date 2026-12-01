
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
  static const Color backgroundColor = Color(0xFFF8F9FC);
  static const Color textColor = Color(0xFF20212B);
  static const Color secondaryText = Color(0xFF777987);

  Map<String, dynamic> _toMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  String _text(dynamic value, [String fallback = 'Not available']) {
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

  String _formatDateTime(dynamic value) {
    final timestamp = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');

    if (timestamp == null || timestamp <= 0) {
      return 'Date unavailable';
    }

    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year} • $hour:$minute';
  }

  String _paymentReason(Map<String, dynamic> order) {
    final submissions = _toMap(order['payment_submissions']);
    final latestId =
    _text(order['latest_payment_submission_id'], '');

    final latest = _toMap(submissions[latestId]);
    final reason = _text(latest['seller_reason'], '');

    if (reason.isNotEmpty) return reason;

    return _text(
      order['payment_rejection_reason'],
      'Please submit a new payment receipt.',
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending payment':
        return const Color(0xFFE99A24);
      case 'paid':
      case 'processing':
        return const Color(0xFF2878D0);
      case 'completed':
        return const Color(0xFF219653);
      case 'cancelled':
        return const Color(0xFFE05252);
      case 'refunded':
        return const Color(0xFF8954C8);
      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending payment':
        return Icons.hourglass_top_rounded;
      case 'paid':
        return Icons.check_circle_outline_rounded;
      case 'processing':
        return Icons.inventory_2_outlined;
      case 'completed':
        return Icons.task_alt_rounded;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEF3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: secondaryText,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(
      String label,
      String value, {
        bool last = false,
        Color? valueColor,
        bool bold = false,
      }) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: secondaryText,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                color: valueColor ?? textColor,
                fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_statusIcon(status), size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleBadge(bool isBuyer) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: isBuyer
            ? const Color(0xFFEAF2FF)
            : const Color(0xFFEAF8F0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isBuyer
                ? Icons.shopping_bag_outlined
                : Icons.storefront_outlined,
            size: 15,
            color: isBuyer
                ? const Color(0xFF2878D0)
                : const Color(0xFF219653),
          ),
          const SizedBox(width: 6),
          Text(
            isBuyer ? 'Buying' : 'Selling',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isBuyer
                  ? const Color(0xFF2878D0)
                  : const Color(0xFF219653),
            ),
          ),
        ],
      ),
    );
  }

  // READ-ONLY: DISPLAY LATEST PAYMENT RECEIPT
  Widget _buildPaymentProof(Map<String, dynamic> order) {
    final submissions = _toMap(order['payment_submissions']);
    final latestId = _text(
      order['latest_payment_submission_id'],
      '',
    );

    final latestSubmission = _toMap(submissions[latestId]);
    final proofImage = _text(
      latestSubmission['proof_image'],
      '',
    );

    if (proofImage.isEmpty) {
      return const SizedBox.shrink();
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Payment Receipt',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Receipt submitted by the buyer.',
            style: TextStyle(
              fontSize: 12,
              color: secondaryText,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              proofImage,
              width: double.infinity,
              height: 250,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;

                return const SizedBox(
                  height: 200,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: primaryColor,
                    ),
                  ),
                );
              },
              errorBuilder: (_, __, ___) {
                return const SizedBox(
                  height: 100,
                  child: Center(
                    child: Text('Unable to load payment receipt.'),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _infoRow(
            'Receipt status',
            _text(latestSubmission['status']),
          ),
          if (latestSubmission['submitted_at'] != null)
            _infoRow(
              'Submitted on',
              _formatDateTime(latestSubmission['submitted_at']),
            ),
          if (latestSubmission['reviewed_at'] != null)
            _infoRow(
              'Reviewed on',
              _formatDateTime(latestSubmission['reviewed_at']),
            ),
        ],
      ),
    );
  }

  Widget _buildTimeline(String status) {
    final steps = [
      'Order Placed',
      'Payment Confirmed',
      'Processing',
      'Completed',
    ];

    final descriptions = [
      'Your order has been created.',
      'Seller has confirmed the payment.',
      'Seller is preparing the order.',
      'Buyer has confirmed item received.',
    ];

    final normalized = status.toLowerCase();

    if (normalized == 'cancelled') {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1F1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel_outlined, color: Colors.red),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'This order has been cancelled.',
                style: TextStyle(
                  color: Color(0xFFB42318),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    int currentStep;

    switch (normalized) {
      case 'pending payment':
        currentStep = 0;
        break;
      case 'paid':
        currentStep = 1;
        break;
      case 'processing':
        currentStep = 2;
        break;
      case 'completed':
        currentStep = 3;
        break;
      default:
        currentStep = 0;
    }

    return Column(
      children: List.generate(steps.length, (index) {
        final isDone = currentStep >= index;
        final isLast = index == steps.length - 1;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 30,
                child: Column(
                  children: [
                    Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDone
                            ? primaryColor
                            : const Color(0xFFF0F0F5),
                      ),
                      child: Icon(
                        isDone
                            ? Icons.check_rounded
                            : Icons.circle_outlined,
                        size: 15,
                        color: isDone ? Colors.white : Colors.grey,
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: isDone
                              ? primaryColor.withOpacity(0.4)
                              : const Color(0xFFE7E7ED),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: isLast ? 0 : 22,
                    top: 3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        steps[index],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isDone
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: isDone ? textColor : secondaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        descriptions[index],
                        style: const TextStyle(
                          fontSize: 11,
                          color: secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildProduct(
      String name,
      String image,
      double price,
      ) {
    return _card(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 92,
              height: 92,
              color: const Color(0xFFF1F1F5),
              child: image.isNotEmpty
                  ? Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.image_not_supported_outlined,
                  size: 35,
                  color: Colors.grey,
                ),
              )
                  : const Icon(
                Icons.image_outlined,
                size: 35,
                color: Colors.grey,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 9),
                const Text(
                  'Preloved item',
                  style: TextStyle(
                    fontSize: 12,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'RM ${price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDealInformation(
      String dealMethod,
      String paymentMethod,
      Map<String, dynamic> address,
      String meetupLocation,
      ) {
    final isDelivery = dealMethod.toLowerCase() == 'delivery';

    final addressParts = [
      address['address_line'],
      address['postcode'],
      address['city'],
      address['state'],
    ];

    final fullAddress = addressParts
        .where((part) =>
    part != null && part.toString().trim().isNotEmpty)
        .join(', ');

    final locationText = isDelivery
        ? (fullAddress.isEmpty
        ? 'No delivery address was saved for this order.'
        : fullAddress)
        : meetupLocation;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isDelivery
                      ? Icons.local_shipping_outlined
                      : Icons.handshake_outlined,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dealMethod,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: textColor,
                      ),
                    ),
                    Text(
                      isDelivery ? 'Delivery order' : 'Meet-up order',
                      style: const TextStyle(
                        fontSize: 12,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Divider(height: 1),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isDelivery
                    ? Icons.location_on_outlined
                    : Icons.place_outlined,
                color: primaryColor,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDelivery ? 'Delivery Address' : 'Meet-up Location',
                      style: const TextStyle(
                        fontSize: 12,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      locationText.isEmpty
                          ? 'Location not available'
                          : locationText,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              const Icon(
                Icons.payment_outlined,
                color: primaryColor,
                size: 21,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Payment Method',
                  style: TextStyle(
                    fontSize: 13,
                    color: secondaryText,
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  paymentMethod,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPersonCard({
    required bool isBuyer,
    required String name,
    required String phone,
  }) {
    return _card(
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: primaryColor.withOpacity(0.10),
            child: Icon(
              isBuyer
                  ? Icons.person_outline
                  : Icons.storefront_outlined,
              color: primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isBuyer ? 'Buyer' : 'Seller',
                  style: const TextStyle(
                    fontSize: 12,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                if (phone.isNotEmpty && phone != 'Not available') ...[
                  const SizedBox(height: 4),
                  Text(
                    phone,
                    style: const TextStyle(
                      fontSize: 12,
                      color: secondaryText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // PAYMENT NOTICE
  Widget _buildPaymentNotice(
      bool buyerPaymentSubmitted,
      bool isBuyer,
      String paymentMethod,
      String status,
      String paymentStatus,
      Map<String, dynamic> order,
      ) {
    final isQr = paymentMethod.toLowerCase().contains('qr');

    String title;
    String message;
    Color color;
    IconData icon;

    if (paymentStatus == 'Not Received') {
      title = 'Payment Not Received';
      message = isBuyer
          ? 'Seller could not confirm your payment. Reason: ${_paymentReason(order)}'
          : 'The previous payment proof was rejected. Waiting for buyer to submit a new receipt.';
      color = Colors.red;
      icon = Icons.error_outline;
    } else if (paymentStatus == 'Paid' ||
        status == 'Processing' ||
        status == 'Completed') {
      title = 'Payment Confirmed';
      message = 'Seller has confirmed that payment was received.';
      color = Colors.green;
      icon = Icons.verified_outlined;
    } else if (isQr && paymentStatus == 'Submitted') {
      title = isBuyer
          ? 'Payment Proof Submitted'
          : 'Buyer Has Submitted Payment Proof';
      message = isBuyer
          ? 'Your payment proof has been sent. Please wait for the seller to verify the payment.'
          : 'Please check the buyer receipt and verify the actual bank or e-wallet transaction.';
      color = const Color(0xFF2878D0);
      icon = Icons.receipt_long_outlined;
    } else if (isQr) {
      title = 'Waiting for Payment';
      message = isBuyer
          ? 'Please make payment using the seller QR code and submit your receipt.'
          : 'Waiting for the buyer to submit payment proof.';
      color = Colors.orange;
      icon = Icons.hourglass_top_rounded;
    } else {
      title = 'Cash on Delivery';
      message = 'Payment will be made in cash during the meet-up.';
      color = Colors.orange;
      icon = Icons.payments_outlined;
    }

    return _card(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentSummary(
      double price,
      String paymentStatus,
      String paymentMethod,
      ) {
    final isPaid = paymentStatus.toLowerCase() == 'paid';

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoRow(
            'Product subtotal',
            'RM ${price.toStringAsFixed(2)}',
          ),
          _infoRow(
            'Delivery fee',
            'RM 0.00',
          ),
          const Divider(height: 25),
          _infoRow(
            'Total',
            'RM ${price.toStringAsFixed(2)}',
            last: true,
            bold: true,
            valueColor: primaryColor,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Column(
              children: [
                _infoRow('Payment method', paymentMethod),
                _infoRow(
                  'Payment status',
                  paymentStatus,
                  last: true,
                  valueColor: isPaid ? Colors.green : Colors.orange,
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'QR payments are manually verified by the seller. '
                'UniThrift does not automatically verify bank transactions.',
            style: TextStyle(
              fontSize: 11,
              color: secondaryText,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
      BuildContext context,
      Map<String, dynamic> order,
      bool isBuyer,
      ) {
    final productName = _text(
      order['product_name'],
      'Unnamed product',
    );

    final image = _text(order['product_image'], '');
    final price = _price(order['price']);

    final status = _text(order['status'], 'Unknown');
    final paymentStatus =
    _text(order['payment_status'], 'Unknown');

    final dealMethod = _text(order['deal_method'], 'Not available');
    final paymentMethod = _text(
      order['payment_method'],
      'Not available',
    );

    final address = _toMap(order['delivery_address']);
    final meetupLocation = _text(order['meetup_location'], '');

    final buyerName = _text(order['buyer_name']);
    final buyerPhone = _text(order['buyer_phone']);
    final sellerName = _text(order['seller_name'], 'UniThrift seller');

    final buyerPaymentSubmitted =
        order['buyer_payment_submitted'] == true;

    final cancelledAt = order['cancelled_at'];

    final otherPersonName = isBuyer ? sellerName : buyerName;
    final otherPersonPhone = isBuyer ? '' : buyerPhone;

    final isQr = paymentMethod.toLowerCase().contains('qr');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Order Overview',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            _roleBadge(isBuyer),
          ],
        ),
        const SizedBox(height: 12),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Order Status',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  _statusBadge(status),
                ],
              ),
              const SizedBox(height: 18),
              _infoRow(
                'Order ID',
                _text(order['order_id'], orderId),
              ),
              _infoRow(
                'Order date',
                _formatDate(order['created_at']),
                last: status != 'Cancelled' || cancelledAt == null,
              ),
              if (status == 'Cancelled' && cancelledAt != null)
                _infoRow(
                  'Cancelled on',
                  _formatDateTime(cancelledAt),
                  last: true,
                ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        _sectionTitle(
          'Order Progress',
          subtitle: 'Track the progress of this transaction.',
        ),
        _card(
          child: _buildTimeline(status),
        ),

        const SizedBox(height: 22),

        _sectionTitle('Product Details'),
        _buildProduct(productName, image, price),

        const SizedBox(height: 22),

        _sectionTitle(
          isBuyer ? 'Seller Information' : 'Buyer Information',
        ),
        _buildPersonCard(
          isBuyer: !isBuyer,
          name: otherPersonName,
          phone: otherPersonPhone,
        ),

        const SizedBox(height: 22),

        _sectionTitle(
          isBuyer ? 'Purchase Information' : 'Order Fulfilment',
        ),
        _buildDealInformation(
          dealMethod,
          paymentMethod,
          address,
          meetupLocation,
        ),

        const SizedBox(height: 22),

        _sectionTitle(
          isBuyer
              ? 'Payment Information'
              : 'Buyer Payment Information',
        ),

        _buildPaymentNotice(
          buyerPaymentSubmitted,
          isBuyer,
          paymentMethod,
          status,
          paymentStatus,
          order,
        ),

        // READ-ONLY: BOTH BUYER AND SELLER CAN VIEW THE QR RECEIPT.
        // THERE ARE NO PAYMENT CONFIRMATION OR REJECTION BUTTONS HERE.
        if (isQr) ...[
          const SizedBox(height: 14),
          _buildPaymentProof(order),
        ],

        const SizedBox(height: 22),

        _sectionTitle('Payment Summary'),
        _buildPaymentSummary(
          price,
          paymentStatus,
          paymentMethod,
        ),

        const SizedBox(height: 22),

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
            label: const Text(
              'Submit Complaint',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFE05252),
              side: const BorderSide(color: Color(0xFFE05252)),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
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
            fontSize: 18,
            color: textColor,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: textColor,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: const Color(0xFFEEEEF3),
            height: 1,
          ),
        ),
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
                  'Unable to load order details. Please try again.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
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

          final currentUid =
              FirebaseAuth.instance.currentUser?.uid;

          if (currentUid == null) {
            return const Center(
              child: Text('Please log in to view this order.'),
            );
          }

          final buyerUid = _text(order['buyer_uid'], '');
          final sellerUid = _text(order['seller_uid'], '');

          final isBuyer = currentUid == buyerUid;
          final isSeller = currentUid == sellerUid;

          if (!isBuyer && !isSeller) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 45,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Access Denied',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'You are not authorised to view this order.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: secondaryText),
                    ),
                  ],
                ),
              ),
            );
          }

          return _buildContent(context, order, isBuyer);
        },
      ),
    );
  }
}
