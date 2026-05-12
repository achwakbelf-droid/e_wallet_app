import 'package:flutter/material.dart';

class TransactionDetailsPage extends StatelessWidget {
  final Map<String, dynamic> data;

  const TransactionDetailsPage({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final amount = data['amount'] ?? 0;
    final sender = data['senderWalletId'] ?? '';
    final receiver = data['receiverWalletId'] ?? '';
    final type = data['type'] ?? '';
    final timestamp = data['createdAt'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Details'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Text(
                    'Amount',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '$amount DA',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            ListTile(
              leading: const Icon(Icons.arrow_upward),
              title: const Text('Type'),
              subtitle: Text(type),
            ),

            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Sender'),
              subtitle: Text(sender),
            ),

            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Receiver'),
              subtitle: Text(receiver),
            ),

            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Date'),
              subtitle: Text(
                timestamp != null
                    ? timestamp.toDate().toString()
                    : 'No date',
              ),
            ),
          ],
        ),
      ),
    );
  }
} 