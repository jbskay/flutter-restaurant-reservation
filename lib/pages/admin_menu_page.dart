import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminMenuPage extends StatefulWidget {
  const AdminMenuPage({super.key});

  @override
  State<AdminMenuPage> createState() => _AdminMenuPageState();
}

class _AdminMenuPageState extends State<AdminMenuPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<DocumentSnapshot> foodsList = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Menu du Restaurant',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 239, 154, 12),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: _addFood)],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('foods')
            .orderBy('order', descending: false)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Aucune catégorie disponible"));
          }

          foodsList = snapshot.data!.docs;

          return ReorderableListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: foodsList.length,
            onReorder: (oldIndex, newIndex) =>
                _reorderFoods(oldIndex, newIndex),
            itemBuilder: (context, index) {
              final food = foodsList[index];
              return _buildFoodCard(food, key: ValueKey(food.id));
            },
          );
        },
      ),
    );
  }

  Widget _buildFoodCard(DocumentSnapshot food, {required Key key}) {
    return Card(
      key: key,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ExpansionTile(
        title: Text(
          food['name'],
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'modifier') _editFood(food);
            if (value == 'supprimer') _deleteFood(food.id);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'modifier', child: Text('Modifier')),
            PopupMenuItem(
              value: 'supprimer',
              child: Text('Supprimer', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('foods')
                .doc(food.id)
                .collection('dishes')
                .snapshots(),
            builder: (context, snapshot) {
              final dishes = snapshot.hasData ? snapshot.data!.docs : [];
              if (dishes.isEmpty) {
                return const ListTile(title: Text("Aucun plat"));
              }
              return Column(
                children: dishes
                    .map((dish) => _buildDishTile(food.id, dish))
                    .toList(),
              );
            },
          ),
          TextButton.icon(
            onPressed: () => _addDish(food.id),
            icon: const Icon(Icons.add),
            label: const Text("Ajouter un plat"),
          ),
        ],
      ),
    );
  }

  Widget _buildDishTile(String foodId, DocumentSnapshot dish) {
    return ListTile(
      title: Text(
        dish['name'],
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        "${dish['description'] ?? 'Aucune description'} • ${dish['price']} MK",
      ),
      trailing: PopupMenuButton<String>(
        onSelected: (value) {
          if (value == 'modifier') _editDish(foodId, dish);
          if (value == 'supprimer') _deleteDish(foodId, dish.id);
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'modifier', child: Text('Modifier')),
          PopupMenuItem(
            value: 'supprimer',
            child: Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  /// 🔹 Gestion des foods
  Future<void> _addFood() async {
    final name = await _showTextInputDialog(
      "Nouvelle catégorie",
      "Nom de la catégorie",
    );
    if (name != null) {
      final newOrder = (foodsList.isNotEmpty)
          ? (foodsList.last['order'] ?? 0) + 1
          : 0;
      await _firestore.collection('foods').add({
        'name': name,
        'order': newOrder,
      });
    }
  }

  Future<void> _editFood(DocumentSnapshot food) async {
    final name = await _showTextInputDialog(
      "Modifier catégorie",
      "Nom de la catégorie",
      initialValue: food['name'],
    );
    if (name != null) {
      await _firestore.collection('foods').doc(food.id).update({'name': name});
    }
  }

  Future<void> _deleteFood(String foodId) async {
    await _firestore.collection('foods').doc(foodId).delete();
  }

  Future<void> _addDish(String foodId) async {
    final result = await _showDishDialog();
    if (result != null) {
      await _firestore
          .collection('foods')
          .doc(foodId)
          .collection('dishes')
          .add(result);
    }
  }

  Future<void> _editDish(String foodId, DocumentSnapshot dish) async {
    final result = await _showDishDialog(dish);
    if (result != null) {
      await _firestore
          .collection('foods')
          .doc(foodId)
          .collection('dishes')
          .doc(dish.id)
          .update(result);
    }
  }

  Future<void> _deleteDish(String foodId, String dishId) async {
    await _firestore
        .collection('foods')
        .doc(foodId)
        .collection('dishes')
        .doc(dishId)
        .delete();
  }

  /// 🔹 Dialogues
  Future<String?> _showTextInputDialog(
    String title,
    String label, {
    String? initialValue,
  }) async {
    final controller = TextEditingController(text: initialValue ?? "");
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: label),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              ctx,
              controller.text.trim().isEmpty ? null : controller.text.trim(),
            ),
            child: const Text("Valider"),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>?> _showDishDialog([
    DocumentSnapshot? dish,
  ]) async {
    final nameController = TextEditingController(text: dish?['name'] ?? "");
    final descController = TextEditingController(
      text: dish?['description'] ?? "",
    );
    final priceController = TextEditingController(
      text: dish?['price']?.toString() ?? "",
    );

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(dish != null ? "Modifier le plat" : "Ajouter un plat"),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Nom"),
              ),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: "Description"),
              ),
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Prix"),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () {
              final name = nameController.text.trim();
              final desc = descController.text.trim();
              final price = int.tryParse(priceController.text.trim()) ?? 0;

              if (name.isEmpty || price <= 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text("Nom et prix obligatoires")),
                );
                return;
              }

              Navigator.pop(ctx, {
                'name': name,
                'description': desc,
                'price': price,
              });
            },
            child: const Text("Valider"),
          ),
        ],
      ),
    );
  }

  /// 🔹 Réordonner les catégories
  Future<void> _reorderFoods(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final food = foodsList.removeAt(oldIndex);
    foodsList.insert(newIndex, food);

    // Mettre à jour les ordres dans Firestore
    for (int i = 0; i < foodsList.length; i++) {
      await _firestore.collection('foods').doc(foodsList[i].id).update({
        'order': i,
      });
    }

    setState(() {});
  }
}
