import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../profile/add_edit_address_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final String productId;

  const CheckoutScreen({
    super.key,
    required this.productId,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _orderCreated = false;

  String? _errorMessage;
  String? _createdOrderId;

  String _selectedPaymentMethod = 'Online Banking';

  Map<String, dynamic>? _product;
  Map<String, dynamic>? _seller;
  Map<String, dynamic>? _buyer;

  List<MapEntry<String, Map<String, dynamic>>> _addresses = [];
  String? _selectedAddressId;

  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  DatabaseReference get _addressesRef =>
      _database.child('users/$_uid/addresses');

  Map<String, dynamic> _toMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return <String, dynamic>{};
  }

  @override
  void initState() {
    super.initState();
    _loadCheckoutDetails();
  }

  Future<void> _loadCheckoutDetails() async {
    try {
      final uid = _uid;

      if (uid == null) {
        throw Exception('Please log in to continue.');
      }

      final productSnapshot =
      await _database.child('products/${widget.productId}').get();

      if (!productSnapshot.exists || productSnapshot.value == null) {
        throw Exception('This product is no longer available.');
      }

      final product = _toMap(productSnapshot.value);

      final reservedByUid =
      (product['reserved_by_uid'] ?? '').toString();

      if (product['status'] != 'Approved' ||
          reservedByUid.isNotEmpty) {
        throw Exception('This product is no longer available.');
      }

      final sellerUid = (product['created_by_uid'] ??
          product['seller_uid'] ??
          product['user_id'] ??
          '')
          .toString();

      if (sellerUid.isEmpty) {
        throw Exception('Seller information is unavailable.');
      }

      if (sellerUid == uid) {
        throw Exception('You cannot buy your own product.');
      }

      Map<String, dynamic>? seller;

      try {
        final sellerSnapshot =
        await _database.child('users/$sellerUid').get();

        if (sellerSnapshot.exists && sellerSnapshot.value != null) {
          seller = _toMap(sellerSnapshot.value);
        }
      } catch (_) {
        seller = null;
      }

      seller ??= <String, dynamic>{
        'name': product['seller_name'] ?? 'Seller',
        'photo': product['seller_photo'] ?? '',
      };

      final buyerSnapshot = await _database.child('users/$uid').get();
      final buyer = _toMap(buyerSnapshot.value);

      final addressSnapshot = await _addressesRef.get();

      final addresses = <MapEntry<String, Map<String, dynamic>>>[];

      if (addressSnapshot.exists) {
        for (final child in addressSnapshot.children) {
          if (child.key != null && child.value is Map) {
            addresses.add(
              MapEntry(child.key!, _toMap(child.value)),
            );
          }
        }
      }

      String? selectedAddressId;

      for (final entry in addresses) {
        if (entry.value['is_default'] == true) {
          selectedAddressId = entry.key;
          break;
        }
      }

      if (selectedAddressId == null && addresses.isNotEmpty) {
        selectedAddressId = addresses.first.key;
      }

      if (!mounted) return;

      setState(() {
        _product = product;
        _seller = seller;
        _buyer = buyer;
        _addresses = addresses;
        _selectedAddressId = selectedAddressId;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _addAddress() async {
    if (_orderCreated) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddEditAddressScreen(),
      ),
    );

    if (result == true && mounted) {
      setState(() => _isLoading = true);
      await _loadCheckoutDetails();
    }
  }

  String _formatAddress(Map<String, dynamic> address) {
    final parts = [
      address['address_line'],
      address['postcode'],
      address['city'],
      address['state'],
    ];

    return parts
        .where(
          (part) =>
      part != null && part.toString().trim().isNotEmpty,
    )
        .map((part) => part.toString().trim())
        .join(', ');
  }

  String _money(dynamic value) {
    final amount = double.tryParse(value?.toString() ?? '') ?? 0;
    return amount.toStringAsFixed(2);
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  Future<void> _placeOrder() async {
    if (_isSubmitting || _orderCreated) return;

    final uid = _uid;

    if (uid == null) {
      _showMessage('Please log in to continue.');
      return;
    }

    if (_selectedAddressId == null) {
      _showMessage('Please add and select a delivery address.');
      return;
    }

    setState(() => _isSubmitting = true);

    final productRef =
    _database.child('products/${widget.productId}');

    String? orderId;
    bool productReserved = false;
    bool orderSaved = false;

    try {
      final buyerSnapshot = await _database.child('users/$uid').get();

      if (!buyerSnapshot.exists || buyerSnapshot.value is! Map) {
        throw Exception('Unable to load your profile.');
      }

      final buyer = _toMap(buyerSnapshot.value);

      final buyerName = (buyer['name'] ?? '').toString().trim();
      final buyerPhone = (buyer['phone'] ?? '').toString().trim();

      if (buyerName.isEmpty || buyerPhone.isEmpty) {
        throw Exception(
          'Please complete your name and phone number in Edit Profile.',
        );
      }

      final addressSnapshot =
      await _addressesRef.child(_selectedAddressId!).get();

      if (!addressSnapshot.exists || addressSnapshot.value is! Map) {
        throw Exception(
          'The selected address is no longer available. '
              'Please select another address.',
        );
      }

      final address = _toMap(addressSnapshot.value);

      final addressLine =
      (address['address_line'] ?? '').toString().trim();
      final postcode = (address['postcode'] ?? '').toString().trim();
      final city = (address['city'] ?? '').toString().trim();
      final state = (address['state'] ?? '').toString().trim();

      if (addressLine.isEmpty ||
          postcode.isEmpty ||
          city.isEmpty ||
          state.isEmpty) {
        throw Exception(
          'Please complete all fields in your delivery address.',
        );
      }

      orderId = _database.child('orders').push().key;

      if (orderId == null) {
        throw Exception('Unable to create an order.');
      }

      // Reserve the product only if it is still available.
      final transactionResult = await productRef.runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final latestProduct = Map<String, dynamic>.from(currentData);

          final reservedByUid =
          (latestProduct['reserved_by_uid'] ?? '').toString();

          if (latestProduct['status'] != 'Approved' ||
              reservedByUid.isNotEmpty) {
            return Transaction.abort();
          }

          final sellerUid = (latestProduct['created_by_uid'] ??
              latestProduct['seller_uid'] ??
              latestProduct['user_id'] ??
              '')
              .toString();

          if (sellerUid.isEmpty || sellerUid == uid) {
            return Transaction.abort();
          }

          latestProduct['status'] = 'Reserved';
          latestProduct['reserved_by_uid'] = uid;
          latestProduct['reserved_at'] = ServerValue.timestamp;

          return Transaction.success(latestProduct);
        },
        applyLocally: false,
      );

      if (!transactionResult.committed) {
        throw Exception(
          'This product is no longer available. '
              'Please refresh and try again.',
        );
      }

      productReserved = true;

      final latestSnapshot = transactionResult.snapshot;

      if (latestSnapshot.value == null ||
          latestSnapshot.value is! Map) {
        throw Exception('Unable to verify the reserved product.');
      }

      final latestProduct = _toMap(latestSnapshot.value);

      final latestSellerUid = (latestProduct['created_by_uid'] ??
          latestProduct['seller_uid'] ??
          latestProduct['user_id'] ??
          '')
          .toString();

      if (latestSellerUid.isEmpty || latestSellerUid == uid) {
        throw Exception('Invalid seller information.');
      }

      final sellerName = (_seller?['name'] ??
          latestProduct['seller_name'] ??
          'Seller')
          .toString();

      final productName = (latestProduct['name'] ??
          latestProduct['title'] ??
          'Unnamed product')
          .toString();

      final productImage = (latestProduct['image'] ??
          latestProduct['image_url'] ??
          latestProduct['imageUrl'] ??
          '')
          .toString();

      // Save order details.
      await _database.child('orders/$orderId').set({
        'order_id': orderId,
        'product_id': widget.productId,
        'product_name': productName,
        'product_image': productImage,
        'price': latestProduct['price'] ?? 0,
        'buyer_uid': uid,
        'buyer_name': buyerName,
        'buyer_phone': buyerPhone,
        'seller_uid': latestSellerUid,
        'seller_name': sellerName,
        'delivery_address': {
          'address_id': _selectedAddressId,
          'address_line': addressLine,
          'postcode': postcode,
          'city': city,
          'state': state,
        },
        'status': 'Pending Payment',
        'payment_status': 'Unpaid',
        'payment_method': _selectedPaymentMethod,
        'created_at': ServerValue.timestamp,
      });

      orderSaved = true;

      // Remove the product from the buyer's cart.
      try {
        await _database
            .child('users/$uid/cart/${widget.productId}')
            .remove();
      } catch (_) {
        // Order is already saved.
      }

      if (!mounted) return;

      setState(() {
        _orderCreated = true;
        _createdOrderId = orderId;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  color: primaryColor,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text('Order Created'),
                ),
              ],
            ),
            content: Text(
              'Your order has been created successfully.\n\n'
                  'Order ID: $orderId\n\n'
                  'Payment status: Unpaid\n\n'
                  'Online payment is not connected yet. '
                  'No payment has been processed.',
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      // Release only this buyer's reservation if the order was not saved.
      if (productReserved && !orderSaved) {
        try {
          await productRef.runTransaction(
                (Object? currentData) {
              if (currentData == null || currentData is! Map) {
                return Transaction.abort();
              }

              final latestProduct =
              Map<String, dynamic>.from(currentData);

              if (latestProduct['status'] != 'Reserved' ||
                  latestProduct['reserved_by_uid'] != uid) {
                return Transaction.abort();
              }

              latestProduct['status'] = 'Approved';
              latestProduct.remove('reserved_by_uid');
              latestProduct.remove('reserved_at');

              return Transaction.success(latestProduct);
            },
            applyLocally: false,
          );
        } catch (_) {
          // Check the product in Firebase if release fails.
        }
      }

      if (mounted) {
        _showMessage(
          'Unable to place order: '
              '${e.toString().replaceFirst('Exception: ', '')}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildAddressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Delivery Address',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _orderCreated ? null : _addAddress,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.person_outline,
                color: primaryColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (_buyer?['name'] ?? 'Name not set').toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (_buyer?['phone'] ?? 'Phone not set').toString(),
                      style: const TextStyle(color: Colors.black54),
                    ),
                    if ((_buyer?['name'] ?? '').toString().trim().isEmpty ||
                        (_buyer?['phone'] ?? '').toString().trim().isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Please complete your name and phone number in Edit Profile.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (_addresses.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.location_off_outlined,
                  size: 38,
                  color: Colors.grey,
                ),
                const SizedBox(height: 8),
                const Text(
                  'No delivery address saved',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Add an address before placing your order.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _orderCreated ? null : _addAddress,
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('Add Address'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          )
        else
          ..._addresses.map((entry) {
            final addressId = entry.key;
            final address = entry.value;
            final selected = _selectedAddressId == addressId;
            final isDefault = address['is_default'] == true;

            return GestureDetector(
              onTap: _orderCreated
                  ? null
                  : () {
                setState(() => _selectedAddressId = addressId);
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? primaryColor
                        : Colors.grey.shade200,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected ? primaryColor : Colors.grey,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Delivery Address',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (isDefault)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    'Default',
                                    style: TextStyle(
                                      color: primaryColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _formatAddress(address),
                            style: const TextStyle(
                              color: Colors.black54,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPaymentMethodSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          RadioListTile<String>(
            contentPadding: EdgeInsets.zero,
            value: 'Online Banking',
            groupValue: _selectedPaymentMethod,
            activeColor: primaryColor,
            onChanged: _orderCreated
                ? null
                : (value) {
              if (value != null) {
                setState(() {
                  _selectedPaymentMethod = value;
                });
              }
            },
            title: const Text(
              'Online Banking',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'ToyyibPay integration is not available yet.',
              style: TextStyle(fontSize: 12),
            ),
            secondary: const Icon(
              Icons.account_balance_outlined,
              color: primaryColor,
            ),
          ),
          const Divider(),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                color: Colors.orange,
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'No payment will be processed yet. Your order will '
                      'remain unpaid until a payment gateway is integrated '
                      'and payment is verified.',
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    final seller = _seller;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Checkout'),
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
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = null;
                  });
                  _loadCheckoutDetails();
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      )
          : product == null
          ? const Center(
        child: Text('Product information unavailable.'),
      )
          : Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Order Summary',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 100,
                            height: 100,
                            child: ((product['image'] ??
                                product['image_url'] ??
                                product['imageUrl'])
                                ?.toString()
                                .isNotEmpty ??
                                false)
                                ? Image.network(
                              (product['image'] ??
                                  product['image_url'] ??
                                  product['imageUrl'])
                                  .toString(),
                              fit: BoxFit.cover,
                              errorBuilder: (
                                  context,
                                  error,
                                  stackTrace,
                                  ) =>
                              const Icon(
                                Icons.image_not_supported,
                                size: 35,
                              ),
                            )
                                : const Icon(
                              Icons.image,
                              size: 35,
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
                                (product['name'] ??
                                    product['title'] ??
                                    'Unnamed product')
                                    .toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                product['condition']
                                    ?.toString() ??
                                    '',
                                style: const TextStyle(
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'RM ${_money(product['price'])}',
                                style: const TextStyle(
                                  color: primaryColor,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _buildAddressSection(),

                  const SizedBox(height: 24),
                  const Text(
                    'Seller Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundImage: ((seller?['photo'] ??
                              seller?['profile_image'])
                              ?.toString()
                              .isNotEmpty ??
                              false)
                              ? NetworkImage(
                            (seller?['photo'] ??
                                seller?['profile_image'])
                                .toString(),
                          )
                              : null,
                          child: ((seller?['photo'] ??
                              seller?['profile_image'])
                              ?.toString()
                              .isNotEmpty ??
                              false)
                              ? null
                              : const Icon(Icons.person),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            (seller?['name'] ??
                                product['seller_name'] ??
                                'Seller')
                                .toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Text(
                    'Payment Method',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildPaymentMethodSection(),

                  const SizedBox(height: 24),
                  const Text(
                    'Payment Summary',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Product subtotal'),
                            Text(
                              'RM ${_money(product['price'])}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(),
                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              'RM ${_money(product['price'])}',
                              style: const TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  if (_orderCreated &&
                      _createdOrderId != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(
                          alpha: 0.08,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.orange.shade200,
                        ),
                      ),
                      child: Text(
                        'Order created: $_createdOrderId\n'
                            'Status: Pending Payment\n'
                            'Payment: Unpaid',
                        style: const TextStyle(height: 1.6),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x11000000),
                  blurRadius: 10,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ||
                      _orderCreated ||
                      _selectedAddressId == null
                      ? null
                      : _placeOrder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                    Colors.grey.shade400,
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
                      : Text(
                    _orderCreated
                        ? 'Order Created'
                        : 'Confirm Order',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}