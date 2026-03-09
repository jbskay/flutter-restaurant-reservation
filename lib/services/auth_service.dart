import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Obtenir l'utilisateur actuel
  User? get currentUser => _auth.currentUser;

  // Connexion avec email et mot de passe
  Future<User?> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user;
  }

  // Création de compte
  Future<User?> signUp(
    String email,
    String password,
    String username,
    String phone,
  ) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;
    if (user != null) {
      await _firestore.collection("users").doc(user.uid).set({
        "username": username,
        "email": email,
        "phone": phone,
        "role": "client", // par défaut client
        "createdAt": FieldValue.serverTimestamp(),
      });
    }

    return user;
  }

  // Déconnexion
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Mettre à jour l'email
  Future<void> updateEmail(String newEmail) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection("users").doc(user.uid).update({
        "email": newEmail,
      });
    }
  }

  // Mettre à jour le téléphone
  Future<void> updateUsername(String newUsername) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection("users").doc(user.uid).update({
        "username": newUsername,
      });
    }
  }

  Future<void> updatePhone(String newPhone) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection("users").doc(user.uid).update({
        "phone": newPhone,
      });
    }
  }

  // Récupérer les infos du profil
  Future<DocumentSnapshot<Map<String, dynamic>>> getUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception("Utilisateur non connecté");
    }
    return await _firestore.collection("users").doc(user.uid).get();
  }
}
