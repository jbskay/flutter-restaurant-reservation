import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gestion_reservaton_resto/services/auth_service.dart';
import 'package:gestion_reservaton_resto/pages/login_page.dart';
import 'package:gestion_reservaton_resto/pages/change_password_page.dart';

class ClientProfilePage extends StatefulWidget {
  const ClientProfilePage({super.key});

  @override
  State<ClientProfilePage> createState() => _ClientProfilePageState();
}

class _ClientProfilePageState extends State<ClientProfilePage> {
  final AuthService _authService = AuthService();

  bool _isEditing = false;
  bool _isLoadingLogout = false; // 🔹 état pour le bouton déconnexion

  String _fullName = "";
  String _email = "";
  String _phone = "";

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  /// 🔹 Charger les infos depuis Firestore via AuthService
  Future<void> _loadUserData() async {
    try {
      final doc = await _authService.getUserProfile();
      if (doc.exists) {
        setState(() {
          _fullName = doc["username"] ?? "";
          _email = doc["email"] ?? "";
          _phone = doc["phone"] ?? "";
          _nameController.text = _fullName;
          _emailController.text = _email;
          _phoneController.text = _phone;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Erreur lors du chargement : $e")));
    }
  }

  /// 🔹 Sauvegarder les infos dans Firestore et Auth via AuthService
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      if (_emailController.text != _email) {
        await _authService.updateEmail(_emailController.text);
      }
      await _authService.updateUsername(_nameController.text);
      await _authService.updatePhone(_phoneController.text);

      setState(() {
        _fullName = _nameController.text;
        _email = _emailController.text;
        _phone = _phoneController.text;
        _isEditing = false;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Profil mis à jour ✅")));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Erreur : $e")));
    }
  }

  void _toggleEdit() {
    if (_isEditing) {
      _saveProfile();
    } else {
      setState(() {
        _isEditing = true;
      });
    }
  }

  /// 🔹 Déconnexion avec loader
  Future<void> _logout() async {
    setState(() {
      _isLoadingLogout = true;
    });

    try {
      await _authService.signOut();
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        _isLoadingLogout = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur lors de la déconnexion : $e")),
      );
    }
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 16),
      border: const UnderlineInputBorder(),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: Colors.teal, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Profil du client",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 239, 154, 12),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _isEditing ? _buildEditForm() : _buildProfileView(),
      ),
    );
  }

  Widget _buildProfileView() {
    return Column(
      children: [
        _buildInfoCard("Nom complet", _fullName),
        _buildInfoCard("Email", _email),
        _buildInfoCard("Téléphone", _phone.isEmpty ? "Non renseigné" : _phone),
        const SizedBox(height: 32),

        _buildButton(
          _isEditing ? "Sauvegarder" : "Modifier",
          _toggleEdit,
          const Color.fromARGB(255, 239, 154, 12),
        ),
        const SizedBox(height: 16),

        _buildButton("Changer le mot de passe", () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ChangePasswordPage()),
          );
        }, Colors.teal),

        const SizedBox(height: 24),
        const Divider(),

        // 🔹 BOUTON DECONNEXION version AdminSettingsPage
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: _isLoadingLogout
              ? const CircularProgressIndicator()
              : const Text("Déconnexion", style: TextStyle(color: Colors.red)),
          onTap: _isLoadingLogout ? null : _logout,
        ),
      ],
    );
  }

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _nameController,
            decoration: _inputDecoration("Nom complet"),
            validator: (value) => value == null || value.isEmpty
                ? "Ce champ est obligatoire"
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            decoration: _inputDecoration("Email"),
            validator: (value) => value == null || value.isEmpty
                ? "Ce champ est obligatoire"
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _phoneController,
            decoration: _inputDecoration("Téléphone"),
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            validator: (value) {
              if (value == null || value.isEmpty) {
                return "Ce champ est obligatoire";
              }
              if (value.length != 10) {
                return "Le numéro doit comporter 10 chiffres";
              }
              return null;
            },
          ),
          const SizedBox(height: 32),
          _buildButton(
            "Sauvegarder",
            _toggleEdit,
            const Color.fromARGB(255, 239, 154, 12),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, String value) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(value, style: const TextStyle(fontSize: 16)),
      ),
    );
  }

  Widget _buildButton(String text, VoidCallback onPressed, Color color) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
    );
  }
}
