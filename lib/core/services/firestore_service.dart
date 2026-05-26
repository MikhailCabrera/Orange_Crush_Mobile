import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:orange_crush_mobile/core/services/storage_service.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

/// FirestoreService (Mobile) handles customer-facing data fetching and submissions.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. Fetch Fleet
  Stream<List<Vehicle>> getVehicles() {
    return _db.collection('vehicles')
              .snapshots()
              .map((snapshot) => snapshot.docs
                  .map((doc) => Vehicle.fromJson(doc.data()..['id'] = doc.id))
                  .toList());
  }

  // 2. Fetch User Bookings
  Stream<List<Booking>> getUserBookings(String userId) {
    return _db.collection('bookings')
              .where('userId', isEqualTo: userId)
              .snapshots()
              .map((snapshot) => snapshot.docs
                  .map((doc) => Booking.fromJson(doc.data()..['id'] = doc.id))
                  .toList());
  }

  // 2.1 Check Availability & Overlap
  Stream<List<Map<String, dynamic>>> getVehicleBookingsStream(String vehicleId) {
    return _db.collection('bookings')
              .where('vehicleId', isEqualTo: vehicleId)
              .snapshots()
              .map((snapshot) => snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList());
  }

  Future<void> cleanupExpiredHolds() async {
    final now = DateTime.now();
    // Check both pending_payment AND awaiting_approval (initial hold state)
    final expiredQuery = await _db.collection('bookings')
        .where('status', whereIn: ['pending_payment', 'awaiting_approval'])
        .get();

    for (var doc in expiredQuery.docs) {
      final data = doc.data();
      final timestamp = data['timestamp'] as Timestamp?;
      if (timestamp != null) {
        final diff = now.difference(timestamp.toDate());
        if (diff.inMinutes >= 10) {
          await doc.reference.update({'status': 'cancelled', 'notes': 'Hold expired after 10 mins without payment.'});
          debugPrint('Auto-cancelled expired hold: ${doc.id}');
        }
      }
    }
  }

  Future<bool> isVehicleAvailable(String vehicleId, DateTime start, DateTime end) async {
    // 1. Proactively cleanup expired holds to ensure accurate availability
    await cleanupExpiredHolds();
    
    // 2. Query bookings for this vehicle
    final snapshot = await _db.collection('bookings')
        .where('vehicleId', isEqualTo: vehicleId)
        .get();

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final status = data['status']?.toString() ?? '';
      
      // Ignore cancelled/rejected bookings
      if (status == 'cancelled' || status == 'rejected') continue;

      // Handle 10-min payment hold expiration for new bookings
      if (status == 'pending_payment' || status == 'awaiting_approval') {
        final timestamp = data['timestamp'] as Timestamp?;
        if (timestamp != null) {
          final diff = DateTime.now().difference(timestamp.toDate());
          if (diff.inMinutes >= 10) continue; // Hold expired — treat as available
        }
      }

      final bStart = DateTime.parse(data['pickupDate']);
      final bEnd = DateTime.parse(data['returnDate']);

      // Check for date range overlap
      // (StartA <= EndB) and (EndA >= StartB)
      if (start.isBefore(bEnd.add(const Duration(days: 1))) && end.isAfter(bStart.subtract(const Duration(days: 1)))) {
        return false; // Overlap found
      }
    }
    return true;
  }

  // 3. Create Booking — starts as 'pending_payment' (10-min hold to pay)
  Future<void> createBooking(Map<String, dynamic> data) async {
    await _db.collection('bookings').add({
      'status': 'pending_payment', // Customer must pay within 10 mins
      ...data,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // 4. User Profile
  Stream<Map<String, dynamic>> getUserStream(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((doc) => doc.data() ?? {});
  }

  Future<void> updateProfile(String userId, Map<String, dynamic> data) async {
    await _db.collection('users').doc(userId).set(data, SetOptions(merge: true));
  }

  // 5. Submit Payment
  Future<void> submitPayment({
    required String bookingId,
    required double amount,
    required String reference,
    required String filePath,
  }) async {
    // 1. Upload receipt via StorageService (Smart Fallback)
    final downloadUrl = await StorageService().uploadReceipt(filePath, bookingId);

    // 2. Update Booking document
    final bookingRef = _db.collection('bookings').doc(bookingId);
    
    final payment = {
      'date': DateTime.now().toIso8601String().split('T')[0],
      'amount': amount,
      'method': 'GCash',
      'reference': reference,
      'receiptUrl': downloadUrl,
      'status': 'pending',
      'notes': 'Submitted via Mobile App',
    };

    await bookingRef.update({
      'payments': FieldValue.arrayUnion([payment]),
      'status': 'awaiting_payment_verification'
    });
  }
  // 6. Transactions List (Including Outstanding Bills)
  Stream<List<Map<String, dynamic>>> getTransactionsStream(String userId) {
    return _db.collection('bookings')
              .where('userId', isEqualTo: userId)
              .snapshots()
              .map((snapshot) {
                final List<Map<String, dynamic>> allTransactions = [];
                for (var doc in snapshot.docs) {
                  final data = doc.data();
                  final payments = data['payments'] as List<dynamic>? ?? [];
                  
                  // 1. Add actual payments
                  for (var p in payments) {
                    allTransactions.add({
                      ...p as Map<String, dynamic>,
                      'type': 'payment',
                      'booking_id': doc.id,
                      'vehicle_name': data['vehicleName'] ?? 'Vehicle Rental',
                      'vehicle_image_url': (data['vehicle'] as Map<String, dynamic>?)?['imageUrl'] ?? '',
                    });
                  }

                  // 2. Add "Pending Bill" if status is pending_payment and there's an outstanding balance
                  final totalAmount = (data['totalAmount'] ?? 0.0).toDouble();
                  final paidAmount = (data['paidAmount'] ?? 0.0).toDouble();
                  if (data['status'] == 'pending_payment' && totalAmount > paidAmount) {
                    allTransactions.add({
                      'date': data['pickupDate'] ?? '',
                      'amount': totalAmount - paidAmount,
                      'method': 'N/A',
                      'reference': 'DUE',
                      'status': 'unpaid',
                      'type': 'bill',
                      'notes': 'Bill for ${data['vehicleName'] ?? 'Reservation'}',
                      'booking_id': doc.id,
                      'vehicle_name': data['vehicleName'] ?? 'Vehicle Rental',
                      'vehicle_image_url': (data['vehicle'] as Map<String, dynamic>?)?['imageUrl'] ?? '',
                    });
                  }
                }
                // Sort by date descending
                allTransactions.sort((a, b) => (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));
                return allTransactions;
              });
  }
}
