import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ClientMenuPage extends StatelessWidget {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  ClientMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Menu du Restaurant",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 239, 154, 12),
        elevation: 2,
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('foods')
            .orderBy('order') // ordre défini par l’admin
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final foods = snapshot.data!.docs;

          if (foods.isEmpty) {
            return const Center(
              child: Text(
                "Le menu est vide pour l’instant",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: foods.length,
            itemBuilder: (context, index) {
              final food = foods[index];
              return _buildFoodCategory(food);
            },
          );
        },
      ),
    );
  }

  Widget _buildFoodCategory(DocumentSnapshot food) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 3,
      child: ExpansionTile(
        title: Text(
          food['name'],
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        leading: const Icon(Icons.restaurant_menu, color: Colors.orange),
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('foods')
                .doc(food.id)
                .collection('dishes')
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(),
                );
              }

              final dishes = snapshot.data!.docs;

              if (dishes.isEmpty) {
                return const ListTile(
                  title: Text("Aucun plat dans cette catégorie"),
                );
              }

              return Column(
                children: dishes.map((dish) {
                  final name = dish['name'] ?? "Sans nom";
                  final price = dish.data().toString().contains('price')
                      ? dish['price']
                      : null;
                  final description =
                      dish.data().toString().contains('description')
                      ? dish['description']
                      : null;

                  return ListTile(
                    leading: const Icon(Icons.fastfood, color: Colors.grey),
                    title: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (description != null &&
                            description.toString().trim().isNotEmpty)
                          Text(
                            description,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        if (price != null)
                          Text(
                            "${price.toString()} MK",
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
