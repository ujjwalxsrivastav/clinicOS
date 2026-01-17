import 'package:cloud_firestore/cloud_firestore.dart';

class Medication {
  final String name;
  final String dosage;
  final String frequency;
  final String instructions;
  final String duration;
  final String timing; // e.g., "Before meals", "After meals", "Morning", "Evening"
  final int totalQuantity;
  final int remainingQuantity;

  Medication({
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.instructions,
    required this.duration,
    required this.timing,
    required this.totalQuantity,
    this.remainingQuantity = 0,
  });

  factory Medication.fromMap(Map<String, dynamic> map) {
    return Medication(
      name: map['name'] ?? '',
      dosage: map['dosage'] ?? '',
      frequency: map['frequency'] ?? '',
      instructions: map['instructions'] ?? '',
      duration: map['duration'] ?? '',
      timing: map['timing'] ?? '',
      totalQuantity: map['totalQuantity'] ?? 0,
      remainingQuantity: map['remainingQuantity'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'instructions': instructions,
      'duration': duration,
      'timing': timing,
      'totalQuantity': totalQuantity,
      'remainingQuantity': remainingQuantity,
    };
  }

  Medication copyWith({
    String? name,
    String? dosage,
    String? frequency,
    String? instructions,
    String? duration,
    String? timing,
    int? totalQuantity,
    int? remainingQuantity,
  }) {
    return Medication(
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      instructions: instructions ?? this.instructions,
      duration: duration ?? this.duration,
      timing: timing ?? this.timing,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      remainingQuantity: remainingQuantity ?? this.remainingQuantity,
    );
  }
}

class Prescription {
  final String id;
  final String appointmentId;
  final String patientId;
  final String patientName;
  final String patientPhone;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialty;
  final String diagnosis;
  final String symptoms;
  final List<Medication> medications;
  final String generalInstructions;
  final DateTime? followUpDate;
  final String doctorNotes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Prescription({
    required this.id,
    required this.appointmentId,
    required this.patientId,
    required this.patientName,
    required this.patientPhone,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialty,
    required this.diagnosis,
    required this.symptoms,
    required this.medications,
    required this.generalInstructions,
    this.followUpDate,
    required this.doctorNotes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Prescription.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Prescription(
      id: doc.id,
      appointmentId: data['appointmentId'] ?? '',
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? '',
      patientPhone: data['patientPhone'] ?? '',
      doctorId: data['doctorId'] ?? '',
      doctorName: data['doctorName'] ?? '',
      doctorSpecialty: data['doctorSpecialty'] ?? '',
      diagnosis: data['diagnosis'] ?? '',
      symptoms: data['symptoms'] ?? '',
      medications: (data['medications'] as List<dynamic>?)
          ?.map((med) => Medication.fromMap(med as Map<String, dynamic>))
          .toList() ?? [],
      generalInstructions: data['generalInstructions'] ?? '',
      followUpDate: data['followUpDate'] != null 
          ? (data['followUpDate'] as Timestamp).toDate()
          : null,
      doctorNotes: data['doctorNotes'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'appointmentId': appointmentId,
      'patientId': patientId,
      'patientName': patientName,
      'patientPhone': patientPhone,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'doctorSpecialty': doctorSpecialty,
      'diagnosis': diagnosis,
      'symptoms': symptoms,
      'medications': medications.map((med) => med.toMap()).toList(),
      'generalInstructions': generalInstructions,
      'followUpDate': followUpDate != null ? Timestamp.fromDate(followUpDate!) : null,
      'doctorNotes': doctorNotes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Prescription copyWith({
    String? id,
    String? appointmentId,
    String? patientId,
    String? patientName,
    String? patientPhone,
    String? doctorId,
    String? doctorName,
    String? doctorSpecialty,
    String? diagnosis,
    String? symptoms,
    List<Medication>? medications,
    String? generalInstructions,
    DateTime? followUpDate,
    String? doctorNotes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Prescription(
      id: id ?? this.id,
      appointmentId: appointmentId ?? this.appointmentId,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      patientPhone: patientPhone ?? this.patientPhone,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      doctorSpecialty: doctorSpecialty ?? this.doctorSpecialty,
      diagnosis: diagnosis ?? this.diagnosis,
      symptoms: symptoms ?? this.symptoms,
      medications: medications ?? this.medications,
      generalInstructions: generalInstructions ?? this.generalInstructions,
      followUpDate: followUpDate ?? this.followUpDate,
      doctorNotes: doctorNotes ?? this.doctorNotes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class MedicationReminder {
  final String id;
  final String prescriptionId;
  final String medicationName;
  final String dosage;
  final List<DateTime> reminderTimes;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final int totalDoses;
  final int completedDoses;

  MedicationReminder({
    required this.id,
    required this.prescriptionId,
    required this.medicationName,
    required this.dosage,
    required this.reminderTimes,
    required this.startDate,
    required this.endDate,
    required this.isActive,
    required this.totalDoses,
    this.completedDoses = 0,
  });

  factory MedicationReminder.fromMap(Map<String, dynamic> map) {
    return MedicationReminder(
      id: map['id'] ?? '',
      prescriptionId: map['prescriptionId'] ?? '',
      medicationName: map['medicationName'] ?? '',
      dosage: map['dosage'] ?? '',
      reminderTimes: (map['reminderTimes'] as List<dynamic>?)
          ?.map((time) => (time as Timestamp).toDate())
          .toList() ?? [],
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: (map['endDate'] as Timestamp).toDate(),
      isActive: map['isActive'] ?? true,
      totalDoses: map['totalDoses'] ?? 0,
      completedDoses: map['completedDoses'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'prescriptionId': prescriptionId,
      'medicationName': medicationName,
      'dosage': dosage,
      'reminderTimes': reminderTimes.map((time) => Timestamp.fromDate(time)).toList(),
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'isActive': isActive,
      'totalDoses': totalDoses,
      'completedDoses': completedDoses,
    };
  }

  double get completionPercentage {
    if (totalDoses == 0) return 0.0;
    return (completedDoses / totalDoses).clamp(0.0, 1.0);
  }

  bool get isCompleted => completedDoses >= totalDoses;

  int get remainingDoses => (totalDoses - completedDoses).clamp(0, totalDoses);
}
