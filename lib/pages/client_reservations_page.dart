import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_reservaton_resto/pages/reservation_form_page.dart';

class ClientReservationsPage extends StatefulWidget {
  const ClientReservationsPage({super.key});

  @override
  State<ClientReservationsPage> createState() => _ClientReservationsPageState();
}

class _ClientReservationsPageState extends State<ClientReservationsPage> {
  final user = FirebaseAuth.instance.currentUser;

  /// 🔹 Supprimer une réservation depuis Firestore
  Future<void> _supprimerReservation(String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection("reservations")
          .doc(docId)
          .delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Réservation supprimée avec succès.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur lors de la suppression: $e")),
      );
    }
  }

  Map<String, String> _toStringMap(Map<String, dynamic> data) {
    return {
      'username': (data['username'] ?? '').toString(),
      'phone': (data['phone'] ?? '').toString(),
      'personnes': (data['personnes'] ?? '').toString(),
      'date': (data['date'] ?? '').toString(),
      'heure': (data['heure'] ?? '').toString(),
      'notes': (data['notes'] ?? '').toString(),
      'id': data['id'] ?? '', // ✅ inclut maintenant l'id
    };
  }

  /// 🔹 Modifier une réservation → ouvre ReservationFormPage
  Future<void> _modifierReservation(
    String docId,
    Map<String, dynamic> reservation,
  ) async {
    final formData = _toStringMap(reservation);

    final nouvelleReservation = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => ReservationFormPage(reservation: formData),
      ),
    );

    if (nouvelleReservation != null) {
      final updateData = <String, dynamic>{
        'username': nouvelleReservation['username'] ?? reservation['username'],
        'phone': nouvelleReservation['phone'] ?? reservation['phone'],
        'personnes':
            int.tryParse(nouvelleReservation['personnes'] ?? '') ??
            reservation['personnes'],
        'date': nouvelleReservation['date'] ?? reservation['date'],
        'heure': nouvelleReservation['heure'] ?? reservation['heure'],
        'notes': nouvelleReservation['notes'] ?? reservation['notes'],
      };

      await FirebaseFirestore.instance
          .collection("reservations")
          .doc(docId)
          .update(updateData);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Réservation mise à jour.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Veuillez vous connecter.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Mes Réservations",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 239, 154, 12),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("reservations")
            .where("userId", isEqualTo: user!.uid)
            .orderBy("createdAt", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text("Erreur de chargement."));
          }

          final reservations = snapshot.data?.docs ?? [];
          if (reservations.isEmpty) {
            return const Center(
              child: Text(
                "Aucune réservation pour le moment.",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            itemCount: reservations.length,
            itemBuilder: (context, index) {
              final doc = reservations[index];
              final reservationData = doc.data() as Map<String, dynamic>;

              // ✅ Ajoute l'ID à la map
              final reservation = {...reservationData, "id": doc.id};

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha((0.1 * 255).toInt()),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ListTile(
                  title: Text(
                    "📅 ${reservation["date"]}   ⏰ ${reservation["heure"]}",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "👥 ${reservation["personnes"]} personnes\n"
                    "${reservation["notes"]}",
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 🔹 Modifier
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          _modifierReservation(doc.id, reservation);
                        },
                      ),
                      // 🔹 Supprimer
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text("Supprimer la réservation"),
                              content: const Text(
                                "Voulez-vous vraiment supprimer cette réservation ?",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text("Annuler"),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color.fromARGB(
                                      255,
                                      239,
                                      154,
                                      12,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _supprimerReservation(doc.id);
                                  },
                                  child: const Text("Supprimer"),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color.fromARGB(255, 239, 154, 12),
        onPressed: () async {
          final nouvelleReservation = await Navigator.push<Map<String, String>>(
            context,
            MaterialPageRoute(builder: (_) => const ReservationFormPage()),
          );

          if (nouvelleReservation != null) {
            await FirebaseFirestore.instance.collection("reservations").add({
              ...nouvelleReservation,
              "userId": user!.uid,
              "createdAt": FieldValue.serverTimestamp(),
            });
          }
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
