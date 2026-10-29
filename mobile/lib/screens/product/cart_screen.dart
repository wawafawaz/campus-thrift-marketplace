
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../product/checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  String? _selectedProductId;

  final Set<String> _autoRemovingIds = {};

  Future<void> _removeUnavailableCartItem(
      String uid,
      String productId,
      ) async {
    if (!_autoRemovingIds.add(productId)) return;

    try {
      await FirebaseDatabase.instance
          .ref('users/$uid/cart/$productId')
          .remove();

      if (!mounted) return;

      setState(() {
        if (_selectedProductId == productId) {
          _selectedProductId = null;
        }

        _prices.remove(productId);
        _availability.remove(productId);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to remove unavailable item from cart.',
          ),
        ),
      );
    } finally {
      _autoRemovingIds.remove(productId);
    }
  }

  final Map<String, double> _prices = {};
  final Map<String, bool> _availability = {};

  double _getPrice(dynamic price) {
    if (price is num) return price.toDouble();
    return double.tryParse(price?.toString() ?? '') ?? 0.0;
  }

  void _syncProduct(
      String productId,
      double price,
      bool available,
      ) {
    if (_prices[productId] == price &&
        _availability[productId] == available) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (_prices[productId] != price ||
          _availability[productId] != available) {
        setState(() {
          _prices[productId] = price;
          _availability[productId] = available;

          if (!available && _selectedProductId == productId) {
            _selectedProductId = null;
          }
        });
      }
    });
  }

  Future<void> _removeItem(
      BuildContext context,
      String uid,
      String productId,
      ) async {
    try {
      await FirebaseDatabase.instance
          .ref('users/$uid/cart/$productId')
          .remove();

      if (!mounted) return;

      setState(() {
        if (_selectedProductId == productId) {
          _selectedProductId = null;
        }

        _prices.remove(productId);
        _availability.remove(productId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Item removed from cart.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to remove item: $e'),
        ),
      );
    }
  }

  Widget _emptyCart() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 120,
              width: 120,
              decoration: BoxDecoration(
                color: const Color(0xFFEEEDFF),
                borderRadius: BorderRadius.circular(35),
              ),
              child: const Icon(
                Icons.shopping_cart_outlined,
                size: 58,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your cart is empty',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF202124),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Discover something you love and add it to your cart!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Continue Exploring'),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,
                side: const BorderSide(color: primaryColor),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _unavailableItem(
      BuildContext context,
      String uid,
      String productId,
      ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            color: Colors.grey,
            size: 32,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Product no longer available',
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: () => _removeItem(
              context,
              uid,
              productId,
            ),
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.redAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _productCard(
      BuildContext context,
      String uid,
      String productId,
      Map<String, dynamic> product,
      ) {
    final name =
        product['name']?.toString() ?? 'Unnamed product';
    final price = _getPrice(product['price']);
    final imageUrl = product['image']?.toString() ?? '';
    final condition = product['condition']?.toString() ?? '';
    final status = (product['status'] ?? '').toString();
    final reservedByUid =
    (product['reserved_by_uid'] ?? '').toString();

    final isAvailable =
        status == 'Approved' && reservedByUid.isEmpty;

    _syncProduct(productId, price, isAvailable);

    final isSelected =
        _selectedProductId == productId && isAvailable;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected
              ? const Color(0xFFCECBFF)
              : const Color(0xFFEEEEF2),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Checkbox(
              value: isSelected,
              activeColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
              onChanged: isAvailable
                  ? (checked) {
                setState(() {
                  if (checked == true) {
                    // Hanya satu barang boleh dipilih.
                    _selectedProductId = productId;
                  } else {
                    _selectedProductId = null;
                  }
                });
              }
                  : null,
            ),

            // Product image
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                imageUrl,
                width: 84,
                height: 100,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 84,
                    height: 100,
                    color: const Color(0xFFF0F1F5),
                    child: const Icon(
                      Icons.image_not_supported_outlined,
                      color: Colors.grey,
                      size: 30,
                    ),
                  );
                },
              )
                  : Container(
                width: 84,
                height: 100,
                color: const Color(0xFFF0F1F5),
                child: const Icon(
                  Icons.image_outlined,
                  color: Colors.grey,
                  size: 30,
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Product details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF202124),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    condition.isNotEmpty
                        ? condition
                        : 'Condition not specified',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'RM ${price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  if (!isAvailable) ...[
                    const SizedBox(height: 5),
                    const Text(
                      'Currently unavailable',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            IconButton(
              tooltip: 'Remove item',
              onPressed: () => _removeItem(
                context,
                uid,
                productId,
              ),
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.redAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          title: const Text('My Cart'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF202124),
          surfaceTintColor: Colors.white,
          elevation: 0,
        ),
        body: const Center(
          child: Text('Please log in to view your cart.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'My Cart',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202124),
        surfaceTintColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: FirebaseDatabase.instance
            .ref('users/$uid/cart')
            .onValue,
        builder: (context, cartSnapshot) {
          if (cartSnapshot.hasError) {
            return const Center(
              child: Text('Unable to load your cart.'),
            );
          }

          if (cartSnapshot.connectionState ==
              ConnectionState.waiting &&
              !cartSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            );
          }

          final raw = cartSnapshot.data?.snapshot.value;

          if (raw == null || raw is! Map || raw.isEmpty) {
            return _emptyCart();
          }

          final cartItems = raw.entries.toList();

          final availableCount = cartItems.where((entry) {
            final id = entry.key.toString();
            return _availability[id] == true;
          }).length;

          final selectedId = _selectedProductId;
          final selectedIsAvailable = selectedId != null &&
              _availability[selectedId] == true &&
              cartItems.any(
                    (entry) => entry.key.toString() == selectedId,
              );

          final selectedCount = selectedIsAvailable ? 1 : 0;
          final total = selectedIsAvailable
              ? (_prices[selectedId] ?? 0.0)
              : 0.0;

          return Column(
            children: [
              // Cart summary header
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEEDFF),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${cartItems.length} item(s) in cart',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$availableCount available',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Product list
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  itemCount: cartItems.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final entry = cartItems[index];
                    final productId = entry.key.toString();

                    return StreamBuilder<DatabaseEvent>(
                      stream: FirebaseDatabase.instance
                          .ref('products/$productId')
                          .onValue,
                      builder: (context, productSnapshot) {
                        if (productSnapshot.hasError) {
                          return const Card(
                            child: ListTile(
                              title: Text('Unable to load product.'),
                            ),
                          );
                        }

                        if (!productSnapshot.hasData) {
                          return const Card(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: primaryColor,
                                ),
                              ),
                            ),
                          );
                        }

                        final productRaw =
                            productSnapshot.data!.snapshot.value;

                        if (productRaw == null || productRaw is! Map) {
                          return _unavailableItem(
                            context,
                            uid,
                            productId,
                          );
                        }

                        final product =
                        Map<String, dynamic>.from(productRaw);

                        final status = (product['status'] ?? '').toString();
                        final reservedByUid =
                        (product['reserved_by_uid'] ?? '').toString();

                        final isAvailable =
                            status == 'Approved' && reservedByUid.isEmpty;

                        if (!isAvailable) {
                          _removeUnavailableCartItem(uid, productId);

                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: Text(
                                'Removing unavailable item...',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          );
                        }

                        return _productCard(
                          context,
                          uid,
                          productId,
                          product,
                        );
                      },
                    );
                  },
                ),
              ),

              // Bottom order summary
              Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Selected item ($selectedCount)',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Text(
                            'RM ${total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () {
                            if (!selectedIsAvailable) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please select one available item.',
                                  ),
                                ),
                              );
                              return;
                            }

                            final selectedProductId = _selectedProductId;

                            if (selectedProductId == null) {
                              return;
                            }

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CheckoutScreen(
                                  productId: selectedProductId,
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Checkout Selected Item',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
