import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/car_listing_model.dart';
import 'car_details_screen.dart';

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final listingsStream = FirebaseFirestore.instance
        .collection('listings')
        .where('sellerId', isEqualTo: user.uid)
        .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('My Listings')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: listingsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Failed to load listings.'));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('No listings yet.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (context, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final listing = CarListingModel.fromMap(data, docs[index].id);

              return Card(
                elevation: 1.5,
                child: ListTile(
                  title: Text('${listing.make} ${listing.model}'),
                  subtitle: Text(
                    'Year: ${listing.year}  •  Status: ${listing.status}',
                  ),
                  trailing: Text('INR ${listing.price.toStringAsFixed(0)}'),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CarDetailsScreen(listing: listing),
                      ),
                    );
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
