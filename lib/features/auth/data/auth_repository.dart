import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:orange_crush_mobile/core/services/storage_service.dart';

/// AuthRepository handles all Firebase Auth + Firestore user operations.
class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Login ──
  Future<bool> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return true;
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuth login error: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  // ── Register ──
  Future<bool> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      // Create user document in Firestore
      await _db.collection('users').doc(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'kycStatus': 'unverified',
        'licenseNumber': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuth register error: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      print('Register error: $e');
      return false;
    }
  }

  // ── Logout ──
  Future<void> logout() async {
    await _auth.signOut();
  }

  // ── Fetch Profile from Firestore ──
  Future<Map<String, dynamic>?> fetchProfile() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;
      final doc = await _db.collection('users').doc(user.uid).get();
      if (doc.exists) {
        return {'uid': user.uid, ...?doc.data()};
      }
      // If no Firestore doc yet, return basic info from Auth
      return {
        'uid': user.uid,
        'email': user.email ?? '',
        'firstName': '',
        'lastName': '',
        'phone': '',
        'kycStatus': 'unverified',
        'licenseNumber': '',
      };
    } catch (e) {
      print('fetchProfile error: $e');
      return null;
    }
  }

  // ── Submit KYC (store license + base64 image in Firestore) ──
  Future<bool> submitKyc({
    required String licenseNumber,
    required String filePath,
    required DateTime licenseExpiryDate,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final base64Image = await StorageService().uploadKycLicense(filePath, user.uid);

      await _db.collection('users').doc(user.uid).set({
        'licenseNumber': licenseNumber,
        'licenseImageBase64': base64Image,
        'licenseExpiryDate': licenseExpiryDate.toIso8601String(),
        'kycStatus': 'pending',
        'kycSubmittedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return true;
    } catch (e) {
      print('submitKyc error: $e');
      return false;
    }
  }

  // ── Change Password ──
  Future<bool> changePassword(String newPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;
      await user.updatePassword(newPassword);
      return true;
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuth changePassword error: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      print('changePassword error: $e');
      return false;
    }
  }

  // ── Current User ──
  User? get currentUser => _auth.currentUser;
}
