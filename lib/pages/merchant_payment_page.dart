import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class MerchantPaymentPage extends StatefulWidget {
  const MerchantPaymentPage({super.key});

  @override
  State<MerchantPaymentPage> createState() => _MerchantPaymentPageState();
}

class _MerchantPaymentPageState extends State<MerchantPaymentPage> {
  bool isProcessing = false;

  Future<void> handlePayment(String scannedCode) async {
    if (isProcessing) return;
    isProcessing = true;

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      String merchantId = scannedCode.trim();
      double? qrAmount;

      // مثال QR: SHOP001|250
      if (scannedCode.contains('|')) {
        final parts = scannedCode.split('|');
        if (parts.length >= 2) {
          merchantId = parts[0].trim();
          qrAmount = double.tryParse(parts[1].trim());
        }
      }

      final merchantQuery = await FirebaseFirestore.instance
          .collection('merchants')
          .where('merchantId', isEqualTo: merchantId)
          .limit(1)
          .get();

      if (merchantQuery.docs.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Merchant not found')),
        );
        return;
      }

      final merchantDoc = merchantQuery.docs.first;
      final merchantData = merchantDoc.data();

      final merchantName = merchantData['merchantName'] ?? 'Unknown Merchant';
      final firestoreAmount = (merchantData['amount'] ?? 0).toDouble();
      final amount =
          (qrAmount != null && qrAmount > 0) ? qrAmount : firestoreAmount;

      if (amount <= 0) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid payment amount')),
        );
        return;
      }

      final userRef =
          FirebaseFirestore.instance.collection('users').doc(currentUser.uid);

      final userDoc = await userRef.get();

      if (!userDoc.exists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User account not found')),
        );
        return;
      }

      final userData = userDoc.data()!;
      final balance = (userData['balance'] ?? 0).toDouble();
      final walletId = userData['walletId'] ?? '';

      if (balance < amount) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Insufficient balance')),
        );
        return;
      }

      if (!mounted) return;

      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm Payment'),
          content: Text(
            'Merchant: $merchantName\nAmount: ${amount.toStringAsFixed(2)} DA',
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

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        transaction.update(userRef, {
          'balance': balance - amount,
        });

        final txRef =
            FirebaseFirestore.instance.collection('transactions').doc();

        transaction.set(txRef, {
          'senderUid': currentUser.uid,
          'senderWalletId': walletId,
          'receiverUid': 'MERCHANT',
          'receiverWalletId': merchantId,
          'amount': amount,
          'type': 'merchant_payment',
          'merchantName': merchantName,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });

        final notifRef =
            FirebaseFirestore.instance.collection('notifications').doc();

        transaction.set(notifRef, {
          'receiverUid': currentUser.uid,
          'title': 'Payment Sent',
          'message':
              'Your payment of ${amount.toStringAsFixed(2)} DA to $merchantName is pending validation',
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment added as pending')),
      );

      Navigator.pop(context);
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
        title: const Text('Scan & Pay'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              final barcode = capture.barcodes.first;
              final code = barcode.rawValue;

              if (code != null && code.isNotEmpty) {
                handlePayment(code);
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
                'Scan a merchant QR code\nExample: SHOP001|250',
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