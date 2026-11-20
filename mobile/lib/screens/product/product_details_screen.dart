
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../product/checkout_screen.dart';
import '../profile/chat_screen.dart';
import '../../services/chat_service.dart';
import '../report/report_screen.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key});

  @override
  State<ProductDetailsScreen> createState() =>
      _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  final DatabaseReference userRef =
  FirebaseDatabase.instance.ref('users');

  // ❤️ ADD OR REMOVE FAVOURITE
  Future<void> toggleFavourite(Map item) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final productId = item['id']?.toString();

    if (uid == null || productId == null || productId.isEmpty) {
      _showMessage('Unable to identify user or product.');
      return;
    }

    if (item['created_by_uid'] == uid) {
      _showMessage('You cannot favourite your own product.');
      return;
    }

    try {
      final favouriteRef = FirebaseDatabase.instance
          .ref('users/$uid/favourites/$productId');

      final snapshot = await favouriteRef.get();

      if (snapshot.exists) {
        await favouriteRef.remove();

        if (!mounted) return;
        _showMessage('Removed from favourites.');
      } else {
        await favouriteRef.set(true);

        if (!mounted) return;
        _showMessage('Added to favourites.');
      }
    } catch (e) {
      if (!mounted) return;
      _showMessage('Favourite error: $e');
    }
  }

  // 🛒 ADD TO CART
  Future<void> addToCart(Map item) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final productId = item['id']?.toString();

    if (uid == null || productId == null || productId.isEmpty) {
      _showMessage('Unable to identify user or product.');
      return;
    }

    if (item['created_by_uid'] == uid) {
      _showMessage('You cannot add your own product to cart.');
      return;
    }

    try {
      // Check the latest product information
      final productRef =
      FirebaseDatabase.instance.ref('products/$productId');

      final productSnapshot = await productRef.get();

      if (!productSnapshot.exists) {
        if (!mounted) return;
        _showMessage('This product is no longer available.');
        return;
      }

      final product = Map<String, dynamic>.from(
        productSnapshot.value as Map,
      );

      if (product['status'] != 'Approved') {
        if (!mounted) return;
        _showMessage('This product is no longer available.');
        return;
      }

      final cartRef = FirebaseDatabase.instance
          .ref('users/$uid/cart/$productId');

      final cartSnapshot = await cartRef.get();

      if (cartSnapshot.exists) {
        if (!mounted) return;
        _showMessage('This item is already in your cart.');
        return;
      }

      await cartRef.set({
        'product_id': productId,
        'added_at': ServerValue.timestamp,
      });

      if (!mounted) return;
      _showMessage('Added to cart successfully!');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Cart error: $e');
    }
  }

  // ⚡ BUY NOW — CHECKOUT WILL BE CONNECTED LATER
  Future<void> buyNow(Map item) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final productId = item['id']?.toString();

    if (uid == null) {
      _showMessage('Please log in to continue.');
      return;
    }

    if (productId == null || productId.isEmpty) {
      _showMessage('Unable to identify product.');
      return;
    }

    if (item['created_by_uid']?.toString() == uid) {
      _showMessage('You cannot buy your own product.');
      return;
    }

    try {
      final snapshot =
      await FirebaseDatabase.instance.ref('products/$productId').get();

      if (!snapshot.exists || snapshot.value == null) {
        _showMessage('This product is no longer available.');
        return;
      }

      final latestProduct = Map<String, dynamic>.from(
        snapshot.value as Map,
      );

      if (latestProduct['status'] != 'Approved') {
        _showMessage('This product is no longer available.');
        return;
      }

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CheckoutScreen(productId: productId),
        ),
      );
    } catch (e) {
      _showMessage('Unable to open checkout: $e');
    }
  }

  // 💬 CHAT WITH SELLER
  Future<void> openChatWithSeller(Map item) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    final sellerUid = item['created_by_uid']?.toString();
    final productId = item['id']?.toString();
    final productName = item['name']?.toString() ?? 'Product';

    if (currentUser == null) {
      _showMessage('Please log in to chat with the seller.');
      return;
    }

    if (sellerUid == null || sellerUid.isEmpty) {
      _showMessage('Seller information is unavailable.');
      return;
    }

    if (sellerUid == currentUser.uid) {
      _showMessage('You cannot chat with yourself.');
      return;
    }

    if (productId == null || productId.isEmpty) {
      _showMessage('Unable to identify this product.');
      return;
    }

    try {
      final chatId = await ChatService().getOrCreateChat(
        otherUserUid: sellerUid,
        productId: productId,
        productName: productName,
      );

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            chatId: chatId,
            productName: productName,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage('Unable to open chat: $e');
    }
  }

  // 💬 DISPLAY MESSAGE
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final item = ModalRoute.of(context)!.settings.arguments as Map;
    final sellerUid = item['created_by_uid']?.toString();
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final productId = item['id']?.toString();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),

      appBar: AppBar(
        title: const Text('Product Details'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🖼 PRODUCT IMAGE
            if (item['image'] != null &&
                item['image'].toString().isNotEmpty)
              Image.network(
                item['image'].toString(),
                height: 300,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 300,
                    width: double.infinity,
                    color: Colors.grey[200],
                    child: const Icon(
                      Icons.broken_image_outlined,
                      size: 60,
                    ),
                  );
                },
              )
            else
              Container(
                height: 300,
                width: double.infinity,
                color: Colors.grey[200],
                child: const Icon(Icons.image, size: 60),
              ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 💰 PRICE + ❤️ FAVOURITE
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'RM ${item['price'] ?? '0'}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6C63FF),
                          ),
                        ),
                      ),

                      if (productId != null && currentUid != null)
                        StreamBuilder<DatabaseEvent>(
                          stream: FirebaseDatabase.instance
                              .ref(
                            'users/$currentUid/favourites/$productId',
                          )
                              .onValue,
                          builder: (context, snapshot) {
                            final isFavourite =
                                snapshot.data?.snapshot.value == true;

                            return IconButton(
                              tooltip: isFavourite
                                  ? 'Remove from favourites'
                                  : 'Add to favourites',
                              onPressed: () => toggleFavourite(item),
                              icon: Icon(
                                isFavourite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: Colors.pink,
                                size: 30,
                              ),
                            );
                          },
                        )
                      else
                        IconButton(
                          onPressed: () => toggleFavourite(item),
                          icon: const Icon(
                            Icons.favorite_border,
                            color: Colors.pink,
                            size: 30,
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // 🏷 PRODUCT NAME
                  Text(
                    item['name']?.toString() ?? '',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 📌 PRODUCT INFORMATION
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Category: ${item['category'] ?? ''}',
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Condition: ${item['condition'] ?? ''}',
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Status: ${item['status'] ?? ''}',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 👤 SELLER INFORMATION
                  const Text(
                    'Seller',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  if (sellerUid != null)
                    StreamBuilder<DatabaseEvent>(
                      stream: userRef.child(sellerUid).onValue,
                      builder: (context, snapshot) {
                        if (!snapshot.hasData ||
                            snapshot.data!.snapshot.value == null) {
                          return const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('Loading seller...'),
                          );
                        }

                        final seller = Map<String, dynamic>.from(
                          snapshot.data!.snapshot.value as Map,
                        );

                        final photo = seller['photo']?.toString() ?? '';

                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 25,
                                backgroundImage: photo.isNotEmpty
                                    ? NetworkImage(photo)
                                    : null,
                                child: photo.isEmpty
                                    ? const Icon(Icons.person)
                                    : null,
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      seller['name']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '@${seller['username'] ?? ''}',
                                      style: const TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    )
                  else
                    const Text('Seller information not available'),

                  const SizedBox(height: 20),

                  const SizedBox(height: 12),

                  if (sellerUid != null &&
                      sellerUid.isNotEmpty &&
                      currentUid != null &&
                      sellerUid != currentUid)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => openChatWithSeller(item),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Chat with Seller'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF4F46E5),
                          side: const BorderSide(
                            color: Color(0xFF4F46E5),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (sellerUid != null &&
                      sellerUid.isNotEmpty &&
                      currentUid != null &&
                      currentUid != sellerUid &&
                      productId != null &&
                      productId.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ReportScreen(
                                productId: productId,
                                productName: item['name']?.toString() ?? 'Product',
                                sellerUid: sellerUid,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.flag_outlined),
                        label: const Text('Report Product / Seller'),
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

                  const SizedBox(height: 20),

                  // 📝 DESCRIPTION
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    item['description']?.toString() ?? '',
                    style: const TextStyle(fontSize: 14),
                  ),

                  const SizedBox(height: 30),

                  // 🛒 ADD TO CART + ⚡ BUY NOW
                  if (item['status'] != 'Sold') ...[
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => addToCart(item),
                            icon: const Icon(Icons.shopping_cart),
                            label: const Text('Add to Cart'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                              const Color(0xFF6C63FF),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => buyNow(item),
                            icon: const Icon(Icons.bolt),
                            label: const Text('Buy Now'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                              const Color(0xFF287A55),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.red[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'SOLD OUT',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
