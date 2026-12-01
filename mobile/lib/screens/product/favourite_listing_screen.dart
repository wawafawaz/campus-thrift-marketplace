
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../product/product_details_screen.dart';

const Color favouritePrimary = Color(0xFF4F46E5);
const Color favouriteBackground = Color(0xFFF8F9FB);

class FavouriteListingScreen extends StatelessWidget {
  const FavouriteListingScreen({super.key});

  DatabaseReference get productsRef =>
      FirebaseDatabase.instance.ref('products');

  DatabaseReference favouritesRef(String uid) =>
      FirebaseDatabase.instance.ref('users/$uid/favourites');

  Future<void> removeFavourite(
      BuildContext context,
      String uid,
      String productKey,
      ) async {
    try {
      await favouritesRef(uid).child(productKey).remove();
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to remove favourite. Please try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // OPEN PRODUCT DETAILS
  void openProductDetails(
      BuildContext context,
      Map<String, dynamic> item,
      String productKey,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProductDetailsScreen(),
        settings: RouteSettings(
          arguments: {
            ...item,
            'id': productKey,
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: favouriteBackground,
        appBar: AppBar(
          title: const Text('My Favourites'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        body: const Center(
          child: Text('Please log in to view your favourites.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: favouriteBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0,
        title: const Text(
          'My Favourites',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Saved Items',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Keep your favourite preloved finds in one place.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: favouritesRef(user.uid).onValue,
              builder: (context, favouriteSnapshot) {
                if (favouriteSnapshot.hasError) {
                  return _message(
                    icon: Icons.error_outline,
                    title: 'Something went wrong',
                    subtitle: 'Unable to load your favourites.',
                  );
                }

                if (favouriteSnapshot.connectionState ==
                    ConnectionState.waiting &&
                    !favouriteSnapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: favouritePrimary,
                    ),
                  );
                }

                final favouriteData =
                    favouriteSnapshot.data?.snapshot.value;

                if (favouriteData == null ||
                    favouriteData is! Map ||
                    favouriteData.isEmpty) {
                  return _emptyState();
                }

                final favouriteKeys = favouriteData.entries
                    .where(
                      (entry) =>
                  entry.value == true ||
                      entry.value == 1 ||
                      entry.value == 'true' ||
                      entry.value is Map,
                )
                    .map((entry) => entry.key.toString())
                    .toSet();

                if (favouriteKeys.isEmpty) {
                  return _emptyState();
                }

                return StreamBuilder<DatabaseEvent>(
                  stream: productsRef.onValue,
                  builder: (context, productSnapshot) {
                    if (productSnapshot.hasError) {
                      return _message(
                        icon: Icons.error_outline,
                        title: 'Unable to load listings',
                        subtitle: 'Please try again later.',
                      );
                    }

                    if (!productSnapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: favouritePrimary,
                        ),
                      );
                    }

                    final productData =
                        productSnapshot.data!.snapshot.value;

                    if (productData is! Map) {
                      return _emptyState();
                    }

                    // SHOW ONLY APPROVED AND RESERVED PRODUCTS
                    final savedProducts = productData.entries
                        .where((entry) {
                      final productKey = entry.key.toString();

                      if (!favouriteKeys.contains(productKey)) {
                        return false;
                      }

                      if (entry.value is! Map) {
                        return false;
                      }

                      final item =
                      Map<String, dynamic>.from(
                        entry.value as Map,
                      );

                      final status =
                      (item['status'] ?? '')
                          .toString()
                          .toLowerCase()
                          .trim();

                      return status == 'approved' ||
                          status == 'reserved';
                    })
                        .toList();

                    if (savedProducts.isEmpty) {
                      return _emptyState();
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        24,
                      ),
                      itemCount: savedProducts.length,
                      itemBuilder: (context, index) {
                        final productKey =
                        savedProducts[index].key.toString();

                        final item =
                        Map<String, dynamic>.from(
                          savedProducts[index].value as Map,
                        );

                        final name =
                        (item['name'] ?? 'Unnamed Product')
                            .toString();

                        final price =
                        (item['price'] ?? '0').toString();

                        final imageUrl =
                        (item['imageUrl'] ??
                            item['image'] ??
                            '')
                            .toString();

                        final status =
                        (item['status'] ?? 'Available')
                            .toString();

                        final isReserved =
                            status.toLowerCase() == 'reserved';

                        return InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            openProductDetails(
                              context,
                              item,
                              productKey,
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.only(
                              bottom: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFEAECF0),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.025,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius:
                                  const BorderRadius.horizontal(
                                    left: Radius.circular(18),
                                  ),
                                  child: SizedBox(
                                    width: 118,
                                    height: 140,
                                    child: imageUrl.isNotEmpty
                                        ? Image.network(
                                      imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (
                                          context,
                                          error,
                                          stackTrace,
                                          ) =>
                                          _imagePlaceholder(),
                                    )
                                        : _imagePlaceholder(),
                                  ),
                                ),

                                Expanded(
                                  child: Padding(
                                    padding:
                                    const EdgeInsets.fromLTRB(
                                      12,
                                      12,
                                      8,
                                      12,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                name,
                                                maxLines: 2,
                                                overflow:
                                                TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight:
                                                  FontWeight.bold,
                                                  color:
                                                  Color(0xFF1F2937),
                                                ),
                                              ),
                                            ),

                                            // REMOVE FAVOURITE
                                            IconButton(
                                              tooltip:
                                              'Remove from favourites',
                                              visualDensity:
                                              VisualDensity.compact,
                                              padding: EdgeInsets.zero,
                                              constraints:
                                              const BoxConstraints(
                                                minWidth: 32,
                                                minHeight: 32,
                                              ),
                                              onPressed: () =>
                                                  removeFavourite(
                                                    context,
                                                    user.uid,
                                                    productKey,
                                                  ),
                                              icon: const Icon(
                                                Icons.favorite,
                                                color: Colors.redAccent,
                                                size: 22,
                                              ),
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 5),

                                        Text(
                                          'RM $price',
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                            color: favouritePrimary,
                                          ),
                                        ),

                                        const SizedBox(height: 9),

                                        Container(
                                          padding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isReserved
                                                ? Colors.orange.shade50
                                                : Colors.green.shade50,
                                            borderRadius:
                                            BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            status,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight:
                                              FontWeight.w600,
                                              color: isReserved
                                                  ? Colors.orange.shade700
                                                  : Colors.green.shade700,
                                            ),
                                          ),
                                        ),

                                        if ((item['category'] ?? '')
                                            .toString()
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            item['category'].toString(),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color:
                                              Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: const Color(0xFFEEF0FF),
      child: const Center(
        child: Icon(
          Icons.image_outlined,
          size: 36,
          color: favouritePrimary,
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFEEF0FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_border,
                size: 55,
                color: favouritePrimary,
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'No Favourites Yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),

            const SizedBox(height: 9),

            Text(
              'Tap the heart on any listing you like, '
                  'and it will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _message({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 52,
              color: Colors.grey.shade400,
            ),

            const SizedBox(height: 14),

            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
