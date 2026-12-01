
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'order_details_screen.dart';
import 'payment_screen.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends State<TransactionHistoryScreen>
    with SingleTickerProviderStateMixin {
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  late TabController _tabController;

  final DatabaseReference _database =
  FirebaseDatabase.instance.ref();

  bool _isCancelling = false;
  String? _cancellingOrderId;

  bool _isUpdatingOrder = false;
  String? _updatingOrderId;

  String get _uid =>
      FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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

  String _formatDate(dynamic value) {
    final timestamp = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');

    if (timestamp == null || timestamp <= 0) {
      return 'Date unavailable';
    }

    final date =
    DateTime.fromMillisecondsSinceEpoch(timestamp);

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
      default:
        return Colors.grey;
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

  void _openOrderDetails(String orderId) {
    if (orderId.isEmpty) {
      _showMessage('Order ID is unavailable.');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            OrderDetailsScreen(orderId: orderId),
      ),
    );
  }

  Future<bool> _confirmDialog({
    required String title,
    required String message,
    required String confirmText,
    Color confirmColor = primaryColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: confirmColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: Text(confirmText),
          ),
        ],
      ),
    );

    return result == true;
  }

  // SELLER: CONFIRM QR PAYMENT OR COD CASH
  Future<void> _confirmSellerPayment(
      String orderId,
      Map<String, dynamic> order,
      ) async {
    if (_isUpdatingOrder || _isCancelling) return;

    final uid = _uid;

    if (uid.isEmpty ||
        _text(order['seller_uid']) != uid) {
      _showMessage('Only the seller can confirm payment.');
      return;
    }

    final paymentMethod =
    _text(order['payment_method']);

    final isQr = paymentMethod == 'E-Wallet QR';
    final isCod = paymentMethod.toUpperCase() == 'COD';

    final paymentStatus =
    _text(order['payment_status']);

    if (!isQr && !isCod) {
      _showMessage('Payment method is not recognised.');
      return;
    }

    if (isQr &&
        (paymentStatus != 'Submitted' ||
            order['buyer_payment_submitted'] != true)) {
      _showMessage(
        'The buyer has not submitted a payment notice yet.',
      );
      return;
    }

    if (isCod && paymentStatus != 'Unpaid') {
      _showMessage('This COD payment cannot be confirmed.');
      return;
    }

    final confirmed = await _confirmDialog(
      title: isQr
          ? 'Confirm QR Payment'
          : 'Confirm Cash Received',
      message: isQr
          ? 'Have you checked your bank or e-wallet account and confirmed that the money was actually received?'
          : 'Have you met the buyer and received the cash payment?',
      confirmText: 'Confirm Payment',
      confirmColor: Colors.green,
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isUpdatingOrder = true;
      _updatingOrderId = orderId;
    });

    try {
      final now = DateTime.now().millisecondsSinceEpoch;

      final result = await _database
          .child('orders/$orderId')
          .runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final latest =
          Map<String, dynamic>.from(currentData);

          if (_text(latest['seller_uid']) != uid ||
              _text(latest['status']) != 'Pending Payment') {
            return Transaction.abort();
          }

          final latestMethod =
          _text(latest['payment_method']);

          final latestPaymentStatus =
          _text(latest['payment_status']);

          if (latestMethod == 'E-Wallet QR') {
            if (latestPaymentStatus != 'Submitted' ||
                latest['buyer_payment_submitted'] != true) {
              return Transaction.abort();
            }
          } else if (latestMethod.toUpperCase() == 'COD') {
            if (latestPaymentStatus != 'Unpaid') {
              return Transaction.abort();
            }
          } else {
            return Transaction.abort();
          }

          latest['payment_status'] = 'Paid';
          latest['status'] = 'Paid';
          latest['paid_at'] = now;
          latest['paid_by_uid'] = uid;
          latest['payment_confirmed_by'] = 'Seller';
          latest['payment_verified_at'] = now;
          latest['payment_verified_by'] = uid;
          latest['payment_rejection_reason'] = '';

          return Transaction.success(latest);
        },
        applyLocally: false,
      );

      if (!mounted) return;

      _showMessage(
        result.committed
            ? 'Payment confirmed successfully. You can now start processing the order.'
            : 'Payment was not confirmed. Please refresh and check the order status.',
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to confirm payment: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingOrder = false;
          _updatingOrderId = null;
        });
      }
    }
  }

  // SELLER: REJECT QR PAYMENT
  Future<void> _rejectSellerPayment(
      String orderId,
      Map<String, dynamic> order,
      ) async {
    if (_isUpdatingOrder || _isCancelling) return;

    final uid = _uid;

    if (uid.isEmpty ||
        _text(order['seller_uid']) != uid) {
      _showMessage('Only the seller can reject payment.');
      return;
    }

    if (_text(order['payment_method']) != 'E-Wallet QR' ||
        _text(order['status']) != 'Pending Payment' ||
        _text(order['payment_status']) != 'Submitted' ||
        order['buyer_payment_submitted'] != true) {
      _showMessage('There is no pending QR payment to reject.');
      return;
    }

    final reason = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _PaymentRejectionDialog(),
    );

    if (!mounted || reason == null ||
        reason.trim().isEmpty) {
      return;
    }

    setState(() {
      _isUpdatingOrder = true;
      _updatingOrderId = orderId;
    });

    try {
      final now = DateTime.now().millisecondsSinceEpoch;

      final result = await _database
          .child('orders/$orderId')
          .runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final latest =
          Map<String, dynamic>.from(currentData);

          if (_text(latest['seller_uid']) != uid ||
              _text(latest['status']) != 'Pending Payment' ||
              _text(latest['payment_method']) != 'E-Wallet QR' ||
              _text(latest['payment_status']) != 'Submitted' ||
              latest['buyer_payment_submitted'] != true) {
            return Transaction.abort();
          }

          latest['payment_status'] = 'Not Received';
          latest['payment_rejection_reason'] =
              reason.trim();
          latest['buyer_payment_submitted'] = false;

          return Transaction.success(latest);
        },
        applyLocally: false,
      );

      if (!mounted) return;

      _showMessage(
        result.committed
            ? 'Payment rejected. Buyer can resubmit or cancel the order.'
            : 'Unable to reject payment. Please refresh the order.',
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to reject payment: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingOrder = false;
          _updatingOrderId = null;
        });
      }
    }
  }

  // SELLER: START PROCESSING
  Future<void> _startProcessing(
      String orderId,
      Map<String, dynamic> order,
      ) async {
    if (_isUpdatingOrder || _isCancelling) return;

    final uid = _uid;

    if (_text(order['seller_uid']) != uid) {
      _showMessage('Only the seller can process this order.');
      return;
    }

    if (_text(order['status']) != 'Paid' ||
        _text(order['payment_status']) != 'Paid') {
      _showMessage('Payment must be confirmed first.');
      return;
    }

    final confirmed = await _confirmDialog(
      title: 'Start Processing?',
      message: 'Are you ready to process this order?',
      confirmText: 'Start Processing',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isUpdatingOrder = true;
      _updatingOrderId = orderId;
    });

    try {
      final now = DateTime.now().millisecondsSinceEpoch;

      final result = await _database
          .child('orders/$orderId')
          .runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final latest =
          Map<String, dynamic>.from(currentData);

          if (_text(latest['seller_uid']) != uid ||
              _text(latest['status']) != 'Paid' ||
              _text(latest['payment_status']) != 'Paid') {
            return Transaction.abort();
          }

          latest['status'] = 'Processing';
          latest['processing_at'] = now;
          latest['processed_by'] = uid;

          return Transaction.success(latest);
        },
        applyLocally: false,
      );

      if (!mounted) return;

      _showMessage(
        result.committed
            ? 'Order is now being processed.'
            : 'Unable to start processing. Please refresh the order.',
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to process order: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingOrder = false;
          _updatingOrderId = null;
        });
      }
    }
  }

  // BUYER: CONFIRM ITEM RECEIVED
  Future<void> _confirmItemReceived(
      String orderId,
      Map<String, dynamic> order,
      ) async {
    if (_isUpdatingOrder || _isCancelling) return;

    final uid = _uid;

    if (uid.isEmpty ||
        _text(order['buyer_uid']) != uid) {
      _showMessage('Only the buyer can confirm item received.');
      return;
    }

    if (_text(order['status']) != 'Processing' ||
        _text(order['payment_status']) != 'Paid') {
      _showMessage('Order is not ready to be completed.');
      return;
    }

    final confirmed = await _confirmDialog(
      title: 'Confirm Item Received?',
      message:
      'Have you received the item from the seller and checked that it is as expected?',
      confirmText: 'Yes, Received',
      confirmColor: Colors.green,
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isUpdatingOrder = true;
      _updatingOrderId = orderId;
    });

    try {
      final now = DateTime.now().millisecondsSinceEpoch;

      final orderRef = _database.child('orders/$orderId');

      final result = await orderRef.runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final latest =
          Map<String, dynamic>.from(currentData);

          if (_text(latest['buyer_uid']) != uid ||
              _text(latest['status']) != 'Processing' ||
              _text(latest['payment_status']) != 'Paid') {
            return Transaction.abort();
          }

          latest['status'] = 'Completed';
          latest['completed_at'] = now;
          latest['completed_by'] = uid;
          latest['buyer_confirmed_received'] = true;
          latest['buyer_confirmed_received_at'] = now;

          return Transaction.success(latest);
        },
        applyLocally: false,
      );

      if (!result.committed) {
        throw Exception('Order could not be completed.');
      }

      final latestOrder =
      _toMap(result.snapshot.value);

      final productId =
      _text(latestOrder['product_id']).trim();

      if (productId.isNotEmpty) {
        final productRef =
        _database.child('products/$productId');

        await productRef.runTransaction(
              (Object? currentData) {
            if (currentData == null || currentData is! Map) {
              return Transaction.abort();
            }

            final product =
            Map<String, dynamic>.from(currentData);

            if (_text(product['status']) != 'Reserved') {
              return Transaction.abort();
            }

            product['status'] = 'Sold';
            product['sold_at'] = now;
            product['sold_to_uid'] = uid;

            product.remove('reserved_by_uid');
            product.remove('reserved_at');

            return Transaction.success(product);
          },
          applyLocally: false,
        );
      }

      if (!mounted) return;

      _showMessage('Thank you! Your order is completed.');
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to complete order: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingOrder = false;
          _updatingOrderId = null;
        });
      }
    }
  }

  // BUYER: CANCEL ORDER
  // Supports Unpaid AND Not Received payment status.
  Future<void> _cancelOrder(
      String orderId,
      Map<String, dynamic> order,
      ) async {
    if (_isCancelling || _isUpdatingOrder) return;

    final uid = _uid;

    if (uid.isEmpty) {
      _showMessage('Please log in to continue.');
      return;
    }

    if (_text(order['buyer_uid']) != uid) {
      _showMessage('Only the buyer can cancel this order.');
      return;
    }

    final currentStatus = _text(order['status']);
    final currentPaymentStatus =
    _text(order['payment_status']);

    final canCancel =
        currentStatus == 'Pending Payment' &&
            (currentPaymentStatus == 'Unpaid' ||
                currentPaymentStatus == 'Not Received') &&
            order['buyer_payment_submitted'] != true;

    if (!canCancel) {
      _showMessage('This order can no longer be cancelled.');
      return;
    }

    final confirmed = await _confirmDialog(
      title: 'Cancel Order?',
      message:
      'Are you sure you want to cancel this order? The product will become available to other buyers.',
      confirmText: 'Yes, Cancel Order',
      confirmColor: Colors.red,
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isCancelling = true;
      _cancellingOrderId = orderId;
    });

    try {
      final orderRef =
      _database.child('orders/$orderId');

      final orderResult = await orderRef.runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final latest =
          Map<String, dynamic>.from(currentData);

          final latestPaymentStatus =
          _text(latest['payment_status']);

          final validPaymentStatus =
              latestPaymentStatus == 'Unpaid' ||
                  latestPaymentStatus == 'Not Received';

          if (_text(latest['buyer_uid']) != uid ||
              _text(latest['status']) != 'Pending Payment' ||
              !validPaymentStatus ||
              latest['buyer_payment_submitted'] == true) {
            return Transaction.abort();
          }

          latest['status'] = 'Cancelled';
          latest['cancelled_by'] = uid;
          latest['cancelled_at'] =
              DateTime.now().millisecondsSinceEpoch;

          // Preserve payment status and rejection history.
          latest['buyer_payment_submitted'] = false;

          return Transaction.success(latest);
        },
        applyLocally: false,
      );

      if (!orderResult.committed) {
        throw Exception(
          'Order could not be cancelled. Please refresh and try again.',
        );
      }

      final latestOrder =
      _toMap(orderResult.snapshot.value);

      final productId =
      _text(latestOrder['product_id']).trim();

      if (productId.isEmpty) {
        _showMessage(
          'Order cancelled, but product ID is missing.',
        );
        return;
      }

      final productRef =
      _database.child('products/$productId');

      final productResult =
      await productRef.runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final product =
          Map<String, dynamic>.from(currentData);

          final reservedByUid =
          _text(product['reserved_by_uid']);

          if (_text(product['status']) != 'Reserved' ||
              reservedByUid != uid) {
            return Transaction.abort();
          }

          product['status'] = 'Approved';

          product.remove('reserved_by_uid');
          product.remove('reserved_at');

          return Transaction.success(product);
        },
        applyLocally: false,
      );

      if (!mounted) return;

      _showMessage(
        productResult.committed
            ? 'Order cancelled successfully. Product is available again.'
            : 'Order cancelled, but product reservation could not be released. Please check Firebase.',
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to cancel order: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCancelling = false;
          _cancellingOrderId = null;
        });
      }
    }
  }

  Widget _infoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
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
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    Color color = primaryColor,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildOrderList(
      List<Map<String, dynamic>> orders, {
        required bool isBuying,
      }) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isBuying
                    ? Icons.shopping_bag_outlined
                    : Icons.storefront_outlined,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                isBuying ? 'No purchases yet' : 'No sales yet',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isBuying
                    ? 'Your orders will appear here.'
                    : 'Orders for your products will appear here.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, __) =>
      const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final order = orders[index];

        final orderId = _text(order['order_id']);
        final status =
        _text(order['status'], 'Unknown');
        final paymentStatus =
        _text(order['payment_status'], 'Unknown');
        final paymentMethod =
        _text(order['payment_method'], 'Unknown');

        final productName =
        _text(order['product_name'], 'Unnamed product');
        final image = _text(order['product_image']);
        final price = _price(order['price']);

        final isQr = paymentMethod == 'E-Wallet QR';
        final isCod = paymentMethod.toUpperCase() == 'COD';

        final buyerSubmittedPayment =
            order['buyer_payment_submitted'] == true;

        // BUYER CAN CANCEL UNPAID OR REJECTED PAYMENT.
        final canCancel = isBuying &&
            status == 'Pending Payment' &&
            (paymentStatus == 'Unpaid' ||
                paymentStatus == 'Not Received') &&
            !buyerSubmittedPayment;

        final canConfirmPayment = !isBuying &&
            status == 'Pending Payment' &&
            ((isQr &&
                paymentStatus == 'Submitted' &&
                buyerSubmittedPayment) ||
                (isCod && paymentStatus == 'Unpaid'));

        final canRejectPayment = !isBuying &&
            isQr &&
            status == 'Pending Payment' &&
            paymentStatus == 'Submitted' &&
            buyerSubmittedPayment;

        final canStartProcessing = !isBuying &&
            status == 'Paid' &&
            paymentStatus == 'Paid';

        final canConfirmReceived = isBuying &&
            status == 'Processing' &&
            paymentStatus == 'Paid';

        final isThisCancelling =
            _isCancelling && _cancellingOrderId == orderId;

        final isThisUpdating =
            _isUpdatingOrder && _updatingOrderId == orderId;

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => _openOrderDetails(orderId),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.grey.shade200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        size: 19,
                        color: primaryColor,
                      ),
                      const SizedBox(width: 7),
                      const Expanded(
                        child: Text(
                          'Order Details',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor(status)
                                .withOpacity(0.12),
                            borderRadius:
                            BorderRadius.circular(20),
                          ),
                          child: Text(
                            status,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _statusColor(status),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 90,
                          height: 90,
                          child: image.isNotEmpty
                              ? Image.network(
                            image,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                            const Icon(
                              Icons.image_not_supported_outlined,
                              size: 32,
                            ),
                          )
                              : const Icon(
                            Icons.image_outlined,
                            size: 32,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              productName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              'RM ${price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: primaryColor,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              isBuying
                                  ? 'Seller: ${_text(order['seller_name'], 'UniThrift seller')}'
                                  : 'Buyer: ${_text(order['buyer_name'], 'UniThrift buyer')}',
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

                  const Divider(height: 26),

                  _infoRow(
                    'Order ID',
                    orderId.isEmpty ? 'Unavailable' : orderId,
                  ),
                  const SizedBox(height: 7),
                  _infoRow(
                    'Order date',
                    _formatDate(order['created_at']),
                  ),
                  const SizedBox(height: 7),
                  _infoRow('Payment', paymentStatus),
                  const SizedBox(height: 7),
                  _infoRow('Method', paymentMethod),

                  if (paymentStatus == 'Not Received') ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Seller reason: ${_text(order['payment_rejection_reason'], 'Please submit a new payment receipt.')}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red.shade800,
                        ),
                      ),
                    ),
                  ],

                  if (isQr &&
                      !isBuying &&
                      status == 'Pending Payment' &&
                      paymentStatus != 'Not Received') ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: buyerSubmittedPayment
                            ? Colors.green.withOpacity(0.08)
                            : Colors.orange.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        buyerSubmittedPayment
                            ? 'Buyer has submitted a payment notice. Please check your bank/e-wallet account.'
                            : 'Waiting for buyer to submit a payment notice.',
                        style: TextStyle(
                          fontSize: 12,
                          color: buyerSubmittedPayment
                              ? Colors.green.shade800
                              : Colors.orange.shade800,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),

                  const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'View Order Details',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      SizedBox(width: 5),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 12,
                        color: primaryColor,
                      ),
                    ],
                  ),

                  // BUYER: CONTINUE OR RESUBMIT PAYMENT
                  if (isBuying &&
                      status == 'Pending Payment' &&
                      (paymentStatus == 'Unpaid' ||
                          paymentStatus == 'Not Received')) ...[
                    const SizedBox(height: 14),
                    _actionButton(
                      label: paymentStatus == 'Not Received'
                          ? 'Resubmit Payment'
                          : 'Continue Payment',
                      icon: Icons.payment,
                      onPressed:
                      _isCancelling || _isUpdatingOrder
                          ? null
                          : () {
                        if (orderId.isEmpty) {
                          _showMessage(
                            'Order ID is unavailable.',
                          );
                          return;
                        }

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PaymentScreen(
                                  orderId: orderId,
                                ),
                          ),
                        );
                      },
                    ),
                  ],

                  // BUYER: CANCEL ORDER
                  if (canCancel) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed:
                        _isCancelling || _isUpdatingOrder
                            ? null
                            : () => _cancelOrder(
                          orderId,
                          order,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(
                            color: Colors.red,
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isThisCancelling
                            ? const SizedBox(
                          width: 19,
                          height: 19,
                          child:
                          CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                            : const Text('Cancel Order'),
                      ),
                    ),
                  ],

                  // SELLER: CONFIRM PAYMENT
                  if (canConfirmPayment) ...[
                    const SizedBox(height: 14),
                    _actionButton(
                      label: isQr
                          ? 'Confirm QR Payment'
                          : 'Confirm Cash Received',
                      icon: Icons.verified_outlined,
                      color: Colors.teal,
                      onPressed:
                      _isUpdatingOrder || _isCancelling
                          ? null
                          : () => _confirmSellerPayment(
                        orderId,
                        order,
                      ),
                    ),
                  ],

                  // SELLER: REJECT PAYMENT
                  if (canRejectPayment) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed:
                        _isUpdatingOrder || _isCancelling
                            ? null
                            : () => _rejectSellerPayment(
                          orderId,
                          order,
                        ),
                        icon: const Icon(
                          Icons.cancel_outlined,
                        ),
                        label: const Text(
                          'Payment Not Received',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(
                            color: Colors.red,
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],

                  // SELLER: START PROCESSING
                  if (canStartProcessing) ...[
                    const SizedBox(height: 14),
                    _actionButton(
                      label: 'Start Processing',
                      icon: Icons.inventory_2_outlined,
                      onPressed:
                      _isUpdatingOrder || _isCancelling
                          ? null
                          : () => _startProcessing(
                        orderId,
                        order,
                      ),
                    ),
                  ],

                  // BUYER: CONFIRM ITEM RECEIVED
                  if (canConfirmReceived) ...[
                    const SizedBox(height: 14),
                    _actionButton(
                      label: 'Confirm Item Received',
                      icon: Icons.check_circle_outline,
                      color: Colors.green,
                      onPressed:
                      _isUpdatingOrder || _isCancelling
                          ? null
                          : () => _confirmItemReceived(
                        orderId,
                        order,
                      ),
                    ),
                  ],

                  if (isThisUpdating) ...[
                    const SizedBox(height: 10),
                    const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) {
      return Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          title: const Text('My Transactions'),
        ),
        body: const Center(
          child: Text(
            'Please log in to view your transactions.',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'My Transactions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: primaryColor,
          indicatorWeight: 3,
          tabs: const [
            Tab(
              icon: Icon(Icons.shopping_bag_outlined),
              text: 'Buying',
            ),
            Tab(
              icon: Icon(Icons.storefront_outlined),
              text: 'Selling',
            ),
          ],
        ),
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: _database.child('orders').onValue,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Unable to load transactions. Please check your Firebase Database Rules.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final buyingOrders =
          <Map<String, dynamic>>[];

          final sellingOrders =
          <Map<String, dynamic>>[];

          final value = snapshot.data?.snapshot.value;

          if (value is Map) {
            value.forEach((key, rawOrder) {
              if (rawOrder is! Map) return;

              final order =
              Map<String, dynamic>.from(rawOrder);

              order['order_id'] ??= key.toString();

              if (_text(order['buyer_uid']) == _uid) {
                buyingOrders.add(order);
              }

              if (_text(order['seller_uid']) == _uid) {
                sellingOrders.add(order);
              }
            });
          }

          buyingOrders.sort(
                (a, b) => _price(b['created_at'])
                .compareTo(_price(a['created_at'])),
          );

          sellingOrders.sort(
                (a, b) => _price(b['created_at'])
                .compareTo(_price(a['created_at'])),
          );

          return TabBarView(
            controller: _tabController,
            children: [
              _buildOrderList(
                buyingOrders,
                isBuying: true,
              ),
              _buildOrderList(
                sellingOrders,
                isBuying: false,
              ),
            ],
          );
        },
      ),
    );
  }
}

// PAYMENT REJECTION DIALOG
class _PaymentRejectionDialog extends StatefulWidget {
  const _PaymentRejectionDialog();

  @override
  State<_PaymentRejectionDialog> createState() =>
      _PaymentRejectionDialogState();
}

class _PaymentRejectionDialogState
    extends State<_PaymentRejectionDialog> {
  final TextEditingController _controller =
  TextEditingController();

  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _controller.text.trim();

    if (reason.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a reason.';
      });
      return;
    }

    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Payment Not Received'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Please explain why you cannot confirm this payment.',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Enter rejection reason...',
              errorText: _errorMessage,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          onPressed: _submit,
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
