import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminTransactionsPage extends StatelessWidget {
  const AdminTransactionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Transactions'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('transactions')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Text('No transactions found'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;

              final amount = (data['amount'] ?? 0).toDouble();
              final type = data['type'] ?? '';
              final sender = data['senderWalletId'] ?? '';
              final receiver = data['receiverWalletId'] ?? '';

              IconData icon;
              Color color;
              String title;

              switch (type) {
                case 'send':
                  icon = Icons.arrow_upward;
                  color = Colors.red;
                  title = 'Money Transfer';
                  break;
                case 'recharge':
                  icon = Icons.phone_android;
                  color = Colors.orange;
                  title = 'Mobile Recharge';
                  break;
                case 'bus_payment':
                  icon = Icons.directions_bus;
                  color = Colors.blue;
                  title = 'Bus Payment';
                  break;
                case 'merchant_payment':
                  icon = Icons.store;
                  color = Colors.purple;
                  title = 'Merchant Payment';
                  break;
                default:
                  icon = Icons.swap_horiz;
                  color = Colors.grey;
                  title = 'Transaction';
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withOpacity(0.12),
                    child: Icon(icon, color: color),
                  ),
                  title: Text(title),
                  subtitle: Text(
                    'From: $sender\nTo: $receiver\nType: $type',
                  ),
                  trailing: Text(
                    '${amount.toStringAsFixed(2)} DA',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
} 