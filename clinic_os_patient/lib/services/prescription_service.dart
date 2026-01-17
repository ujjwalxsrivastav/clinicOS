import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/prescription.dart';

class PrescriptionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get all prescriptions for the current user
  Future<List<Prescription>> getUserPrescriptions() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final query = await _firestore
          .collection('prescriptions')
          .where('patientId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .get();

      return query.docs
          .map((doc) => Prescription.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('Error fetching user prescriptions: $e');
      throw Exception('Failed to fetch prescriptions: $e');
    }
  }

  /// Get prescription by appointment ID
  Future<Prescription?> getPrescriptionByAppointmentId(String appointmentId) async {
    try {
      final query = await _firestore
          .collection('prescriptions')
          .where('appointmentId', isEqualTo: appointmentId)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;

      return Prescription.fromFirestore(query.docs.first);
    } catch (e) {
      print('Error fetching prescription by appointment ID: $e');
      return null;
    }
  }

  /// Get prescription by ID
  Future<Prescription?> getPrescriptionById(String prescriptionId) async {
    try {
      final doc = await _firestore
          .collection('prescriptions')
          .doc(prescriptionId)
          .get();

      if (!doc.exists) return null;

      return Prescription.fromFirestore(doc);
    } catch (e) {
      print('Error fetching prescription by ID: $e');
      return null;
    }
  }

  /// Stream prescriptions for real-time updates
  Stream<List<Prescription>> streamUserPrescriptions() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    return _firestore
        .collection('prescriptions')
        .where('patientId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Prescription.fromFirestore(doc))
            .toList());
  }

  /// Update medication quantity (for tracking consumption)
  Future<void> updateMedicationQuantity(
    String prescriptionId,
    String medicationName,
    int newQuantity,
  ) async {
    try {
      final prescription = await getPrescriptionById(prescriptionId);
      if (prescription == null) throw Exception('Prescription not found');

      final updatedMedications = prescription.medications.map((med) {
        if (med.name == medicationName) {
          return med.copyWith(remainingQuantity: newQuantity);
        }
        return med;
      }).toList();

      await _firestore
          .collection('prescriptions')
          .doc(prescriptionId)
          .update({
        'medications': updatedMedications.map((med) => med.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating medication quantity: $e');
      throw Exception('Failed to update medication quantity: $e');
    }
  }

  /// Get prescriptions with upcoming follow-ups
  Future<List<Prescription>> getUpcomingFollowUps() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final now = DateTime.now();
      final nextWeek = now.add(const Duration(days: 7));

      final query = await _firestore
          .collection('prescriptions')
          .where('patientId', isEqualTo: user.uid)
          .where('followUpDate', isGreaterThanOrEqualTo: Timestamp.fromDate(now))
          .where('followUpDate', isLessThanOrEqualTo: Timestamp.fromDate(nextWeek))
          .orderBy('followUpDate')
          .get();

      return query.docs
          .map((doc) => Prescription.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('Error fetching upcoming follow-ups: $e');
      return [];
    }
  }

  /// Get active prescriptions (with medications still being taken)
  Future<List<Prescription>> getActivePrescriptions() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      final query = await _firestore
          .collection('prescriptions')
          .where('patientId', isEqualTo: user.uid)
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(thirtyDaysAgo))
          .orderBy('createdAt', descending: true)
          .get();

      return query.docs
          .map((doc) => Prescription.fromFirestore(doc))
          .where((prescription) => prescription.medications.any((med) => 
              med.remainingQuantity > 0 || med.totalQuantity == 0))
          .toList();
    } catch (e) {
      print('Error fetching active prescriptions: $e');
      return [];
    }
  }

  /// Mark medication dose as taken
  Future<void> markDoseTaken(
    String prescriptionId,
    String medicationName,
  ) async {
    try {
      final prescription = await getPrescriptionById(prescriptionId);
      if (prescription == null) throw Exception('Prescription not found');

      final updatedMedications = prescription.medications.map((med) {
        if (med.name == medicationName && med.remainingQuantity > 0) {
          return med.copyWith(remainingQuantity: med.remainingQuantity - 1);
        }
        return med;
      }).toList();

      await _firestore
          .collection('prescriptions')
          .doc(prescriptionId)
          .update({
        'medications': updatedMedications.map((med) => med.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error marking dose as taken: $e');
      throw Exception('Failed to mark dose as taken: $e');
    }
  }

  /// Get medications that are running low (less than 3 days supply)
  Future<List<Map<String, dynamic>>> getLowStockMedications() async {
    try {
      final activePrescriptions = await getActivePrescriptions();
      final lowStockMeds = <Map<String, dynamic>>[];

      for (final prescription in activePrescriptions) {
        for (final medication in prescription.medications) {
          // Parse frequency to estimate daily consumption
          final dailyDoses = _parseDailyDoses(medication.frequency);
          final daysRemaining = medication.remainingQuantity / dailyDoses;

          if (daysRemaining <= 3 && medication.remainingQuantity > 0) {
            lowStockMeds.add({
              'prescription': prescription,
              'medication': medication,
              'daysRemaining': daysRemaining.round(),
            });
          }
        }
      }

      return lowStockMeds;
    } catch (e) {
      print('Error getting low stock medications: $e');
      return [];
    }
  }

  /// Parse frequency string to get daily doses count
  int _parseDailyDoses(String frequency) {
    final freq = frequency.toLowerCase();
    if (freq.contains('once') || freq.contains('1')) return 1;
    if (freq.contains('twice') || freq.contains('2')) return 2;
    if (freq.contains('thrice') || freq.contains('three') || freq.contains('3')) return 3;
    if (freq.contains('four') || freq.contains('4')) return 4;
    
    // Try to extract number from frequency
    final numbers = RegExp(r'\d+').allMatches(freq);
    if (numbers.isNotEmpty) {
      return int.tryParse(numbers.first.group(0) ?? '1') ?? 1;
    }
    
    return 1; // Default to once daily
  }

  /// Search prescriptions by diagnosis or medication
  Future<List<Prescription>> searchPrescriptions(String query) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final prescriptions = await getUserPrescriptions();
      final searchQuery = query.toLowerCase();

      return prescriptions.where((prescription) {
        final diagnosisMatch = prescription.diagnosis.toLowerCase().contains(searchQuery);
        final medicationMatch = prescription.medications.any((med) =>
            med.name.toLowerCase().contains(searchQuery));
        final doctorMatch = prescription.doctorName.toLowerCase().contains(searchQuery);

        return diagnosisMatch || medicationMatch || doctorMatch;
      }).toList();
    } catch (e) {
      print('Error searching prescriptions: $e');
      return [];
    }
  }
}
