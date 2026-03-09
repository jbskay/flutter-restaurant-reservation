import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_reservaton_resto/pages/change_password_page.dart';
import 'package:gestion_reservaton_resto/pages/login_page.dart';

class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  bool notificationsEnabled = true;
  bool darkMode = false;
  bool isLoading = false; // pour gérer le chargement

  Future<void> _logout() async {
    setState(() {
      isLoading = true;
    });

    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;

      // Redirection vers la page de login et suppression de l’historique
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur lors de la déconnexion : $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Paramètres",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 239, 154, 12),
      ),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text("Activer les notifications"),
            value: notificationsEnabled,
            onChanged: (value) {
              setState(() {
                notificationsEnabled = value;
              });
            },
          ),

          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text("Changer le mot de passe"),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ChangePasswordPage(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text("À propos"),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: "App de Réservations",
                applicationVersion: "1.0.0",
                applicationLegalese: "© 2025 MukaApp",
              );
            },
          ),
          const Divider(),

          // BOUTON DECONNEXION
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: isLoading
                ? const CircularProgressIndicator()
                : const Text(
                    "Déconnexion",
                    style: TextStyle(color: Colors.red),
                  ),
            onTap: isLoading ? null : _logout,
          ),
        ],
      ),
    );
  }
}
