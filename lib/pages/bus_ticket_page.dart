import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class BusTicketPage extends StatefulWidget {
  const BusTicketPage({super.key});

  @override
  State<BusTicketPage> createState() => _BusTicketPageState();
}

class _BusTicketPageState extends State<BusTicketPage> {
  String selectedLine = '101';
  String selectedDestination = 'Centre Ville';
  int ticketCount = 1;

  final List<String> lines = ['101', '202', '303', '404'];
  final List<String> destinations = [
    'Centre Ville',
    'Université',
    'Gare Routière',
    'Aéroport',
  ];

  double get ticketPrice => 50.0;
  double get totalPrice => ticketPrice * ticketCount;

  Future<void> buyTicket() async {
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

      if (balance < totalPrice) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Insufficient balance')),
        );
        return;
      }

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        transaction.update(userRef, {
          'balance': balance - totalPrice,
        });

        final txRef =
            FirebaseFirestore.instance.collection('transactions').doc();

        transaction.set(txRef, {
          'senderUid': currentUser.uid,
          'senderWalletId': walletId,
          'receiverUid': 'BUS_SERVICE',
          'receiverWalletId': 'BUS_$selectedLine',
          'amount': totalPrice,
          'type': 'bus_ticket',
          'line': selectedLine,
          'destination': selectedDestination,
          'ticketCount': ticketCount,
          'createdAt': FieldValue.serverTimestamp(),
        });

        final notifRef =
            FirebaseFirestore.instance.collection('notifications').doc();

        transaction.set(notifRef, {
          'receiverUid': currentUser.uid,
          'title': 'Bus Ticket Purchased',
          'message':
              'You bought $ticketCount ticket(s) for line $selectedLine to $selectedDestination',
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bus ticket purchased successfully')),
      );

      setState(() {
        selectedLine = '101';
        selectedDestination = 'Centre Ville';
        ticketCount = 1;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Widget buildCounterButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: CircleAvatar(
        radius: 18,
        backgroundColor: Colors.blue.shade100,
        child: Icon(icon, color: Colors.blue),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Bus Ticket'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Buy Bus Ticket',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Choose Line',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: selectedLine,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: lines.map((line) {
                return DropdownMenuItem(
                  value: line,
                  child: Text('Line $line'),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedLine = value!;
                });
              },
            ),

            const SizedBox(height: 20),

            const Text(
              'Choose Destination',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: selectedDestination,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: destinations.map((destination) {
                return DropdownMenuItem(
                  value: destination,
                  child: Text(destination),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedDestination = value!;
                });
              },
            ),

            const SizedBox(height: 20),

            const Text(
              'Number of Tickets',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  buildCounterButton(
                    icon: Icons.remove,
                    onTap: () {
                      if (ticketCount > 1) {
                        setState(() {
                          ticketCount--;
                        });
                      }
                    },
                  ),
                  Text(
                    '$ticketCount',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  buildCounterButton(
                    icon: Icons.add,
                    onTap: () {
                      setState(() {
                        ticketCount++;
                      });
                    },
                  ),
                ],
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
                    'Ticket Summary',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('Line: $selectedLine'),
                  const SizedBox(height: 6),
                  Text('Destination: $selectedDestination'),
                  const SizedBox(height: 6),
                  Text('Tickets: $ticketCount'),
                  const SizedBox(height: 6),
                  Text('Price per ticket: ${ticketPrice.toStringAsFixed(0)} DA'),
                  const SizedBox(height: 6),
                  Text(
                    'Total: ${totalPrice.toStringAsFixed(0)} DA',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: buyTicket,
                icon: const Icon(Icons.directions_bus),
                label: const Text('Buy Ticket'),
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