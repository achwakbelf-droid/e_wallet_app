import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'success_page.dart';

class RechargePage extends StatefulWidget {
  const RechargePage({super.key});

  @override
  State<RechargePage> createState() => _RechargePageState();
}

class _RechargePageState extends State<RechargePage> {
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController codeController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  String generatedCode = '';
  bool codeSent = false;
  bool codeVerified = false;

  String generateOtpCode() {
    final random = Random();
    return (1000 + random.nextInt(9000)).toString();
  }

  Future<void> sendCode() async {
    final phone = phoneController.text.trim();

    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter phone number')),
      );
      return;
    }

    if (phone.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid phone number')),
      );
      return;
    }

    final code = generateOtpCode();

    setState(() {
      generatedCode = code;
      codeSent = true;
      codeVerified = false;
      codeController.clear();
    });

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verification Code'),
        content: Text(
          'Simulation OTP code: $code\n\nUse this code to confirm recharge.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Verification code generated')),
    );
  }

  void verifyCode() {
    final enteredCode = codeController.text.trim();

    if (!codeSent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please send code first')),
      );
      return;
    }

    if (enteredCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter verification code')),
      );
      return;
    }

    if (enteredCode == generatedCode) {
      setState(() {
        codeVerified = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code verified successfully')),
      );
    } else {
      setState(() {
        codeVerified = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid verification code')),
      );
    }
  }

  Future<void> rechargeNow() async {
    final phone = phoneController.text.trim();
    final amountText = amountController.text.trim();
    final amount = double.tryParse(amountText);

    if (phone.isEmpty || amountText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    if (!codeVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please verify the code first')),
      );
      return;
    }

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
          const SnackBar(content: Text('No user logged in')),
        );
        return;
      }

      final userRef =
          FirebaseFirestore.instance.collection('users').doc(currentUser.uid);

      final userDoc = await userRef.get();

      if (!userDoc.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not found')),
        );
        return;
      }

      final userData = userDoc.data()!;
      final balance = (userData['balance'] ?? 0).toDouble();
      final walletId = userData['walletId'] ?? '';

      if (balance < amount) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Insufficient balance')),
        );
        return;
      }

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        transaction.update(userRef, {
          'balance': balance - amount,
        });

        final txRef =
            FirebaseFirestore.instance.collection('transactions').doc();

        transaction.set(txRef, {
          'senderUid': currentUser.uid,
          'senderWalletId': walletId,
          'receiverUid': 'RECHARGE',
          'receiverWalletId': phone,
          'amount': amount,
          'type': 'recharge',
          'phoneNumber': phone,
          'createdAt': FieldValue.serverTimestamp(),
        });

        final notifRef =
            FirebaseFirestore.instance.collection('notifications').doc();

        transaction.set(notifRef, {
          'receiverUid': currentUser.uid,
          'title': 'Recharge Successful',
          'message':
              'You recharged $phone with ${amount.toStringAsFixed(2)} DA',
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => SuccessPage(
            title: 'Recharge Successful',
            message: 'Mobile recharge completed successfully',
            amount: amount.toStringAsFixed(2),
          ),
        ),
      );

      setState(() {
        phoneController.clear();
        codeController.clear();
        amountController.clear();
        generatedCode = '';
        codeSent = false;
        codeVerified = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    codeController.dispose();
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Mobile Recharge'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Flexy / Mobile Recharge',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone Number',
                hintText: '0551234567',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: sendCode,
                child: const Text('Send Verification Code'),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: codeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Verification Code',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                suffixIcon: codeVerified
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: verifyCode,
                child: const Text('Verify Code'),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Recharge Amount',
                hintText: 'Enter amount you want',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recharge Summary',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Phone: ${phoneController.text.isEmpty ? "-" : phoneController.text}',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Amount: ${amountController.text.isEmpty ? "-" : amountController.text} DA',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Verification: ${codeVerified ? "Verified" : "Not verified"}',
                    style: TextStyle(
                      color: codeVerified ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: rechargeNow,
                icon: const Icon(Icons.phone_android),
                label: const Text('Recharge Now'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 