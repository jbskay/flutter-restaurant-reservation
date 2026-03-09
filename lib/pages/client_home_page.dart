import 'package:flutter/material.dart';
import 'package:gestion_reservaton_resto/pages/reservation_form_page.dart';
import 'package:gestion_reservaton_resto/pages/client_reservations_page.dart';
import 'package:gestion_reservaton_resto/pages/client_profile_page.dart';
import 'package:gestion_reservaton_resto/pages/client_menu_page.dart';

class ClientHomePage extends StatelessWidget {
  const ClientHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // IMAGE AVEC BORDS ARRONDIS (hauteur réduite)
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
              child: Image.asset(
                "images/header_one.jpg",
                height: screenHeight * 3 / 8,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

            // CONTENU TEXTE + BOUTONS
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Bienvenue chez Muka!",
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Ici, vous pouvez consulter vos réservations, "
                    "explorer le menu, et réserver une table.",
                    style: TextStyle(fontSize: 16, color: Colors.black54),
                  ),

                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.0,
                    children: [
                      _buildMenuCard(
                        icon: Icons.restaurant_menu,
                        label: "Voir le Menu",
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ClientMenuPage(),
                            ),
                          );
                        },
                      ),
                      _buildMenuCard(
                        icon: Icons.book_online,
                        label: "Mes Réservations",
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ClientReservationsPage(),
                            ),
                          );
                        },
                      ),
                      _buildMenuCard(
                        icon: Icons.add_circle,
                        label: "Nouvelle Réservation",
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ReservationFormPage(),
                            ),
                          );
                        },
                      ),
                      _buildMenuCard(
                        icon: Icons.person,
                        label: "Mon Profil",
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ClientProfilePage(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 40,
                color: const Color.fromARGB(255, 239, 154, 12),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
