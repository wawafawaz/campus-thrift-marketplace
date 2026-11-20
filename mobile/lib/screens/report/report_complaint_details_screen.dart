
import 'package:flutter/material.dart';

class ReportComplaintDetailsScreen extends StatelessWidget {
  final String title;
  final Map<String, dynamic> data;
  final bool isComplaint;

  const ReportComplaintDetailsScreen({
    super.key,
    required this.title,
    required this.data,
    required this.isComplaint,
  });

  static const Color primaryColor = Color(0xFF4F46E5);

  String _value(String key, [String fallback = 'Not provided']) {
    final value = data[key]?.toString().trim() ?? '';
    return value.isEmpty ? fallback : value;
  }

  String _formatDate() {
    final raw = data['created_at'];

    if (raw == null) return 'Not available';

    final timestamp = int.tryParse(raw.toString());

    if (timestamp == null) return raw.toString();

    final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year, $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final status = _value('status', 'Pending');

    final response = _value(
      'admin_response',
      _value(
        'admin_comment',
        _value('response', 'No response yet'),
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202124),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _statusCard(status),

            const SizedBox(height: 20),

            _sectionCard(
              title: 'Submission Information',
              children: [
                _infoRow(
                  'Product',
                  _value('product_name', 'Unknown product'),
                ),
                if (isComplaint)
                  _infoRow('Order ID', _value('order_id')),
                if (!isComplaint)
                  _infoRow('Report Type', _value('report_type')),
                _infoRow('Reason', _value('reason')),
                _infoRow('Submitted On', _formatDate()),
              ],
            ),

            const SizedBox(height: 16),

            _sectionCard(
              title: 'Description',
              children: [
                Text(
                  _value('description'),
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Color(0xFF444444),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            _sectionCard(
              title: 'Admin Response',
              children: [
                Text(
                  response,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: response == 'No response yet'
                        ? Colors.grey
                        : const Color(0xFF444444),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCard(String status) {
    final normalized = status.toLowerCase();

    Color color = Colors.orange;
    IconData icon = Icons.hourglass_top_rounded;

    if (normalized == 'resolved') {
      color = Colors.green;
      icon = Icons.check_circle_outline;
    } else if (normalized == 'rejected') {
      color = Colors.red;
      icon = Icons.cancel_outlined;
    } else if (normalized == 'under review') {
      color = Colors.blue;
      icon = Icons.manage_search_outlined;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEEEEF4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Current Status',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEEEEF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
