import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LastTestsPage extends StatelessWidget {
  const LastTestsPage({super.key});

  Future<List<Map<String, dynamic>>> _fetchLastTests() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    final snapshot = await FirebaseFirestore.instance
        .collection('tests')
        .where('uid', isEqualTo: user.uid)
        .orderBy('timestamp', descending: true)
        .limit(5)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My last Tests')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchLastTests(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No tests found."));
          }

          final tests = snapshot.data!;
          return ListView.builder(
            itemCount: tests.length,
            itemBuilder: (context, index) {
              final test = tests[index];
              return ListTile(
                leading: const Icon(Icons.health_and_safety),
                title: Text("Result : ${test['label']}"),
                subtitle: Text("Trust : ${test['confidence'].toStringAsFixed(2)}%"),
                trailing: Text((test['timestamp'] as Timestamp).toDate().toString().split('.')[0]),
              );
            },
          );
        },
      ),
    );
  }
}
