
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

  // Mark a product as Sold.
  // Manual Sold products can request to be listed again.
  // Products sold through completed orders cannot be relisted.
  Future<void> markAsSold(String id) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final productRef = ref.child(id);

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

    final isAvailable = [
      'approved',
      'available',
      'active',
    ].contains(currentStatus);

    var soldSource = 'manual';

    // Reserved products require a completed order.
    if (currentStatus == 'reserved') {
      final ordersSnapshot =
      await FirebaseDatabase.instance.ref('orders').get();

      bool hasCompletedOrder = false;

      if (ordersSnapshot.exists && ordersSnapshot.value is Map) {
        final orders = Map<dynamic, dynamic>.from(
          ordersSnapshot.value as Map,
        );

        for (final entry in orders.entries) {
          if (entry.value is! Map) continue;

          final order = Map<dynamic, dynamic>.from(entry.value as Map);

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

      soldSource = 'order';
    } else if (!isAvailable) {
      throw Exception(
        'This product cannot be marked as Sold in its current status.',
      );
    }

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

      if (latestStatus == 'sold' || latestStatus != currentStatus) {
        return Transaction.abort();
      }

      latestProduct['status'] = 'Sold';
      latestProduct['sold_source'] = soldSource;
      latestProduct['sold_at'] = ServerValue.timestamp;
      latestProduct['sold_by_uid'] = user.uid;

      return Transaction.success(latestProduct);
    });

    if (!result.committed) {
      throw Exception(
        'Unable to mark as Sold. Please refresh and try again.',
      );
    }
  }

  // Seller requests to put a manually marked Sold product
  // back on the shelf. Admin approval is required.
  Future<void> requestRelist({
    required String id,
    required String reason,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please log in first.');
    }

    final cleanReason = reason.trim();

    if (cleanReason.isEmpty) {
      throw Exception('Please provide a reason.');
    }

    final productRef = ref.child(id);

    final productSnapshot = await productRef.get();

    if (!productSnapshot.exists || productSnapshot.value is! Map) {
      throw Exception('Product not found.');
    }

    final product = Map<dynamic, dynamic>.from(
      productSnapshot.value as Map,
    );

    if (product['created_by_uid']?.toString() != user.uid) {
      throw Exception('You can only request your own listing.');
    }

    if ((product['status'] ?? '').toString().toLowerCase() != 'sold') {
      throw Exception('Only Sold products can be submitted.');
    }

    if ((product['sold_source'] ?? '').toString().toLowerCase() ==
        'order') {
      throw Exception(
        'This product was sold through a completed order '
            'and cannot be relisted.',
      );
    }

    // Additional check against completed order history.
    final ordersSnapshot =
    await FirebaseDatabase.instance.ref('orders').get();

    if (ordersSnapshot.exists && ordersSnapshot.value is Map) {
      final orders = Map<dynamic, dynamic>.from(
        ordersSnapshot.value as Map,
      );

      for (final entry in orders.entries) {
        if (entry.value is! Map) continue;

        final order = Map<dynamic, dynamic>.from(entry.value as Map);

        final orderProductId =
        (order['product_id'] ?? '').toString();

        final sellerUid =
        (order['seller_uid'] ?? '').toString();

        final orderStatus =
        (order['status'] ?? '').toString().toLowerCase();

        if (orderProductId == id &&
            sellerUid == user.uid &&
            orderStatus == 'completed') {
          throw Exception(
            'This product already has a completed order '
                'and cannot be relisted.',
          );
        }
      }
    }

    // Submit request using a transaction.
    final result = await productRef.runTransaction((currentData) {
      if (currentData == null || currentData is! Map) {
        return Transaction.abort();
      }

      final latestProduct =
      Map<dynamic, dynamic>.from(currentData);

      if (latestProduct['created_by_uid']?.toString() != user.uid) {
        return Transaction.abort();
      }

      if ((latestProduct['status'] ?? '').toString().toLowerCase() !=
          'sold') {
        return Transaction.abort();
      }

      if ((latestProduct['sold_source'] ?? '').toString().toLowerCase() ==
          'order') {
        return Transaction.abort();
      }

      final existingRequest = latestProduct['relist_request'];

      if (existingRequest is Map &&
          (existingRequest['status'] ?? '')
              .toString()
              .toLowerCase() ==
              'pending') {
        return Transaction.abort();
      }

      latestProduct['relist_request'] = {
        'status': 'Pending',
        'reason': cleanReason,
        'requested_by_uid': user.uid,
        'requested_at': ServerValue.timestamp,
        'reviewed_at': null,
        'reviewed_by': null,
        'admin_reason': '',
      };

      return Transaction.success(latestProduct);
    });

    if (!result.committed) {
      throw Exception(
        'Unable to submit request. Please refresh and try again.',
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
