import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'reservation_form_page.dart';

class AdminReservationsPage extends StatefulWidget {
  const AdminReservationsPage({super.key});

  @override
  State<AdminReservationsPage> createState() => _AdminReservationsPageState();
}

class _AdminReservationsPageState extends State<AdminReservationsPage> {
  String _sortMode = "date"; // tri par défaut

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Toutes les Réservations',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 239, 154, 12),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) => setState(() => _sortMode = value),
            itemBuilder: (_) => const [
              PopupMenuItem(value: "date", child: Text("Trier par date")),
              PopupMenuItem(value: "nom", child: Text("Trier par nom")),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("reservations")
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text("Erreur de chargement"));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          List<Map<String, dynamic>> reservations = snapshot.data!.docs.map((
            doc,
          ) {
            final data = doc.data() as Map<String, dynamic>;
            DateTime date;
            if (data['date'] is Timestamp) {
              date = (data['date'] as Timestamp).toDate();
            } else {
              date =
                  DateTime.tryParse(data['date']?.toString() ?? '') ??
                  DateTime.now();
            }
            return {
              "id": doc.id,
              "name": data["username"] ?? "Inconnu",
              "personnes": data["personnes"]?.toString() ?? "",
              "date": date,
              "heure": data["heure"] ?? "",
              "notes": data["notes"] ?? "",
              "status": data["status"] ?? "En attente",
            };
          }).toList();

          // Tri
          reservations.sort((a, b) {
            if (_sortMode == "nom") return a["name"].compareTo(b["name"]);
            int dateComp = a["date"].compareTo(b["date"]);
            if (dateComp != 0) return dateComp;
            List<String> timeA = a["heure"].split(":");
            List<String> timeB = b["heure"].split(":");
            int hA = int.parse(timeA[0]), mA = int.parse(timeA[1]);
            int hB = int.parse(timeB[0]), mB = int.parse(timeB[1]);
            return hA != hB ? hA - hB : mA - mB;
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: reservations.length,
            itemBuilder: (context, index) {
              final res = reservations[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 3,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  title: Text(
                    res['name'],
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${res['personnes']} personnes • ${DateFormat.yMMMMd("fr_FR").format(res['date'])} à ${res['heure']}',
                      ),
                      if (res['notes'].isNotEmpty)
                        Text('Notes: ${res['notes']}'),
                      Text(
                        'État: ${res['status']}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: res['status'] == "Confirmée"
                              ? Colors.green
                              : res['status'] == "Annulée"
                              ? Colors.red
                              : Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'modifier') _editReservation(res);
                      if (value == 'supprimer') _deleteReservation(res);
                      if (value == 'etat') _changeStatus(res);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'modifier', child: Text('Modifier')),
                      PopupMenuItem(value: 'etat', child: Text('Changer état')),
                      PopupMenuItem(
                        value: 'supprimer',
                        child: Text(
                          'Supprimer',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _editReservation(Map<String, dynamic> res) async {
    final updated = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => ReservationFormPage(reservation: res)),
    );
    if (updated != null && mounted) {
      await FirebaseFirestore.instance
          .collection("reservations")
          .doc(res["id"])
          .update(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Réservation mise à jour ✅")),
      );
    }
  }

  void _deleteReservation(Map<String, dynamic> res) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer la réservation ?'),
        content: Text(
          'Voulez-vous vraiment supprimer la réservation de ${res['name']} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Non'),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance
                  .collection("reservations")
                  .doc(res["id"])
                  .delete();
              if (!mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Réservation supprimée ❌")),
              );
            },
            child: const Text('Oui', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _changeStatus(Map<String, dynamic> res) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Changer l'état de la réservation"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.hourglass_empty, color: Colors.orange),
              title: const Text("En attente"),
              onTap: () => _updateStatus(res, "En attente"),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: const Text("Confirmée"),
              onTap: () => _updateStatus(res, "Confirmée"),
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red),
              title: const Text("Annulée"),
              onTap: () => _updateStatus(res, "Annulée"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateStatus(Map<String, dynamic> res, String status) async {
    await FirebaseFirestore.instance
        .collection("reservations")
        .doc(res["id"])
        .update({"status": status});
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Statut mis à jour : $status ✅")));
  }
}
