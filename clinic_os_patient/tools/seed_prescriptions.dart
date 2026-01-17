import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> seedPrescriptions() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print('❌ No user logged in');
      return;
    }

    print('🏥 Seeding prescriptions for user: ${user.uid}');

    final prescriptions = [
      {
        'appointmentId': 'apt_001',
        'patientId': user.uid,
        'patientName': user.displayName ?? 'Patient',
        'patientPhone': user.phoneNumber ?? '+91 9876543210',
        'doctorId': 'doc_001',
        'doctorName': 'Dr. Rajesh Kumar',
        'doctorSpecialty': 'General Physician',
        'diagnosis': 'Common Cold and Fever',
        'symptoms': 'Runny nose, cough, mild fever, body ache',
        'medications': [
          {
            'name': 'Paracetamol 500mg',
            'dosage': '500mg',
            'frequency': 'Twice daily',
            'instructions': 'Take after meals',
            'duration': '5 days',
            'timing': 'Morning and Evening',
            'totalQuantity': 10,
            'remainingQuantity': 10,
          },
          {
            'name': 'Cetirizine 10mg',
            'dosage': '10mg',
            'frequency': 'Once daily',
            'instructions': 'Take before bedtime',
            'duration': '3 days',
            'timing': 'Evening',
            'totalQuantity': 3,
            'remainingQuantity': 3,
          },
        ],
        'generalInstructions': 'Take plenty of rest and drink warm water. Avoid cold foods.',
        'followUpDate': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7))),
        'doctorNotes': 'Patient showing signs of viral infection. Prescribed symptomatic treatment.',
        'createdAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 2))),
        'updatedAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 2))),
      },
      {
        'appointmentId': 'apt_002',
        'patientId': user.uid,
        'patientName': user.displayName ?? 'Patient',
        'patientPhone': user.phoneNumber ?? '+91 9876543210',
        'doctorId': 'doc_002',
        'doctorName': 'Dr. Priya Sharma',
        'doctorSpecialty': 'Gastroenterologist',
        'diagnosis': 'Acid Reflux (GERD)',
        'symptoms': 'Heartburn, chest pain, difficulty swallowing',
        'medications': [
          {
            'name': 'Pantoprazole 40mg',
            'dosage': '40mg',
            'frequency': 'Once daily',
            'instructions': 'Take 30 minutes before breakfast',
            'duration': '14 days',
            'timing': 'Morning',
            'totalQuantity': 14,
            'remainingQuantity': 12,
          },
          {
            'name': 'Domperidone 10mg',
            'dosage': '10mg',
            'frequency': 'Three times daily',
            'instructions': 'Take 15 minutes before meals',
            'duration': '7 days',
            'timing': 'Before meals',
            'totalQuantity': 21,
            'remainingQuantity': 18,
          },
        ],
        'generalInstructions': 'Avoid spicy and oily foods. Eat small frequent meals. Sleep with head elevated.',
        'followUpDate': Timestamp.fromDate(DateTime.now().add(const Duration(days: 14))),
        'doctorNotes': 'Patient has moderate GERD. Lifestyle modifications recommended along with medication.',
        'createdAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 5))),
        'updatedAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 5))),
      },
      {
        'appointmentId': 'apt_003',
        'patientId': user.uid,
        'patientName': user.displayName ?? 'Patient',
        'patientPhone': user.phoneNumber ?? '+91 9876543210',
        'doctorId': 'doc_003',
        'doctorName': 'Dr. Amit Verma',
        'doctorSpecialty': 'Cardiologist',
        'diagnosis': 'Hypertension (High Blood Pressure)',
        'symptoms': 'Headache, dizziness, chest discomfort',
        'medications': [
          {
            'name': 'Amlodipine 5mg',
            'dosage': '5mg',
            'frequency': 'Once daily',
            'instructions': 'Take at the same time every day',
            'duration': '30 days',
            'timing': 'Morning',
            'totalQuantity': 30,
            'remainingQuantity': 25,
          },
          {
            'name': 'Metoprolol 25mg',
            'dosage': '25mg',
            'frequency': 'Twice daily',
            'instructions': 'Take with or after meals',
            'duration': '30 days',
            'timing': 'Morning and Evening',
            'totalQuantity': 60,
            'remainingQuantity': 50,
          },
        ],
        'generalInstructions': 'Monitor blood pressure daily. Reduce salt intake. Regular exercise recommended.',
        'followUpDate': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30))),
        'doctorNotes': 'Patient diagnosed with Stage 1 hypertension. Started on combination therapy.',
        'createdAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 10))),
        'updatedAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 10))),
      },
    ];

    final batch = FirebaseFirestore.instance.batch();
    
    for (final prescription in prescriptions) {
      final docRef = FirebaseFirestore.instance.collection('prescriptions').doc();
      batch.set(docRef, prescription);
    }

    await batch.commit();
    
    print('✅ Successfully seeded ${prescriptions.length} prescriptions');
    
    // Also seed some sample medical reports
    await seedMedicalReports(user.uid);
    
  } catch (e) {
    print('❌ Error seeding prescriptions: $e');
  }
}

Future<void> seedMedicalReports(String userId) async {
  try {
    print('📄 Seeding medical reports...');
    
    final reports = [
      {
        'patientId': userId,
        'fileName': 'Blood_Test_Report_Jan2024.pdf',
        'fileType': 'pdf',
        'downloadUrl': 'https://example.com/sample-blood-report.pdf', // Sample URL
        'uploadedAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 15))),
        'uploadedBy': 'doctor',
        'size': 245760, // 240 KB
        'doctorName': 'Dr. Rajesh Kumar',
        'reportType': 'Blood Test',
      },
      {
        'patientId': userId,
        'fileName': 'Chest_Xray_Dec2023.jpg',
        'fileType': 'image',
        'downloadUrl': 'https://example.com/sample-xray.jpg', // Sample URL
        'uploadedAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 30))),
        'uploadedBy': 'doctor',
        'size': 512000, // 500 KB
        'doctorName': 'Dr. Priya Sharma',
        'reportType': 'X-Ray',
      },
      {
        'patientId': userId,
        'fileName': 'ECG_Report_Nov2023.pdf',
        'fileType': 'pdf',
        'downloadUrl': 'https://example.com/sample-ecg.pdf', // Sample URL
        'uploadedAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 45))),
        'uploadedBy': 'patient',
        'size': 180000, // 180 KB
        'reportType': 'ECG',
      },
    ];

    final batch = FirebaseFirestore.instance.batch();
    
    for (final report in reports) {
      final docRef = FirebaseFirestore.instance.collection('medical_reports').doc();
      batch.set(docRef, report);
    }

    await batch.commit();
    
    print('✅ Successfully seeded ${reports.length} medical reports');
    
  } catch (e) {
    print('❌ Error seeding medical reports: $e');
  }
}

void main() async {
  // This would be called from the app when needed
  await seedPrescriptions();
}
