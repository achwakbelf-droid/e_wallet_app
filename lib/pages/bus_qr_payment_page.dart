import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'success_page.dart';

class BusQrPaymentPage extends StatefulWidget {
  const BusQrPaymentPage({super.key});

  @override
  State<BusQrPaymentPage> createState() => _BusQrPaymentPageState();
}

class _BusQrPaymentPageState extends State<BusQrPaymentPage> {
  bool isProcessing = false;

  Future<void> handleBusPayment(String scannedCode) async {
    if (isProcessing) return;
    isProcessing = true;

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) return;

      final busId = scannedCode.trim();

      // 🔎 البحث عن الحافلة
      final busQuery = await FirebaseFirestore.instance
          .collection('buses')
          .where('busId', isEqualTo: busId)
          .limit(1)
          .get();

      if (busQuery.docs.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bus not found')),
        );
        return;
      }

      final busData = busQuery.docs.first.data();

      final driverName = busData['driverName'] ?? 'Unknown';
      final price = (busData['price'] ?? 0).toDouble();

      // 👤 user
      final userRef =
          FirebaseFirestore.instance.collection('users').doc(currentUser.uid);

      final userDoc = await userRef.get();
      final userData = userDoc.data()!;

      final balance = (userData['balance'] ?? 0).toDouble();
      final walletId = userData['walletId'];

      if (balance < price) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Insufficient balance')),
        );
        return;
      }

      // 🔔 confirm
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm Bus Payment'),
          content: Text(
            'Bus: $busId\nDriver: $driverName\nPrice: ${price.toStringAsFixed(2)} DA',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );

      if (confirm != true) return;

      // 💸 transaction
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        transaction.update(userRef, {
          'balance': balance - price,
        });

        final txRef =
            FirebaseFirestore.instance.collection('transactions').doc();

        transaction.set(txRef, {
          'senderUid': currentUser.uid,
          'senderWalletId': walletId,
          'receiverUid': 'BUS_SERVICE',
          'receiverWalletId': busId,
          'amount': price,
          'type': 'bus_payment',
          'driverName': driverName,
          'createdAt': FieldValue.serverTimestamp(),
        });

        final notifRef =
            FirebaseFirestore.instance.collection('notifications').doc();

        transaction.set(notifRef, {
          'receiverUid': currentUser.uid,
          'title': 'Bus Payment Successful',
          'message':
              'You paid ${price.toStringAsFixed(2)} DA to driver $driverName',
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      });

      if (!mounted) return;

      // ✅ SUCCESS PAGE
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => SuccessPage(
            title: 'Payment Successful',
            message: 'Bus payment completed successfully',
            amount: price.toStringAsFixed(2),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      isProcessing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bus QR Payment'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              final barcode = capture.barcodes.first;
              final code = barcode.rawValue;

              if (code != null && code.isNotEmpty) {
                handleBusPayment(code);
              }
            },
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.black.withOpacity(0.55),
              child: const Text(
                'Scan Bus QR Code\nExample: BUS101',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 