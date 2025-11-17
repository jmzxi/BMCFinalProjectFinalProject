import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; 

const List<String> _orderStatuses = [
  'Pending',
  'Processing',
  'Shipped',
  'Delivered',
  'Cancelled'
];

class AdminOrderScreen extends StatefulWidget {
  const AdminOrderScreen({super.key});

  @override
  State<AdminOrderScreen> createState() => _AdminOrderScreenState();
}

class _AdminOrderScreenState extends State<AdminOrderScreen> {
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- From Module 17: Updated function to trigger notification ---
  Future<void> _updateOrderStatus(
      String orderId, String newStatus, String userId) async {
    try {
      // 1. Update the order
      await _firestore.collection('orders').doc(orderId).update({
        'status': newStatus,
      });

      // 2. --- ADD THIS NEW LOGIC (M17) ---
      //    Create a new notification document
      await _firestore.collection('notifications').add({
        'userId': userId, // The user this notification is for
        'title': 'Order Status Updated',
        'body': 'Your order ($orderId) has been updated to "$newStatus".',
        'orderId': orderId,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false, // Mark it as unread
      });
      // --- END OF NEW LOGIC ---

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order $orderId status updated to $newStatus'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update status: $e')),
        );
      }
    }
  }

  // --- From Module 17: Updated function to pass userId ---
  void _showStatusDialog(String orderId, String currentStatus, String userId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Order Status'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: _orderStatuses
                .map(
                  (status) => ListTile(
                    title: Text(
                      status,
                      style: TextStyle(
                        fontWeight: status == currentStatus
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: status == currentStatus ? Theme.of(context).primaryColor : null,
                      ),
                    ),
                    onTap: () {
                      // PASS userId to our update function (M17)
                      _updateOrderStatus(orderId, status, userId);
                      Navigator.of(ctx).pop(); // Close the dialog
                    },
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Pending':
        return Colors.orange;
      case 'Processing':
        return Colors.blue;
      case 'Shipped':
        return Theme.of(context).colorScheme.primary;
      case 'Delivered':
        return Colors.green;
      case 'Cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Orders'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No orders have been placed yet.'));
          }

          final orders = snapshot.data!.docs;

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final orderDoc = orders[index];
              final orderData = orderDoc.data() as Map<String, dynamic>;
              
              final String orderId = orderDoc.id;
              final String userId = orderData['userId']; // Get userId (M1S17)
              final String currentStatus = orderData['status'] ?? 'Unknown';
              final Timestamp timestamp = orderData['createdAt'] as Timestamp;
              final formattedDate =
                  DateFormat('MM/dd/yyyy').format(timestamp.toDate());
              
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: ListTile(
                  title: Text('Order ID: ${orderId.substring(0, 6)}...'),
                  subtitle: Text('User: ${userId.substring(0, 6)}...\nDate: $formattedDate'),
                  isThreeLine: true,
                  trailing: Chip(
                    label: Text(
                      currentStatus,
                      style: const TextStyle(color: Colors.white),
                    ),
                    backgroundColor: _getStatusColor(currentStatus),
                  ),
                  onTap: () {
                    // PASS userId to our dialog (M17)
                    _showStatusDialog(orderId, currentStatus, userId);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}