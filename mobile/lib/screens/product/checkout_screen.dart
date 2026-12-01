
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../profile/add_edit_address_screen.dart';
import 'payment_screen.dart';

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

  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  final TextEditingController _meetupLocationController =
  TextEditingController();

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _orderCreated = false;

  String? _errorMessage;
  String? _createdOrderId;

  String _selectedDealMethod = 'Delivery';
  String _selectedPaymentMethod = 'E-Wallet QR';

  Map<String, dynamic>? _product;
  Map<String, dynamic>? _seller;
  Map<String, dynamic>? _buyer;

  List<MapEntry<String, Map<String, dynamic>>> _addresses = [];
  String? _selectedAddressId;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  bool get _isDelivery => _selectedDealMethod == 'Delivery';
  bool get _isMeetUp => _selectedDealMethod == 'Meet-up';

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

  @override
  void dispose() {
    _meetupLocationController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // LOAD CHECKOUT INFORMATION
  // --------------------------------------------------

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

      if (product['status'] != 'Approved' || reservedByUid.isNotEmpty) {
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

  // --------------------------------------------------
  // ADDRESS
  // --------------------------------------------------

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
        .where((part) =>
    part != null && part.toString().trim().isNotEmpty)
        .map((part) => part.toString().trim())
        .join(', ');
  }

  Widget _buildBuyerInformation() {
    final buyerName =
    (_buyer?['name'] ?? 'Name not set').toString();

    final buyerPhone =
    (_buyer?['phone'] ?? 'Phone not set').toString();

    final profileIncomplete = buyerName.trim().isEmpty ||
        buyerPhone.trim().isEmpty ||
        buyerName == 'Name not set' ||
        buyerPhone == 'Phone not set';

    return Container(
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
                  buyerName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  buyerPhone,
                  style: const TextStyle(color: Colors.black54),
                ),
                if (profileIncomplete)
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
    );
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
        _buildBuyerInformation(),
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
                  'Add an address before placing your delivery order.',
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
                setState(() {
                  _selectedAddressId = addressId;
                });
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
                                    color: primaryColor.withValues(
                                      alpha: 0.1,
                                    ),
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

  // --------------------------------------------------
  // MEET-UP LOCATION
  // --------------------------------------------------

  Widget _buildMeetupSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Meet-up Location',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        _buildBuyerInformation(),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: TextField(
            controller: _meetupLocationController,
            enabled: !_orderCreated,
            maxLines: 3,
            onChanged: (_) {
              setState(() {});
            },
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Enter meet-up location',
              hintText:
              'Example: UniKL MIIT main entrance, Kuala Lumpur',
              prefixIcon: Icon(
                Icons.location_on_outlined,
                color: primaryColor,
              ),
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Please agree on the exact meeting place and time with the seller.',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // DEAL METHOD
  // --------------------------------------------------

  Widget _buildDealMethodSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          RadioListTile<String>(
            contentPadding: EdgeInsets.zero,
            value: 'Delivery',
            groupValue: _selectedDealMethod,
            activeColor: primaryColor,
            onChanged: _orderCreated
                ? null
                : (value) {
              if (value == null) return;

              setState(() {
                _selectedDealMethod = value;
                _selectedPaymentMethod = 'E-Wallet QR';
              });
            },
            title: const Text(
              'Delivery',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Seller arranges delivery to your address.',
              style: TextStyle(fontSize: 12),
            ),
            secondary: const Icon(
              Icons.local_shipping_outlined,
              color: primaryColor,
            ),
          ),
          const Divider(),
          RadioListTile<String>(
            contentPadding: EdgeInsets.zero,
            value: 'Meet-up',
            groupValue: _selectedDealMethod,
            activeColor: primaryColor,
            onChanged: _orderCreated
                ? null
                : (value) {
              if (value == null) return;

              setState(() {
                _selectedDealMethod = value;
              });
            },
            title: const Text(
              'Meet-up',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Meet the seller at an agreed location.',
              style: TextStyle(fontSize: 12),
            ),
            secondary: const Icon(
              Icons.handshake_outlined,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // PAYMENT METHOD
  // --------------------------------------------------

  Widget _buildPaymentMethodSection() {
    final availableMethods =
    _isDelivery ? ['E-Wallet QR'] : ['E-Wallet QR', 'COD'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          ...availableMethods.map((method) {
            final isQr = method == 'E-Wallet QR';

            return RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              value: method,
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
              title: Text(
                method,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                isQr
                    ? 'Pay directly to the seller using their QR code.'
                    : 'Pay cash to the seller during the meet-up.',
                style: const TextStyle(fontSize: 12),
              ),
              secondary: Icon(
                isQr ? Icons.qr_code_2 : Icons.payments_outlined,
                color: primaryColor,
              ),
            );
          }),
          const Divider(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                color: Colors.orange,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _selectedPaymentMethod == 'E-Wallet QR'
                      ? 'Payment is made directly to the seller. '
                      'The seller must confirm receipt of payment. '
                      'UniThrift does not automatically verify QR transactions.'
                      : 'Please prepare the exact cash amount and pay '
                      'the seller when you meet. The seller must confirm '
                      'the payment.',
                  style: const TextStyle(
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

  // --------------------------------------------------
  // PLACE ORDER
  // --------------------------------------------------

  Future<void> _placeOrder() async {
    if (_isSubmitting || _orderCreated) return;

    final uid = _uid;

    if (uid == null) {
      _showMessage('Please log in to continue.');
      return;
    }

    if (_isDelivery && _selectedAddressId == null) {
      _showMessage('Please add and select a delivery address.');
      return;
    }

    if (_isMeetUp &&
        _meetupLocationController.text.trim().isEmpty) {
      _showMessage('Please enter your meet-up location.');
      return;
    }

    if (_isDelivery && _selectedPaymentMethod == 'COD') {
      _showMessage('COD is only available for meet-up.');
      return;
    }

    setState(() => _isSubmitting = true);

    final productRef =
    _database.child('products/${widget.productId}');

    String? orderId;
    bool productReserved = false;
    bool orderSaved = false;

    try {
      final buyerSnapshot =
      await _database.child('users/$uid').get();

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

      Map<String, dynamic>? deliveryAddress;

      if (_isDelivery) {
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

        final postcode =
        (address['postcode'] ?? '').toString().trim();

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

        deliveryAddress = {
          'address_id': _selectedAddressId,
          'address_line': addressLine,
          'postcode': postcode,
          'city': city,
          'state': state,
        };
      }

      orderId = _database.child('orders').push().key;

      if (orderId == null) {
        throw Exception('Unable to create an order.');
      }

      // Reserve product only if it is still available.
      final transactionResult = await productRef.runTransaction(
            (Object? currentData) {
          if (currentData == null || currentData is! Map) {
            return Transaction.abort();
          }

          final latestProduct =
          Map<String, dynamic>.from(currentData);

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

      final Map<String, dynamic> orderData = {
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
        'deal_method': _selectedDealMethod,
        'payment_method': _selectedPaymentMethod,
        'status': 'Pending Payment',
        'payment_status': 'Unpaid',
        'created_at': ServerValue.timestamp,
      };

      if (_isDelivery) {
        orderData['delivery_address'] = deliveryAddress;
      }

      if (_isMeetUp) {
        orderData['meetup_location'] =
            _meetupLocationController.text.trim();
      }

      await _database.child('orders/$orderId').set(orderData);

      orderSaved = true;

      try {
        await _database
            .child('users/$uid/cart/${widget.productId}')
            .remove();
      } catch (_) {
        // Order is already saved.
      }

      if (!mounted) return;

      // Navigate directly to PaymentScreen after order creation.
      setState(() {
        _orderCreated = true;
        _createdOrderId = orderId;
      });

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentScreen(
            orderId: orderId!,
          ),
        ),
      );
    } catch (e) {
      // Release reservation if order was not saved.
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
          // Check product status in Firebase if release fails.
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

  // --------------------------------------------------
  // HELPERS
  // --------------------------------------------------

  String _money(dynamic value) {
    final amount =
        double.tryParse(value?.toString() ?? '') ?? 0;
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

  // --------------------------------------------------
  // SELLER INFORMATION
  // --------------------------------------------------

  Widget _buildSellerInformation() {
    final photo =
    (_seller?['photo'] ?? _seller?['profile_image'] ?? '')
        .toString();

    final sellerName = (_seller?['name'] ??
        _product?['seller_name'] ??
        'Seller')
        .toString();

    return Container(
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
            backgroundImage:
            photo.isNotEmpty ? NetworkImage(photo) : null,
            child: photo.isEmpty ? const Icon(Icons.person) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              sellerName,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // PRODUCT SUMMARY
  // --------------------------------------------------

  Widget _buildProductSummary(Map<String, dynamic> product) {
    final image = (product['image'] ??
        product['image_url'] ??
        product['imageUrl'] ??
        '')
        .toString();

    final productName = (product['name'] ??
        product['title'] ??
        'Unnamed product')
        .toString();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 100,
              height: 100,
              child: image.isNotEmpty
                  ? Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  product['condition']?.toString() ?? '',
                  style: const TextStyle(color: Colors.grey),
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
    );
  }

  // --------------------------------------------------
  // PAYMENT SUMMARY
  // --------------------------------------------------

  Widget _buildPaymentSummary(Map<String, dynamic> product) {
    final price = _money(product['price']);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Product subtotal'),
              Text('RM $price'),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                'RM $price',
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
    );
  }

  // --------------------------------------------------
  // MAIN BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final product = _product;

    final canPlaceOrder = !_isSubmitting &&
        !_orderCreated &&
        (_isDelivery
            ? _selectedAddressId != null
            : _meetupLocationController.text.trim().isNotEmpty);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )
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
        child: Text(
          'Product information unavailable.',
        ),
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
                  _buildProductSummary(product),
                  const SizedBox(height: 24),
                  const Text(
                    'Deal Method',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildDealMethodSection(),
                  const SizedBox(height: 24),
                  if (_isDelivery)
                    _buildAddressSection()
                  else
                    _buildMeetupSection(),
                  const SizedBox(height: 24),
                  const Text(
                    'Seller Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildSellerInformation(),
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
                  _buildPaymentSummary(product),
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
                        borderRadius:
                        BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.orange.shade200,
                        ),
                      ),
                      child: Text(
                        'Order created: $_createdOrderId\n'
                            'Deal Method: $_selectedDealMethod\n'
                            'Payment Method: $_selectedPaymentMethod\n'
                            'Status: Pending Payment\n'
                            'Payment: Unpaid',
                        style: const TextStyle(
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // CONFIRM ORDER BUTTON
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
                  onPressed:
                  canPlaceOrder ? _placeOrder : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                    Colors.grey.shade400,
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child:
                    CircularProgressIndicator(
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
