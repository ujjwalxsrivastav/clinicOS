import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> addSamplePrescription() async {
  try {
    // Sample prescription data
    final prescriptionData = {
      'appointmentId': 'apt_sample_001',
      'patientId': 'qtZIkej5R8XMoaa2LnNTMUYoQoe2', // Your user ID from the error
      'patientName': 'Test Patient',
      'patientPhone': '+91 9876543210',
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
    };

    // Add to Firestore
    await FirebaseFirestore.instance
        .collection('prescriptions')
        .add(prescriptionData);

    print('✅ Sample prescription added successfully!');
    
    // Add another prescription
    final prescription2Data = {
      'appointmentId': 'apt_sample_002',
      'patientId': 'qtZIkej5R8XMoaa2LnNTMUYoQoe2',
      'patientName': 'Test Patient',
      'patientPhone': '+91 9876543210',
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
      ],
      'generalInstructions': 'Avoid spicy and oily foods. Eat small frequent meals.',
      'followUpDate': Timestamp.fromDate(DateTime.now().add(const Duration(days: 14))),
      'doctorNotes': 'Patient has moderate GERD. Lifestyle modifications recommended.',
      'createdAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 5))),
      'updatedAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 5))),
    };

    await FirebaseFirestore.instance
        .collection('prescriptions')
        .add(prescription2Data);

    print('✅ Second sample prescription added successfully!');

  } catch (e) {
    print('❌ Error adding sample prescription: $e');
  }
}

void main() async {
  // This would be called from the app when needed
  await addSamplePrescription();
}
