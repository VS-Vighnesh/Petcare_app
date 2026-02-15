import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  String? get currentUid => _auth.currentUser?.uid;

  // ── SIGN IN ────────────────────────────────────────────────────────────────
  Future<UserModel?> signIn(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final doc =
          await _db.collection('users').doc(cred.user!.uid).get();
      if (doc.exists) return UserModel.fromMap(doc.data()!);
      return null;
    } catch (e) {
      debugPrint('SignIn error: $e');
      return null;
    }
  }

  // ── REGISTER ───────────────────────────────────────────────────────────────
  // FIXED: Added specialization parameter
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String role,
    String? specialization, // NEW: Optional specialization for vets
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = UserModel(
        uid: cred.user!.uid,
        name: name,
        email: email.trim(),
        phone: phone,
        role: role,
      );

      await _db
          .collection('users')
          .doc(cred.user!.uid)
          .set(user.toMap());

      // FIXED: If registering as vet, create vet profile with correct specialization
      if (role == 'vet') {
        await _db.collection('vets').doc(cred.user!.uid).set({
          'name': name,
          'email': email.trim(),
          'specialization': specialization ?? 'General Practice', // Use provided specialization
          'isActive': false, // Inactive until admin approves
        });
      }

      return true;
    } catch (e) {
      debugPrint('Register error: $e');
      return false;
    }
  }

  // ── SIGN OUT ───────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _auth.signOut();
    notifyListeners();
  }

  // ── GET USER ───────────────────────────────────────────────────────────────
  Future<UserModel?> getUserData(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists) return UserModel.fromMap(doc.data()!);
    return null;
  }
}