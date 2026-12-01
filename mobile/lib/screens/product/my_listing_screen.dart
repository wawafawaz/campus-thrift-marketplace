
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../services/product_service.dart';
import '../../screens/product/edit_listing_screen.dart';

class MyListingScreen extends StatefulWidget {
  const MyListingScreen({super.key});

  @override
  State<MyListingScreen> createState() => _MyListingScreenState();
}

class _MyListingScreenState extends State<MyListingScreen> {
  final ProductService productService = ProductService();

  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color backgroundColor = Color(0xFFF8F9FB);

  User? get currentUser => FirebaseAuth.instance.currentUser;

  // Get product IDs with completed orders belonging to this seller.
  Set<String> _getCompletedProductIds(
      DataSnapshot snapshot,
      String sellerUid,
      ) {
    final Set<String> completedProductIds = {};

    if (!snapshot.exists || snapshot.value is! Map) {
      return completedProductIds;
    }

    final orders = Map<dynamic, dynamic>.from(
      snapshot.value as Map,
    );

    for (final entry in orders.entries) {
      if (entry.value is! Map) continue;

      final order = Map<dynamic, dynamic>.from(
        entry.value as Map,
      );

      final sellerId =
      (order['seller_uid'] ?? '').toString();

      final productId =
      (order['product_id'] ?? '').toString();

      final orderStatus = (order['status'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      if (sellerId == sellerUid &&
          productId.isNotEmpty &&
          orderStatus == 'completed') {
        completedProductIds.add(productId);
      }
    }

    return completedProductIds;
  }

  // Delete product.
  Future<void> _deleteProduct(String productId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Listing'),
        content: const Text(
          'Are you sure you want to delete this listing?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await productService.deleteProduct(productId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listing deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete listing: $e'),
        ),
      );
    }
  }

  // Mark product as Sold.
  Future<void> _markAsSold(String productId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mark as Sold'),
        content: const Text(
          'Are you sure you want to mark this product as sold?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Mark as Sold'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await productService.markAsSold(productId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product marked as sold.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to mark as sold: $e'),
        ),
      );
    }
  }

  // Request to put manually sold product back on the shelf.
  Future<void> _requestRelist(String productId) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return const _RelistReasonDialog();
      },
    );

    if (!mounted) return;

    if (reason == null || reason.trim().isEmpty) {
      return;
    }

    try {
      await productService.requestRelist(
        id: productId,
        reason: reason.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Re-list request submitted. '
                'Waiting for admin approval.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to submit request: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Navigate to Edit Listing.
  void _editProduct(
      String productId,
      Map<String, dynamic> item,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditListingScreen(
          productKey: productId,
          data: item,
        ),
      ),
    );
  }

  // Empty state.
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 54,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No Listings Yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your products will appear here when you create a listing.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Product image.
  Widget _buildProductImage(Map<String, dynamic> item) {
    final imageUrl =
    (item['imageUrl'] ?? item['image'] ?? '').toString();

    return Container(
      width: 100,
      height: 110,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageUrl.isNotEmpty
          ? Image.network(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(
            Icons.image_not_supported_outlined,
            color: Colors.grey,
            size: 36,
          );
        },
      )
          : const Icon(
        Icons.image_outlined,
        color: Colors.grey,
        size: 36,
      ),
    );
  }

  // Product status badge.
  Widget _buildStatus(String status) {
    final normalizedStatus = status.trim().toLowerCase();

    Color statusColor;
    Color background;

    switch (normalizedStatus) {
      case 'approved':
      case 'available':
      case 'active':
        statusColor = Colors.green.shade700;
        background = Colors.green.shade50;
        break;

      case 'reserved':
        statusColor = Colors.orange.shade800;
        background = Colors.orange.shade50;
        break;

      case 'sold':
        statusColor = Colors.grey.shade700;
        background = Colors.grey.shade200;
        break;

      case 'pending':
        statusColor = Colors.blueGrey.shade700;
        background = Colors.blueGrey.shade50;
        break;

      case 'rejected':
        statusColor = Colors.red.shade700;
        background = Colors.red.shade50;
        break;

      default:
        statusColor = Colors.grey.shade700;
        background = Colors.grey.shade100;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.isEmpty ? 'Unknown' : status,
        style: TextStyle(
          color: statusColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Product card.
  Widget _buildProductCard(
      String productId,
      Map<String, dynamic> item, {
        required bool hasCompletedOrder,
      }) {
    final name =
    (item['name'] ?? 'Untitled Product').toString();

    final price = item['price'] ?? 0;

    final status =
    (item['status'] ?? 'Pending').toString();

    final normalizedStatus = status.trim().toLowerCase();

    final isSold = normalizedStatus == 'sold';
    final isReserved = normalizedStatus == 'reserved';

    final relistData = item['relist_request'] is Map
        ? Map<String, dynamic>.from(item['relist_request'])
        : <String, dynamic>{};

    final relistStatus =
    (relistData['status'] ?? '').toString().toLowerCase();

    final soldSource =
    (item['sold_source'] ?? '').toString().toLowerCase();

    // Allow marking as sold for available products.
    final canMarkAsSold = !isSold &&
        (
            normalizedStatus == 'approved' ||
                normalizedStatus == 'available' ||
                normalizedStatus == 'active' ||
                (isReserved && hasCompletedOrder)
        );

    // Cannot edit Reserved or Sold products.
    final canEdit = !isSold && !isReserved;

    // Only manually sold products without completed orders
    // can request to be listed again.
    final canRequestRelist = isSold &&
        !hasCompletedOrder &&
        soldSource != 'order' &&
        relistStatus != 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProductImage(item),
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
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'RM ${price.toString()}',
                      style: const TextStyle(
                        color: primaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    _buildStatus(status),

                    if (isReserved && hasCompletedOrder) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Order completed',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],

                    if (isSold && relistStatus == 'pending') ...[
                      const SizedBox(height: 8),
                      Text(
                        'Re-list request pending admin approval',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],

                    if (isSold && relistStatus == 'rejected') ...[
                      const SizedBox(height: 8),
                      Text(
                        'Re-list request rejected',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      if ((relistData['admin_reason'] ?? '')
                          .toString()
                          .isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Admin reason: '
                                '${relistData['admin_reason']}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _deleteProduct(productId),
                icon: const Icon(
                  Icons.delete_outline,
                  size: 18,
                ),
                label: const Text('Delete'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: BorderSide(
                    color: Colors.red.shade200,
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 11,
                    horizontal: 12,
                  ),
                ),
              ),

              if (canEdit)
                OutlinedButton.icon(
                  onPressed: () {
                    _editProduct(productId, item);
                  },
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                  ),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: const BorderSide(
                      color: primaryColor,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 12,
                    ),
                  ),
                ),

              if (canMarkAsSold)
                ElevatedButton.icon(
                  onPressed: () => _markAsSold(productId),
                  icon: const Icon(
                    Icons.check_circle_outline,
                    size: 18,
                  ),
                  label: const Text('Sold'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 12,
                    ),
                  ),
                ),

              if (canRequestRelist)
                ElevatedButton.icon(
                  onPressed: () => _requestRelist(productId),
                  icon: const Icon(
                    Icons.refresh,
                    size: 18,
                  ),
                  label: const Text(
                    'Re-put on Shelf',
                    textAlign: TextAlign.center,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 12,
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
    final user = currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: backgroundColor,
        body: Center(
          child: Text('Please log in to view your listings.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'My Listings',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(
          color: Colors.black87,
        ),
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: productService.getProducts().onValue,
        builder: (context, productSnapshot) {
          if (productSnapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load listings. Please try again.',
              ),
            );
          }

          if (productSnapshot.connectionState ==
              ConnectionState.waiting &&
              !productSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
              ),
            );
          }

          final products = <MapEntry<String, dynamic>>[];

          final productValue =
              productSnapshot.data?.snapshot.value;

          if (productValue is Map) {
            final productMap =
            Map<dynamic, dynamic>.from(productValue);

            for (final entry in productMap.entries) {
              if (entry.value is! Map) continue;

              final item = Map<dynamic, dynamic>.from(
                entry.value as Map,
              );

              final sellerUid =
              (item['created_by_uid'] ?? '').toString();

              if (sellerUid == user.uid) {
                products.add(
                  MapEntry(
                    entry.key.toString(),
                    Map<String, dynamic>.from(item),
                  ),
                );
              }
            }
          }

          if (products.isEmpty) {
            return _buildEmptyState();
          }

          return StreamBuilder<DatabaseEvent>(
            stream: FirebaseDatabase.instance
                .ref('orders')
                .onValue,
            builder: (context, orderSnapshot) {
              final completedProductIds =
              orderSnapshot.hasData
                  ? _getCompletedProductIds(
                orderSnapshot.data!.snapshot,
                user.uid,
              )
                  : <String>{};

              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  24,
                ),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          color: Colors.white,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your Products',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${products.length} listing'
                                    '${products.length == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  ...products.map((entry) {
                    return _buildProductCard(
                      entry.key,
                      entry.value,
                      hasCompletedOrder:
                      completedProductIds.contains(entry.key),
                    );
                  }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

// Separate dialog widget.
// The TextEditingController is disposed when this dialog is removed.
class _RelistReasonDialog extends StatefulWidget {
  const _RelistReasonDialog({super.key});

  @override
  State<_RelistReasonDialog> createState() =>
      _RelistReasonDialogState();
}

class _RelistReasonDialogState
    extends State<_RelistReasonDialog> {
  final TextEditingController _reasonController =
  TextEditingController();

  String? _errorMessage;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reasonController.text.trim();

    if (reason.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your reason.';
      });
      return;
    }

    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Request Re-list'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Please explain why you want to put this '
                'product back on the shelf.',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _reasonController,
            maxLines: 4,
            maxLength: 300,
            onChanged: (_) {
              if (_errorMessage != null) {
                setState(() {
                  _errorMessage = null;
                });
              }
            },
            decoration: InputDecoration(
              hintText: 'Enter your reason...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              errorText: _errorMessage,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4F46E5),
            foregroundColor: Colors.white,
          ),
          child: const Text('Submit Request'),
        ),
      ],
    );
  }
}
