import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class AdminStatsPage extends StatelessWidget {
  const AdminStatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Statistiques des Réservations',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 239, 154, 12),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('reservations')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text("Erreur lors du chargement des réservations"),
            );
          }

          // Récupération des réservations depuis Firestore
          final reservations = snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return {'status': (data['status'] ?? 'En attente').toString()};
          }).toList();

          final total = reservations.length;
          final confirmed = reservations
              .where((r) => r['status'] == 'Confirmée')
              .length;
          final cancelled = reservations
              .where((r) => r['status'] == 'Annulée')
              .length;
          final pending = total - confirmed - cancelled;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                StatCard(
                  title: 'Total des réservations',
                  count: total,
                  color: Colors.blue,
                ),
                const SizedBox(height: 12),
                StatCard(
                  title: 'Réservations confirmées',
                  count: confirmed,
                  color: Colors.green,
                ),
                const SizedBox(height: 12),
                StatCard(
                  title: 'Réservations annulées',
                  count: cancelled,
                  color: Colors.red,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Répartition des réservations',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sections: [
                        PieChartSectionData(
                          value: confirmed.toDouble(),
                          color: Colors.green,
                          title: 'Confirmées\n$confirmed',
                          titleStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        PieChartSectionData(
                          value: cancelled.toDouble(),
                          color: Colors.red,
                          title: 'Annulées\n$cancelled',
                          titleStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        PieChartSectionData(
                          value: pending.toDouble(),
                          color: Colors.grey,
                          title: 'En attente\n$pending',
                          titleStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ],
                      sectionsSpace: 2,
                      centerSpaceRadius: 80,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final int count;
  final Color color;

  const StatCard({
    super.key,
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        tileColor: color.withAlpha((0.1 * 255).toInt()),
        title: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
        trailing: Text(
          count.toString(),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}
