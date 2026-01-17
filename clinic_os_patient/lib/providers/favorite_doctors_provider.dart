import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/doctor.dart';
import '../models/favorite_doctor.dart';

/// Provider for managing favorite doctors
final favoriteDoctorsProvider =
    StateNotifierProvider<FavoriteDoctorsNotifier, AsyncValue<List<Doctor>>>((
      ref,
    ) {
      return FavoriteDoctorsNotifier(
        firestore: FirebaseFirestore.instance,
        auth: FirebaseAuth.instance,
      );
    });

/// Notifier class for favorite doctors
class FavoriteDoctorsNotifier extends StateNotifier<AsyncValue<List<Doctor>>> {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FavoriteDoctorsNotifier({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  }) : _firestore = firestore,
       _auth = auth,
       super(const AsyncValue.loading()) {
    // Load favorites when created
    _loadFavorites();
  }

  /// Load user's favorite doctors
  Future<void> _loadFavorites() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        state = const AsyncValue.data([]);
        return;
      }

      // Listen to user's favorites collection
      _firestore
          .collection('patients')
          .doc(user.uid)
          .collection('favorites')
          .snapshots()
          .listen((snapshot) async {
            try {
              // Get all favorite doctor IDs
              final favoriteIds = snapshot.docs
                  .map((doc) => FavoriteDoctor.fromFirestore(doc.data()))
                  .map((fav) => fav.doctorId)
                  .toList();

              if (favoriteIds.isEmpty) {
                state = const AsyncValue.data([]);
                return;
              }

              // Fetch doctor details for all favorites
              final doctorDocs = await _firestore
                  .collection('doctors')
                  .where(FieldPath.documentId, whereIn: favoriteIds)
                  .get();

              final doctors = doctorDocs.docs
                  .map((doc) => Doctor.fromFirestore(doc.id, doc.data()))
                  .toList();

              state = AsyncValue.data(doctors);
            } catch (e, st) {
              state = AsyncValue.error(e, st);
            }
          });
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Toggle favorite status for a doctor
  Future<void> toggleFavorite(Doctor doctor) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final favoriteRef = _firestore
          .collection('patients')
          .doc(user.uid)
          .collection('favorites')
          .doc(doctor.id);

      final docSnapshot = await favoriteRef.get();

      if (docSnapshot.exists) {
        // Remove from favorites
        await favoriteRef.delete();
      } else {
        // Add to favorites
        final favorite = FavoriteDoctor(
          doctorId: doctor.id,
          addedAt: DateTime.now(),
        );

        await favoriteRef.set(favorite.toFirestore());
      }
    } catch (e) {
      print('Error toggling favorite: $e');
    }
  }

  /// Check if a doctor is favorited
  Future<bool> isFavorite(String doctorId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final docSnapshot = await _firestore
          .collection('patients')
          .doc(user.uid)
          .collection('favorites')
          .doc(doctorId)
          .get();

      return docSnapshot.exists;
    } catch (e) {
      print('Error checking favorite status: $e');
      return false;
    }
  }

  /// Update last booking ID for quick rebooking
  Future<void> updateLastBooking(String doctorId, String bookingId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      await _firestore
          .collection('patients')
          .doc(user.uid)
          .collection('favorites')
          .doc(doctorId)
          .update({'lastBookingId': bookingId});
    } catch (e) {
      print('Error updating last booking: $e');
    }
  }
}
