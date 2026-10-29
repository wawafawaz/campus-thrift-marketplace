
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

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen>
    with SingleTickerProviderStateMixin {
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  late TabController _tabController;

  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  bool _isCancelling = false;
  String? _cancellingOrderId;

  bool _isUpdatingSellerOrder = false;
  String? _updatingSellerOrderId;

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

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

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

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openOrderDetails(String orderId) {
    if (orderId.isEmpty) {
      _showMessage('Order ID is unavailable.');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailsScreen(orderId: orderId),
      ),
    );
  }

  // SELLER TRANSACTION MANAGEMENT
  Future<void> _updateSellerOrderStatus(
      String orderId,
      Map<String, dynamic> order,
      String newStatus,
      ) async {
    if (_isUpdatingSellerOrder || _isCancelling) return;

    final uid = _uid;

    if (uid.isEmpty) {
      _showMessage('Please log in to continue.');
      return;
    }

    if (_text(order['seller_uid']) != uid) {
      _showMessage('Only the seller can update this order.');
      return;
    }

    final currentStatus = _text(order['status']);
    final paymentStatus = _text(order['payment_status']);

    // Only permit these two transitions.
    final bool validTransition =
        (currentStatus == 'Paid' &&
            paymentStatus == 'Paid' &&
            newStatus == 'Processing') ||
            (currentStatus == 'Processing' &&
                newStatus == 'Completed');

    if (!validTransition) {
      _showMessage(
        'This order cannot be updated to $newStatus.',
      );
      return;
    }

    final String actionText = newStatus == 'Processing'
        ? 'start processing this order'
        : 'mark this order as completed';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Update Order?'),
        content: Text('Are you sure you want to $actionText?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isUpdatingSellerOrder = true;
      _updatingSellerOrderId = orderId;
    });

    try {
      final orderRef = _database.child('orders/$orderId');
      final now = DateTime.now().millisecondsSinceEpoch;

      final result = await orderRef.runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final latest = Map<String, dynamic>.from(currentData);

          // Verify seller ownership again using the latest database data.
          if (_text(latest['seller_uid']) != uid) {
            return Transaction.abort();
          }

          final latestStatus = _text(latest['status']);
          final latestPaymentStatus =
          _text(latest['payment_status']);

          if (newStatus == 'Processing') {
            if (latestStatus != 'Paid' ||
                latestPaymentStatus != 'Paid') {
              return Transaction.abort();
            }

            latest['status'] = 'Processing';
            latest['processing_at'] = now;
            latest['processed_by'] = uid;
          } else if (newStatus == 'Completed') {
            if (latestStatus != 'Processing') {
              return Transaction.abort();
            }

            latest['status'] = 'Completed';
            latest['completed_at'] = now;
            latest['completed_by'] = uid;
          } else {
            return Transaction.abort();
          }

          return Transaction.success(latest);
        },
        applyLocally: false,
      );

      if (!mounted) return;

      if (result.committed) {
        _showMessage(
          newStatus == 'Processing'
              ? 'Order is now being processed.'
              : 'Order marked as completed.',
        );
      } else {
        _showMessage(
          'Order was not updated. Its status may have changed. '
              'Please refresh and try again.',
        );
      }
    } catch (e) {
      if (mounted) {
        _showMessage(
          'Unable to update order: '
              '${e.toString().replaceFirst('Exception: ', '')}',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingSellerOrder = false;
          _updatingSellerOrderId = null;
        });
      }
    }
  }

  // BUYER CANCEL ORDER
  Future<void> _cancelOrder(
      String orderId,
      Map<String, dynamic> order,
      ) async {
    if (_isCancelling || _isUpdatingSellerOrder) return;

    final uid = _uid;

    if (uid.isEmpty) {
      _showMessage('Please log in to continue.');
      return;
    }

    if (_text(order['buyer_uid']) != uid) {
      _showMessage('Only the buyer can cancel this order.');
      return;
    }

    if (_text(order['status']) != 'Pending Payment' ||
        _text(order['payment_status']) != 'Unpaid') {
      _showMessage('This order can no longer be cancelled.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Order?'),
        content: const Text(
          'Are you sure you want to cancel this order? '
              'The product may become available to other buyers.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Order'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isCancelling = true;
      _cancellingOrderId = orderId;
    });

    try {
      final orderRef = _database.child('orders/$orderId');

      final orderResult = await orderRef.runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final latest = Map<String, dynamic>.from(currentData);

          if (_text(latest['buyer_uid']) != uid ||
              _text(latest['status']) != 'Pending Payment' ||
              _text(latest['payment_status']) != 'Unpaid') {
            return Transaction.abort();
          }

          latest['status'] = 'Cancelled';
          latest['cancelled_by'] = uid;
          latest['cancelled_at'] =
              DateTime.now().millisecondsSinceEpoch;

          return Transaction.success(latest);
        },
        applyLocally: false,
      );

      if (!orderResult.committed) {
        throw Exception(
          'Order could not be cancelled. Please refresh and try again.',
        );
      }

      final latestOrder = _toMap(orderResult.snapshot.value);
      final productId = _text(latestOrder['product_id']).trim();

      if (productId.isEmpty) {
        if (mounted) {
          _showMessage(
            'Order cancelled, but product ID is missing. '
                'Please check Firebase order data.',
          );
        }
        return;
      }

      final productRef = _database.child('products/$productId');

      final productResult = await productRef.runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final product = Map<String, dynamic>.from(currentData);
          final status = _text(product['status']);
          final reservedByUid = _text(product['reserved_by_uid']);

          if (reservedByUid.isNotEmpty && reservedByUid != uid) {
            return Transaction.abort();
          }

          if (status != 'Reserved' && status != 'Approved') {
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
            ? 'Order cancelled. Product reservation cleared successfully.'
            : 'Order cancelled, but the product reservation was not cleared. '
            'Please check the product data in Firebase.',
      );
    } catch (e) {
      if (mounted) {
        _showMessage(
          'Unable to cancel order: '
              '${e.toString().replaceFirst('Exception: ', '')}',
        );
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
          style: const TextStyle(fontWeight: FontWeight.bold),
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
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final order = orders[index];

        final orderId = _text(order['order_id']);
        final status = _text(order['status'], 'Unknown');
        final paymentStatus =
        _text(order['payment_status'], 'Unknown');
        final productName =
        _text(order['product_name'], 'Unnamed product');
        final image = _text(order['product_image']);
        final price = _price(order['price']);

        final canCancel = isBuying &&
            status == 'Pending Payment' &&
            paymentStatus == 'Unpaid';

        final isThisCancelling =
            _isCancelling && _cancellingOrderId == orderId;

        final isThisUpdating =
            _isUpdatingSellerOrder &&
                _updatingSellerOrderId == orderId;

        // Seller actions only appear for the relevant order state.
        final canStartProcessing = !isBuying &&
            status == 'Paid' &&
            paymentStatus == 'Paid';

        final canCompleteOrder =
            !isBuying && status == 'Processing';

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
                border: Border.all(color: Colors.grey.shade200),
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
                            color: _statusColor(status).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                  _infoRow('Order date', _formatDate(order['created_at'])),
                  const SizedBox(height: 7),
                  _infoRow('Payment', paymentStatus),
                  if (status == 'Cancelled' &&
                      order['cancelled_at'] != null) ...[
                    const SizedBox(height: 7),
                    _infoRow(
                      'Cancelled on',
                      _formatDate(order['cancelled_at']),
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

                  // BUYER: Continue Payment
                  if (isBuying &&
                      status == 'Pending Payment' &&
                      paymentStatus == 'Unpaid') ...[
                    const SizedBox(height: 14),
                    _actionButton(
                      label: 'Continue Payment',
                      icon: Icons.payment,
                      onPressed: _isCancelling
                          ? null
                          : () {
                        if (orderId.isEmpty) {
                          _showMessage('Order ID is unavailable.');
                          return;
                        }

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PaymentScreen(orderId: orderId),
                          ),
                        );
                      },
                    ),
                  ],

                  // BUYER: Cancel Order
                  if (canCancel) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _isCancelling ||
                            _isUpdatingSellerOrder
                            ? null
                            : () => _cancelOrder(orderId, order),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isThisCancelling
                            ? const SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                            : const Text('Cancel Order'),
                      ),
                    ),
                  ],

                  // SELLER: Start processing only after confirmed payment.
                  if (canStartProcessing) ...[
                    const SizedBox(height: 14),
                    _actionButton(
                      label: 'Start Processing',
                      icon: Icons.inventory_2_outlined,
                      onPressed: _isUpdatingSellerOrder ||
                          _isCancelling
                          ? null
                          : () => _updateSellerOrderStatus(
                        orderId,
                        order,
                        'Processing',
                      ),
                    ),
                  ],

                  // SELLER: Complete an order being processed.
                  if (canCompleteOrder) ...[
                    const SizedBox(height: 14),
                    _actionButton(
                      label: 'Mark as Completed',
                      icon: Icons.check_circle_outline,
                      onPressed: _isUpdatingSellerOrder ||
                          _isCancelling
                          ? null
                          : () => _updateSellerOrderStatus(
                        orderId,
                        order,
                        'Completed',
                      ),
                      color: Colors.green,
                    ),
                  ],

                  if (isThisUpdating) ...[
                    const SizedBox(height: 10),
                    const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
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
        appBar: AppBar(title: const Text('My Transactions')),
        body: const Center(
          child: Text('Please log in to view your transactions.'),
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
                  'Unable to load transactions. '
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

          final buyingOrders = <Map<String, dynamic>>[];
          final sellingOrders = <Map<String, dynamic>>[];

          final value = snapshot.data?.snapshot.value;

          if (value is Map) {
            value.forEach((key, rawOrder) {
              if (rawOrder is! Map) return;

              final order = Map<String, dynamic>.from(rawOrder);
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
              _buildOrderList(buyingOrders, isBuying: true),
              _buildOrderList(sellingOrders, isBuying: false),
            ],
          );
        },
      ),
    );
  }
}
