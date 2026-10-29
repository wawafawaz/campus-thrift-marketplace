
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class ProductService {
  final DatabaseReference ref =
  FirebaseDatabase.instance.ref('products');

  Future<void> addProduct({
    required String name,
    required String price,
    required String category,
    required String condition,
    required String description,
    required String imageUrl,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final id = ref.push().key!;

    await ref.child(id).set({
      'id': id,
      'name': name,
      'price': price,
      'category': category,
      'condition': condition,
      'description': description,
      'image': imageUrl,
      'created_by_uid': user.uid,
      'created_by_email': user.email,
      'created_at': DateTime.now().toString(),
      'status': 'Pending',
    });
  }

  DatabaseReference getProducts() => ref;

  Future<void> deleteProduct(String id) async {
    await ref.child(id).remove();
  }

  Future<void> updateProduct({
    required String id,
    required String name,
    required String price,
    required String category,
    required String condition,
    required String description,
  }) async {
    await ref.child(id).update({
      'name': name,
      'price': price,
      'category': category,
      'condition': condition,
      'description': description,
    });
  }

  /// Mark a product as Sold.
  ///
  /// A Reserved product can only become Sold when an order for that
  /// product is Completed and belongs to the currently logged-in seller.
  Future<void> markAsSold(String id) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final productRef = ref.child(id);

    // Verify product ownership and current status first.
    final productSnapshot = await productRef.get();

    if (!productSnapshot.exists || productSnapshot.value is! Map) {
      throw Exception('Product not found.');
    }

    final product = Map<dynamic, dynamic>.from(
      productSnapshot.value as Map,
    );

    if (product['created_by_uid']?.toString() != user.uid) {
      throw Exception('You can only update your own listing.');
    }

    final currentStatus =
    (product['status'] ?? '').toString().toLowerCase();

    if (currentStatus == 'sold') {
      throw Exception('This product is already sold.');
    }

    // Approved/Available/Active listings can be manually marked Sold.
    final isAvailable = [
      'approved',
      'available',
      'active',
    ].contains(currentStatus);

    // Reserved listings require a completed order belonging to this seller.
    if (currentStatus == 'reserved') {
      final ordersSnapshot =
      await FirebaseDatabase.instance.ref('orders').get();

      bool hasCompletedOrder = false;

      if (ordersSnapshot.exists && ordersSnapshot.value is Map) {
        final orders = Map<dynamic, dynamic>.from(
          ordersSnapshot.value as Map,
        );

        for (final entry in orders.entries) {
          final value = entry.value;

          if (value is! Map) continue;

          final order = Map<dynamic, dynamic>.from(value);

          final orderProductId =
          (order['product_id'] ?? '').toString();

          final sellerUid =
          (order['seller_uid'] ?? '').toString();

          final orderStatus =
          (order['status'] ?? '').toString().toLowerCase();

          if (orderProductId == id &&
              sellerUid == user.uid &&
              orderStatus == 'completed') {
            hasCompletedOrder = true;
            break;
          }
        }
      }

      if (!hasCompletedOrder) {
        throw Exception(
          'You can only mark this reserved product as Sold '
              'after its order is Completed.',
        );
      }
    } else if (!isAvailable) {
      throw Exception(
        'This product cannot be marked as Sold in its current status.',
      );
    }

    // Recheck ownership and status before updating the product.
    final result = await productRef.runTransaction((currentData) {
      if (currentData == null || currentData is! Map) {
        return Transaction.abort();
      }

      final latestProduct =
      Map<dynamic, dynamic>.from(currentData);

      if (latestProduct['created_by_uid']?.toString() != user.uid) {
        return Transaction.abort();
      }

      final latestStatus =
      (latestProduct['status'] ?? '').toString().toLowerCase();

      if (latestStatus == 'sold') {
        return Transaction.abort();
      }

      // Do not let the product become Sold if its status changed
      // while the operation was running.
      if (latestStatus != currentStatus) {
        return Transaction.abort();
      }

      latestProduct['status'] = 'Sold';

      return Transaction.success(latestProduct);
    });

    if (!result.committed) {
      throw Exception(
        'Unable to mark as Sold. Please refresh and try again.',
      );
    }
  }

  Future<void> updateStatus({
    required String id,
    required String status,
  }) async {
    await ref.child(id).update({
      'status': status,
    });
  }
}
