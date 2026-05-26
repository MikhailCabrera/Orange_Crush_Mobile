import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SuperFirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. DASHBOARD ANALYTICS (Aggregate Data Across All Tenants)
  Stream<Map<String, dynamic>> getGlobalAnalytics() {
    return _db.collection('bookings').snapshots().asyncMap((bookingsSnap) async {
      final vehiclesSnap = await _db.collection('vehicles').get();
      final usersSnap = await _db.collection('users').get();

      int activeRentals = bookingsSnap.docs.where((d) => d.data()['status'] == 'ongoing').length;
      int pendingVerifications = bookingsSnap.docs.where((d) => d.data()['status'] == 'awaiting_payment_verification').length;
      int totalVehicles = vehiclesSnap.docs.length;
      int totalTenants = usersSnap.docs.where((d) => d.data()['role'] == 'admin').length;

      return {
        'activeRentals': activeRentals,
        'totalVehicles': totalVehicles,
        'totalTenants': totalTenants,
        'pendingVerifications': pendingVerifications,
      };
    });
  }

  // 2. TENANT MANAGEMENT (Admin Accounts)
  Stream<List<Map<String, dynamic>>> getAdminTenantsStream() {
    return _db.collection('users')
        .where('role', isEqualTo: 'admin')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList());
  }

  // 3. AUDIT LOGS (Aggregate Activity Logs)
  Stream<List<Map<String, dynamic>>> getGlobalAuditLogs() {
    return _db.collection('activity_logs')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList());
  }

  // 4. GATEKEEPER ACTIONS
  Future<void> updateAdminStatus(String adminId, bool isSuspended) async {
    await _db.collection('users').doc(adminId).update({
      'status': isSuspended ? 'suspended' : 'active',
      'suspendedAt': isSuspended ? FieldValue.serverTimestamp() : null,
    });
  }

  Future<void> purgeAdminNode(String adminId) async {
    await _db.collection('users').doc(adminId).delete();
  }

  Future<void> provisionTenant(Map<String, dynamic> data) async {
    final docRef = _db.collection('users').doc();
    await docRef.set({
      ...data,
      'uid': docRef.id,
      'tenantId': docRef.id, // The Admin's UID is the Tenant Identity
      'role': 'admin',
      'isAdmin': true,
      'status': 'active',
      'kycStatus': 'verified',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
