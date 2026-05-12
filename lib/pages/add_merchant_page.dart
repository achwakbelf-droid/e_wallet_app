import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AddMerchantPage extends StatefulWidget {
  const AddMerchantPage({super.key});

  @override
  State<AddMerchantPage> createState() => _AddMerchantPageState();
}

class _AddMerchantPageState extends State<AddMerchantPage> {
  final TextEditingController merchantNameController = TextEditingController();
  final TextEditingController merchantIdController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  Future<void> addMerchant() async {
    final merchantName = merchantNameController.text.trim();
    final merchantId = merchantIdController.text.trim();
    final amount = double.tryParse(amountController.text.trim());

    if (merchantName.isEmpty ||
        merchantId.isEmpty ||
        amountController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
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
      final existingMerchant = await FirebaseFirestore.instance
          .collection('merchants')
          .where('merchantId', isEqualTo: merchantId)
          .limit(1)
          .get();

      if (existingMerchant.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Merchant ID already exists')),
        );
        return;
      }

      await FirebaseFirestore.instance.collection('merchants').add({
        'merchantName': merchantName,
        'merchantId': merchantId,
        'amount': amount,
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Merchant added successfully')),
      );

      merchantNameController.clear();
      merchantIdController.clear();
      amountController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  void dispose() {
    merchantNameController.dispose();
    merchantIdController.dispose();
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Merchant'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: merchantNameController,
              decoration: InputDecoration(
                labelText: 'Merchant Name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: merchantIdController,
              decoration: InputDecoration(
                labelText: 'Merchant ID',
                hintText: 'Example: SHOP003',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount',
                hintText: 'Example: 250',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: addMerchant,
                icon: const Icon(Icons.store),
                label: const Text('Add Merchant'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 