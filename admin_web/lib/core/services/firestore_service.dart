import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// FirestoreService (Admin) handles real-time streams for all collections.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. Booking Tracking & Management
  Stream<List<Map<String, dynamic>>> getBookingStream() {
    return _db.collection('bookings')
              .orderBy('timestamp', descending: true)
              .snapshots()
              .map((snapshot) => snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList());
  }

  Future<void> updateBookingStatus(String bookingId, String status, {Map<String, dynamic>? additionalData}) async {
    final Map<String, dynamic> update = {'status': status};
    if (additionalData != null) update.addAll(additionalData);
    
    await _db.collection('bookings').doc(bookingId).update(update);
    // Log action automatically
    await logActivity('Updated booking $bookingId to $status');
  }

  Future<void> completeReturn({
    required String bookingId, 
    required String vehicleId,
    required Map<String, dynamic> inspection,
    required int newOdometer,
  }) async {
    final batch = _db.batch();

    // 1. Update Booking
    batch.update(_db.collection('bookings').doc(bookingId), {
      'status': 'completed',
      'inspections': FieldValue.arrayUnion([inspection]),
    });

    // 2. Update Vehicle
    batch.update(_db.collection('vehicles').doc(vehicleId), {
      'status': 'available',
      'odometer': newOdometer,
    });

    await batch.commit();
    
    // Log action automatically
    await logActivity('Completed return for booking $bookingId. Vehicle $vehicleId updated to $newOdometer KM.');
  }

  Stream<List<Map<String, dynamic>>> getVehicleStream() {
    return _db.collection('vehicles')
              .snapshots()
              .map((snapshot) => snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList());
  }

  // 2. Vehicle Management
  Future<void> addVehicle(Map<String, dynamic> data) => 
      _db.collection('vehicles').add(data);

  Future<void> updateVehicle(String vehicleId, Map<String, dynamic> data) =>
      _db.collection('vehicles').doc(vehicleId).update(data);

  // 3. Activity Logs
  Future<void> logActivity(String action) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown_admin';
    await _db.collection('activity_logs').add({
      'adminId': uid,
      'action': action,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // 4. User Management & Verification
  Stream<List<Map<String, dynamic>>> getUserStream() {
    return _db.collection('users')
              .snapshots()
              .map((snapshot) => snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList());
  }

  Future<void> updateUserStatus(String userId, String status, {Map<String, dynamic>? additionalData}) async {
    final Map<String, dynamic> update = {'kycStatus': status};
    if (additionalData != null) update.addAll(additionalData);
    
    await _db.collection('users').doc(userId).update(update);
    await logActivity('Updated User KYC $userId to $status');
  }

  Future<void> createStaffMember(Map<String, dynamic> userData) async {
    // Add default fields for a staff member
    final data = {
      ...userData,
      'createdAt': FieldValue.serverTimestamp(),
      'kycStatus': 'verified', // Staff are pre-verified
    };
    
    await _db.collection('users').add(data);
    await logActivity('Created new staff member: ${userData['firstName']} ${userData['lastName']}');
  }

  // 5. Activity Logs Stream
  Stream<List<Map<String, dynamic>>> getActivityStream() {
    return _db.collection('activity_logs')
              .orderBy('timestamp', descending: true)
              .limit(10) // Only latest 10 for dashboard
              .snapshots()
              .map((snapshot) => snapshot.docs.map((doc) => doc.data()..['id'] = doc.id).toList());
  }

  // 6. Terms and Conditions
  Future<void> updateTerms(String text) async {
    await _db.collection('settings').doc('terms_and_conditions').set({
      'text': text,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
