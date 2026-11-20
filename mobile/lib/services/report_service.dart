import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class ReportService {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Submit Report
  Future<void> submitReport({
    required String productId,
    required String productName,
    required String sellerUid,
    required String reportType,
    required String reason,
    required String description,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login before submitting a report.');
    }

    if (user.uid == sellerUid) {
      throw Exception('You cannot report your own product.');
    }

    final reportRef = _database.child('reports').push();
    final reportId = reportRef.key;

    if (reportId == null) {
      throw Exception('Unable to create report.');
    }

    await reportRef.set({
      'report_id': reportId,
      'reporter_uid': user.uid,
      'reported_user_uid': sellerUid,
      'report_type': reportType,
      'product_id': productId,
      'product_name': productName,
      'reason': reason,
      'description': description.trim(),
      'status': 'Pending',
      'created_at': ServerValue.timestamp,
    });
  }

  // Submit Complaint
  Future<void> submitComplaint({
    required String orderId,
    required String productId,
    required String productName,
    required String buyerUid,
    required String sellerUid,
    required String complainantRole,
    required String reason,
    required String description,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login before submitting a complaint.');
    }

    if (user.uid != buyerUid && user.uid != sellerUid) {
      throw Exception('You are not part of this order.');
    }

    final respondentUid =
    user.uid == buyerUid ? sellerUid : buyerUid;

    final complaintRef = _database.child('complaints').push();
    final complaintId = complaintRef.key;

    if (complaintId == null) {
      throw Exception('Unable to create complaint.');
    }

    await complaintRef.set({
      'complaint_id': complaintId,
      'complainant_uid': user.uid,
      'complainant_role': complainantRole,
      'respondent_uid': respondentUid,
      'order_id': orderId,
      'product_id': productId,
      'product_name': productName,
      'buyer_uid': buyerUid,
      'seller_uid': sellerUid,
      'reason': reason,
      'description': description.trim(),
      'status': 'Pending',
      'created_at': ServerValue.timestamp,
    });
  }
}
