import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'reservation_form_page.dart';

class AdminClientsPage extends StatefulWidget {
  const AdminClientsPage({super.key});

  @override
  State<AdminClientsPage> createState() => _AdminClientsPageState();
}

class _AdminClientsPageState extends State<AdminClientsPage> {
  final usersRef = FirebaseFirestore.instance.collection('users');
  final reservationsRef = FirebaseFirestore.instance.collection('reservations');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Liste des Clients',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 239, 154, 12),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: usersRef.snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.hasError) {
            return const Center(
              child: Text("Erreur lors du chargement des clients."),
            );
          }
          if (!userSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final clientsDocs = userSnapshot.data!.docs;
          if (clientsDocs.isEmpty) {
            return const Center(child: Text("Aucun client trouvé."));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: clientsDocs.length,
            itemBuilder: (context, index) {
              final userDoc = clientsDocs[index];
              final clientData = userDoc.data() as Map<String, dynamic>;
              final clientId = userDoc.id;

              return StreamBuilder<QuerySnapshot>(
                stream: reservationsRef
                    .where('userId', isEqualTo: clientId)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, resSnapshot) {
                  if (resSnapshot.hasError) {
                    return const ListTile(
                      title: Text(
                        "Erreur lors du chargement des réservations.",
                      ),
                    );
                  }
                  if (!resSnapshot.hasData) {
                    return const ListTile(title: Text("Chargement..."));
                  }

                  final reservations = resSnapshot.data!.docs.map((doc) {
                    final res = doc.data() as Map<String, dynamic>;
                    return {
                      'id': doc.id,
                      'username': res['username'] ?? '',
                      'phone': res['phone'] ?? '',
                      'personnes': res['personnes']?.toString() ?? '',
                      'date': res['date'] is Timestamp
                          ? (res['date'] as Timestamp)
                                .toDate()
                                .toIso8601String()
                          : res['date']?.toString() ?? '',
                      'heure': res['heure']?.toString() ?? '',
                      'notes': res['notes']?.toString() ?? '',
                      'status': res['status']?.toString() ?? 'en attente',
                    };
                  }).toList();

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
                        "${clientData['username'] ?? 'Nom inconnu'}",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        "${clientData['email'] ?? ''} • ${clientData['phone'] ?? ''} • Réservations: ${reservations.length}",
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'details') {
                            _showClientDetails(clientData, reservations);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'details',
                            child: Text('Voir Détails'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _showClientDetails(
    Map<String, dynamic> client,
    List<Map<String, dynamic>> reservations,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Historique de ${client['username']}'),
          content: SizedBox(
            width: double.maxFinite,
            child: reservations.isEmpty
                ? const Text('Aucune réservation')
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: reservations.length,
                    itemBuilder: (context, index) {
                      final res = reservations[index];
                      return ListTile(
                        title: Text(
                          '${res['personnes']} personnes • ${DateFormat.yMMMMd("fr_FR").format(DateTime.parse(res['date']))} à ${res['heure']}',
                        ),
                        subtitle:
                            (res['notes'] != null && res['notes']!.isNotEmpty)
                            ? Text('Notes: ${res['notes']}')
                            : null,
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'modifier') {
                              final updated = await Navigator.of(context)
                                  .push<Map<String, String>>(
                                    MaterialPageRoute(
                                      builder: (_) => ReservationFormPage(
                                        reservation: Map<String, String>.from(
                                          res,
                                        ),
                                      ),
                                    ),
                                  );
                              if (!mounted) return;
                              if (updated != null) {
                                await FirebaseFirestore.instance
                                    .collection('reservations')
                                    .doc(res['id'])
                                    .update(updated);
                                setState(() {
                                  reservations[index] = {...res, ...updated};
                                });
                              }
                            } else if (value == 'supprimer') {
                              final confirm = await showDialog<bool>(
                                context: dialogContext,
                                builder: (confirmContext) => AlertDialog(
                                  title: const Text('Annuler la réservation ?'),
                                  content: const Text(
                                    'Voulez-vous vraiment supprimer cette réservation ?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.of(
                                        confirmContext,
                                      ).pop(false),
                                      child: const Text('Non'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.of(
                                        confirmContext,
                                      ).pop(true),
                                      child: const Text(
                                        'Oui',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                              if (!mounted) return;
                              if (confirm == true) {
                                await FirebaseFirestore.instance
                                    .collection('reservations')
                                    .doc(res['id'])
                                    .delete();
                                setState(() {
                                  reservations.removeAt(index);
                                });
                              }
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'modifier',
                              child: Text('Modifier'),
                            ),
                            PopupMenuItem(
                              value: 'supprimer',
                              child: Text(
                                'Annuler',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fermer'),
            ),
          ],
        );
      },
    );
  }
}
