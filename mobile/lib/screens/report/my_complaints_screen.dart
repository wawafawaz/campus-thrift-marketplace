
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import 'report_complaint_details_screen.dart';

class MyComplaintsScreen extends StatelessWidget {
  const MyComplaintsScreen({super.key});

  static const Color primaryColor = Color(0xFF4F46E5);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in first.')),
      );
    }

    final query = FirebaseDatabase.instance
        .ref('complaints')
        .orderByChild('complainant_uid')
        .equalTo(user.uid);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text(
          'My Complaints',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202124),
        elevation: 0,
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: query.onValue,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load complaints.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          final raw = snapshot.data?.snapshot.value;

          if (raw == null || raw is! Map) {
            return _emptyState();
          }

          final complaints = raw.entries.map((entry) {
            final data = Map<String, dynamic>.from(entry.value as Map);
            data['record_id'] = entry.key.toString();
            return data;
          }).toList();

          complaints.sort((a, b) {
            final aDate = int.tryParse(a['created_at']?.toString() ?? '') ?? 0;
            final bDate = int.tryParse(b['created_at']?.toString() ?? '') ?? 0;
            return bDate.compareTo(aDate);
          });

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: complaints.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final complaint = complaints[index];

              return _complaintCard(context, complaint);
            },
          );
        },
      ),
    );
  }

  Widget _complaintCard(
      BuildContext context,
      Map<String, dynamic> complaint,
      ) {
    final productName =
        complaint['product_name']?.toString() ?? 'Unknown product';
    final reason = complaint['reason']?.toString() ?? 'No reason provided';
    final orderId = complaint['order_id']?.toString() ?? '';
    final status = complaint['status']?.toString() ?? 'Pending';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEF4)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.support_agent_outlined,
            color: primaryColor,
          ),
        ),
        title: Text(
          productName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Order: $orderId'),
              const SizedBox(height: 3),
              Text(reason),
              const SizedBox(height: 7),
              _statusBadge(status),
            ],
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 15,
          color: Colors.grey,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ReportComplaintDetailsScreen(
                title: 'Complaint Details',
                data: complaint,
                isComplaint: true,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _statusBadge(String status) {
    final normalized = status.toLowerCase();

    Color color = Colors.orange;

    if (normalized == 'resolved') {
      color = Colors.green;
    } else if (normalized == 'rejected') {
      color = Colors.red;
    } else if (normalized == 'under review') {
      color = Colors.blue;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _emptyState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.support_agent_outlined,
            size: 55,
            color: Colors.grey,
          ),
          SizedBox(height: 12),
          Text(
            'No complaints yet',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 5),
          Text(
            'Complaints you submit will appear here.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
