import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clinic_os_patient/firebase_options.dart';

/// Seed script to populate doctors collection in Firestore
/// Run this script using: dart tools/seed_doctors.dart

void main() async {
  print('Starting doctor seeding script...');

  try {
    // Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // For client SDK with service account (recommended for seeding):
    // You'll need to set the GOOGLE_APPLICATION_CREDENTIALS environment variable
    // or configure Firebase with a service account key

    final firestore = FirebaseFirestore.instance;

    // Doctor 1: Dr Ujjwal
    await _seedDoctorIfNotExists(firestore, 'dr_ujjwal', {
      'id': 'dr_ujjwal',
      'name': 'Dr Ujjwal',
      'city': 'Dehradun',
      'specialty': 'Surgeon',
      'fee': 500,
      'workingDays': ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
      'startTime': '09:00',
      'endTime': '13:00',
      'slotDurationMinutes': 30,
      'photoUrl': 'https://via.placeholder.com/200x200/0062FF/FFFFFF?text=Dr+U', // Reliable placeholder
      'rating': 4.8,
      'bio':
          'Experienced surgeon with 15+ years of practice in general & emergency surgery.',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Doctor 2: Dr Walia
    await _seedDoctorIfNotExists(firestore, 'dr_walia', {
      'id': 'dr_walia',
      'name': 'Dr Walia',
      'city': 'Delhi',
      'specialty': 'Physician',
      'fee': 1000,
      'workingDays': ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
      'startTime': '14:00',
      'endTime': '17:00',
      'slotDurationMinutes': 30,
      'photoUrl': '',
      'rating': 4.6,
      'bio':
          'Trusted general physician with special interest in adult medicine.',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    print('✅ Doctor seeding completed successfully!');
    print('Added/updated 2 doctor documents in Firestore');
  } catch (e) {
    print('❌ Error seeding doctors: $e');
    rethrow;
  }
}

/// Seeds a doctor document if it doesn't already exist
Future<void> _seedDoctorIfNotExists(
  FirebaseFirestore firestore,
  String docId,
  Map<String, dynamic> doctorData,
) async {
  final docRef = firestore.collection('doctors').doc(docId);

  // Check if document already exists
  final docSnapshot = await docRef.get();

  if (docSnapshot.exists) {
    print('⚠️  Doctor "$docId" already exists, skipping...');
    return;
  }

  // Create the document
  await docRef.set(doctorData);
  print('✅ Added doctor: ${doctorData['name']} (${doctorData['specialty']})');
}
