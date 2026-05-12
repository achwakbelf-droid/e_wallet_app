import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'scan_qr_page.dart';

class SendPage extends StatefulWidget {
  const SendPage({super.key});

  @override
  State<SendPage> createState() => _SendPageState();
}

class _SendPageState extends State<SendPage> {
  final TextEditingController receiverIdController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  Future<void> openScanner() async {
    final scannedCode = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ScanQrPage(),
      ),
    );

    if (scannedCode != null && scannedCode is String && scannedCode.isNotEmpty) {
      setState(() {
        receiverIdController.text = scannedCode;
      });
    }
  }

  Future<void> sendMoney() async {
    final receiverId = receiverIdController.text.trim();
    final amountText = amountController.text.trim();

    if (receiverId.isEmpty || amountText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount')),
      );
      return;
    }

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No logged in user')),
        );
        return;
      }

      final senderRef =
          FirebaseFirestore.instance.collection('users').doc(currentUser.uid);

      final senderDoc = await senderRef.get();

      if (!senderDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sender account not found')),
        );
        return;
      }

      final senderData = senderDoc.data()!;
      final senderBalance = (senderData['balance'] ?? 0).toDouble();
      final senderWalletId = senderData['walletId'] ?? '';

      if (receiverId == senderWalletId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You cannot send money to yourself')),
        );
        return;
      }

      if (senderBalance < amount) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Insufficient balance')),
        );
        return;
      }

      final receiverQuery = await FirebaseFirestore.instance
          .collection('users')
          .where('walletId', isEqualTo: receiverId)
          .limit(1)
          .get();

      if (receiverQuery.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not found')),
        );
        return;
      }

      final receiverDoc = receiverQuery.docs.first;
      final receiverRef = receiverDoc.reference;
      final receiverData = receiverDoc.data();
      final receiverBalance = (receiverData['balance'] ?? 0).toDouble();

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        transaction.update(senderRef, {
          'balance': senderBalance - amount,
        });

        transaction.update(receiverRef, {
          'balance': receiverBalance + amount,
        });

        final transactionRef =
            FirebaseFirestore.instance.collection('transactions').doc();

        transaction.set(transactionRef, {
          'senderUid': currentUser.uid,
          'senderWalletId': senderWalletId,
          'receiverUid': receiverDoc.id,
          'receiverWalletId': receiverId,
          'amount': amount,
          'type': 'send',
          'createdAt': FieldValue.serverTimestamp(),
        });

        final notificationRef =
            FirebaseFirestore.instance.collection('notifications').doc();

        transaction.set(notificationRef, {
          'receiverUid': receiverDoc.id,
          'title': 'Money Received',
          'message': 'You received $amount DA from $senderWalletId',
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Money sent successfully')),
      );

      receiverIdController.clear();
      amountController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  void dispose() {
    receiverIdController.dispose();
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Money'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: receiverIdController,
              decoration: InputDecoration(
                labelText: 'Receiver Wallet ID',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                suffixIcon: IconButton(
                  onPressed: openScanner,
                  icon: const Icon(Icons.qr_code_scanner),
                ),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: sendMoney,
                child: const Text('Send'),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 