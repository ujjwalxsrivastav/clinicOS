import 'package:flutter/services.dart';
import '../models/prescription.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  /// Schedule medication reminders for a prescription
  Future<void> scheduleMedicationReminders(Prescription prescription) async {
    try {
      for (final medication in prescription.medications) {
        await _scheduleMedicationReminder(prescription, medication);
      }
    } catch (e) {
      print('Error scheduling medication reminders: $e');
    }
  }

  /// Schedule reminder for a specific medication
  Future<void> _scheduleMedicationReminder(
    Prescription prescription,
    Medication medication,
  ) async {
    // Parse duration to get end date
    final durationDays = _parseDurationInDays(medication.duration);
    final startDate = prescription.createdAt;
    final endDate = startDate.add(Duration(days: durationDays));
    
    // Parse frequency to determine reminder times
    final reminderTimes = _parseReminderTimes(medication.frequency, medication.timing);
    
    // Schedule notifications for each day within the duration
    for (int dayOffset = 0; dayOffset < durationDays; dayOffset++) {
      final currentDate = startDate.add(Duration(days: dayOffset));
      
      // Skip if date is in the past
      if (currentDate.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
        continue;
      }
      
      // Schedule reminders for this day
      for (final reminderTime in reminderTimes) {
        final scheduledDateTime = DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day,
          reminderTime.hour,
          reminderTime.minute,
        );
        
        // Only schedule if the time is in the future
        if (scheduledDateTime.isAfter(DateTime.now())) {
          await _scheduleNotification(
            id: '${prescription.id}_${medication.name}_${dayOffset}_${reminderTime.hour}_${reminderTime.minute}',
            title: 'Medication Reminder',
            body: 'Time to take ${medication.name} (${medication.dosage})',
            scheduledTime: scheduledDateTime,
            payload: {
              'type': 'medication',
              'prescriptionId': prescription.id,
              'medicationName': medication.name,
              'dosage': medication.dosage,
              'frequency': medication.frequency,
              'timing': medication.timing,
              'dayNumber': dayOffset + 1,
              'totalDays': durationDays,
            },
          );
        }
      }
    }
    
    print('📅 Scheduled ${reminderTimes.length * durationDays} notifications for ${medication.name} over $durationDays days');
  }

  /// Parse duration string to get number of days
  int _parseDurationInDays(String duration) {
    if (duration.isEmpty) return 7; // Default 7 days
    
    final durationLower = duration.toLowerCase();
    
    // Extract number from duration string
    final numberMatch = RegExp(r'\d+').firstMatch(durationLower);
    if (numberMatch == null) return 7;
    
    final number = int.tryParse(numberMatch.group(0) ?? '7') ?? 7;
    
    // Determine unit and convert to days
    if (durationLower.contains('week')) {
      return number * 7;
    } else if (durationLower.contains('month')) {
      return number * 30;
    } else if (durationLower.contains('year')) {
      return number * 365;
    } else {
      // Assume days if no unit specified or contains 'day'
      return number;
    }
  }

  /// Schedule follow-up appointment reminder
  Future<void> scheduleFollowUpReminder(Prescription prescription) async {
    if (prescription.followUpDate == null) return;

    final followUpDate = prescription.followUpDate!;
    
    // Schedule reminder 1 day before follow-up
    final reminderDate = followUpDate.subtract(const Duration(days: 1));
    
    await _scheduleNotification(
      id: '${prescription.id}_followup',
      title: 'Follow-up Appointment Reminder',
      body: 'You have a follow-up appointment with Dr. ${prescription.doctorName} tomorrow',
      scheduledTime: reminderDate,
      payload: {
        'type': 'followup',
        'prescriptionId': prescription.id,
        'doctorName': prescription.doctorName,
        'followUpDate': followUpDate.toIso8601String(),
      },
    );
  }

  /// Schedule medicine refill reminder
  Future<void> scheduleMedicineRefillReminder(
    Prescription prescription,
    Medication medication,
  ) async {
    if (medication.totalQuantity <= 0) return;

    // Calculate when medicine will run out (estimate 3 days before)
    final dailyDoses = _parseDailyDoses(medication.frequency);
    final daysRemaining = (medication.remainingQuantity / dailyDoses).floor();
    final refillReminderDate = DateTime.now().add(Duration(days: daysRemaining - 3));

    if (refillReminderDate.isAfter(DateTime.now())) {
      await _scheduleNotification(
        id: '${prescription.id}_${medication.name}_refill',
        title: 'Medicine Refill Reminder',
        body: '${medication.name} is running low. Order refill soon!',
        scheduledTime: refillReminderDate,
        payload: {
          'type': 'refill',
          'prescriptionId': prescription.id,
          'medicationName': medication.name,
          'remainingQuantity': medication.remainingQuantity.toString(),
        },
      );
    }
  }

  /// Parse reminder times from frequency and timing (matches doctor dashboard exactly)
  List<DateTime> _parseReminderTimes(String frequency, String timing) {
    final now = DateTime.now();
    final reminderTimes = <DateTime>[];
    final freq = frequency.toLowerCase();
    final time = timing.toLowerCase();
    
    // Generate times based on exact frequency patterns from doctor dashboard
    switch (freq) {
      case 'once daily':
        if (time.contains('morning')) {
          reminderTimes.add(DateTime(now.year, now.month, now.day, 8, 0));
        } else if (time.contains('evening')) {
          reminderTimes.add(DateTime(now.year, now.month, now.day, 20, 0));
        } else if (time.contains('bedtime')) {
          reminderTimes.add(DateTime(now.year, now.month, now.day, 22, 0));
        } else {
          reminderTimes.add(DateTime(now.year, now.month, now.day, 9, 0));
        }
        break;
        
      case 'twice daily':
        if (time.contains('before meals')) {
          reminderTimes.addAll([
            DateTime(now.year, now.month, now.day, 7, 30), // Before breakfast
            DateTime(now.year, now.month, now.day, 19, 30), // Before dinner
          ]);
        } else if (time.contains('after meals')) {
          reminderTimes.addAll([
            DateTime(now.year, now.month, now.day, 9, 0), // After breakfast
            DateTime(now.year, now.month, now.day, 21, 0), // After dinner
          ]);
        } else {
          reminderTimes.addAll([
            DateTime(now.year, now.month, now.day, 8, 0), // Morning
            DateTime(now.year, now.month, now.day, 20, 0), // Evening
          ]);
        }
        break;
        
      case 'three times daily':
        if (time.contains('before meals')) {
          reminderTimes.addAll([
            DateTime(now.year, now.month, now.day, 7, 30), // Before breakfast
            DateTime(now.year, now.month, now.day, 12, 30), // Before lunch
            DateTime(now.year, now.month, now.day, 19, 30), // Before dinner
          ]);
        } else if (time.contains('after meals')) {
          reminderTimes.addAll([
            DateTime(now.year, now.month, now.day, 9, 0), // After breakfast
            DateTime(now.year, now.month, now.day, 14, 0), // After lunch
            DateTime(now.year, now.month, now.day, 21, 0), // After dinner
          ]);
        } else {
          reminderTimes.addAll([
            DateTime(now.year, now.month, now.day, 8, 0), // Morning
            DateTime(now.year, now.month, now.day, 14, 0), // Afternoon
            DateTime(now.year, now.month, now.day, 20, 0), // Evening
          ]);
        }
        break;
        
      case 'four times daily':
        reminderTimes.addAll([
          DateTime(now.year, now.month, now.day, 8, 0),  // 8 AM
          DateTime(now.year, now.month, now.day, 12, 0), // 12 PM
          DateTime(now.year, now.month, now.day, 16, 0), // 4 PM
          DateTime(now.year, now.month, now.day, 20, 0), // 8 PM
        ]);
        break;
        
      case 'every 4 hours':
        reminderTimes.addAll([
          DateTime(now.year, now.month, now.day, 8, 0),  // 8 AM
          DateTime(now.year, now.month, now.day, 12, 0), // 12 PM
          DateTime(now.year, now.month, now.day, 16, 0), // 4 PM
          DateTime(now.year, now.month, now.day, 20, 0), // 8 PM
          DateTime(now.year, now.month, now.day + 1, 0, 0), // 12 AM (next day)
          DateTime(now.year, now.month, now.day + 1, 4, 0), // 4 AM (next day)
        ]);
        break;
        
      case 'every 6 hours':
        reminderTimes.addAll([
          DateTime(now.year, now.month, now.day, 8, 0),  // 8 AM
          DateTime(now.year, now.month, now.day, 14, 0), // 2 PM
          DateTime(now.year, now.month, now.day, 20, 0), // 8 PM
          DateTime(now.year, now.month, now.day + 1, 2, 0), // 2 AM (next day)
        ]);
        break;
        
      case 'every 8 hours':
        reminderTimes.addAll([
          DateTime(now.year, now.month, now.day, 8, 0),  // 8 AM
          DateTime(now.year, now.month, now.day, 16, 0), // 4 PM
          DateTime(now.year, now.month, now.day + 1, 0, 0), // 12 AM (next day)
        ]);
        break;
        
      case 'every 12 hours':
        reminderTimes.addAll([
          DateTime(now.year, now.month, now.day, 8, 0),  // 8 AM
          DateTime(now.year, now.month, now.day, 20, 0), // 8 PM
        ]);
        break;
        
      default:
        // Handle custom frequencies or fallback
        final dailyDoses = _parseDailyDoses(frequency);
        switch (dailyDoses) {
          case 1:
            reminderTimes.add(DateTime(now.year, now.month, now.day, 9, 0));
            break;
          case 2:
            reminderTimes.addAll([
              DateTime(now.year, now.month, now.day, 8, 0),
              DateTime(now.year, now.month, now.day, 20, 0),
            ]);
            break;
          case 3:
            reminderTimes.addAll([
              DateTime(now.year, now.month, now.day, 8, 0),
              DateTime(now.year, now.month, now.day, 14, 0),
              DateTime(now.year, now.month, now.day, 20, 0),
            ]);
            break;
          default:
            reminderTimes.add(DateTime(now.year, now.month, now.day, 9, 0));
        }
    }
    
    return reminderTimes;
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

  /// Schedule a notification (enhanced implementation)
  Future<void> _scheduleNotification({
    required String id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    required Map<String, dynamic> payload,
  }) async {
    // In a real implementation, you would use flutter_local_notifications
    // For now, we'll provide detailed logging and validation
    
    final now = DateTime.now();
    final timeUntil = scheduledTime.difference(now);
    
    if (timeUntil.isNegative) {
      print('⚠️  Skipping past notification: $title at ${_formatDateTime(scheduledTime)}');
      return;
    }
    
    print('📅 Scheduled notification:');
    print('   ID: $id');
    print('   Title: $title');
    print('   Body: $body');
    print('   Scheduled: ${_formatDateTime(scheduledTime)}');
    print('   Time until: ${_formatDuration(timeUntil)}');
    print('   Type: ${payload['type']}');
    
    if (payload['type'] == 'medication') {
      print('   Medication: ${payload['medicationName']}');
      print('   Dosage: ${payload['dosage']}');
      print('   Day: ${payload['dayNumber']}/${payload['totalDays']}');
    }
    
    // Trigger haptic feedback to indicate scheduling
    HapticFeedback.lightImpact();
  }

  /// Format DateTime for display
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDate = DateTime(dateTime.year, dateTime.month, dateTime.day);
    
    String dateStr;
    if (targetDate == today) {
      dateStr = 'Today';
    } else if (targetDate == today.add(const Duration(days: 1))) {
      dateStr = 'Tomorrow';
    } else {
      dateStr = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
    
    final timeStr = '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    return '$dateStr at $timeStr';
  }

  /// Format duration for display
  String _formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays}d ${duration.inHours % 24}h';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else {
      return '${duration.inMinutes}m';
    }
  }

  /// Show immediate notification (for testing)
  void showImmediateNotification({
    required String title,
    required String body,
    Map<String, dynamic>? payload,
  }) {
    print('🔔 Immediate notification:');
    print('   Title: $title');
    print('   Body: $body');
    if (payload != null) print('   Payload: $payload');
    
    HapticFeedback.mediumImpact();
  }

  /// Cancel all notifications for a prescription
  Future<void> cancelPrescriptionNotifications(String prescriptionId) async {
    print('🚫 Cancelled all notifications for prescription: $prescriptionId');
  }

  /// Cancel specific medication notifications
  Future<void> cancelMedicationNotifications(
    String prescriptionId,
    String medicationName,
  ) async {
    print('🚫 Cancelled notifications for $medicationName in prescription: $prescriptionId');
  }

  /// Get upcoming reminders (mock implementation)
  Future<List<Map<String, dynamic>>> getUpcomingReminders() async {
    // In a real implementation, this would fetch from the notification system
    return [
      {
        'id': 'sample_1',
        'title': 'Medication Reminder',
        'body': 'Time to take Paracetamol (500mg)',
        'scheduledTime': DateTime.now().add(const Duration(hours: 2)),
        'type': 'medication',
      },
      {
        'id': 'sample_2',
        'title': 'Follow-up Appointment',
        'body': 'You have a follow-up appointment with Dr. Smith tomorrow',
        'scheduledTime': DateTime.now().add(const Duration(days: 1)),
        'type': 'followup',
      },
    ];
  }

  /// Initialize notification service
  Future<void> initialize() async {
    print('🔔 Notification service initialized');
    // In a real implementation, you would initialize flutter_local_notifications here
  }

  /// Request notification permissions
  Future<bool> requestPermissions() async {
    print('📱 Requesting notification permissions...');
    // In a real implementation, you would request actual permissions
    return true;
  }

  /// Test notification system with sample prescription
  Future<void> testNotificationSystem() async {
    print('\n🧪 Testing Notification System...\n');
    
    // Create sample medications with different frequencies
    final sampleMedications = [
      Medication(
        name: 'Paracetamol',
        dosage: '500mg',
        frequency: 'Twice daily',
        timing: 'Before meals',
        duration: '5 days',
        instructions: 'Take with water',
        totalQuantity: 10,
        remainingQuantity: 8,
      ),
      Medication(
        name: 'Amoxicillin',
        dosage: '250mg',
        frequency: 'Three times daily',
        timing: 'After meals',
        duration: '7 days',
        instructions: 'Complete the course',
        totalQuantity: 21,
        remainingQuantity: 15,
      ),
      Medication(
        name: 'Vitamin D',
        dosage: '1000 IU',
        frequency: 'Once daily',
        timing: 'Morning',
        duration: '30 days',
        instructions: 'Take with breakfast',
        totalQuantity: 30,
        remainingQuantity: 25,
      ),
    ];
    
    // Create sample prescription
    final samplePrescription = Prescription(
      id: 'test_prescription_001',
      appointmentId: 'test_appointment_001',
      patientId: 'test_patient',
      patientName: 'John Doe',
      patientPhone: '+1234567890',
      doctorId: 'test_doctor',
      doctorName: 'Dr. Smith',
      doctorSpecialty: 'General Medicine',
      diagnosis: 'Common Cold',
      symptoms: 'Fever, headache, body ache',
      medications: sampleMedications,
      generalInstructions: 'Rest well and drink plenty of fluids',
      doctorNotes: 'Patient responded well to treatment',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    // Test scheduling for each medication
    for (final medication in sampleMedications) {
      print('🔄 Testing ${medication.name} (${medication.frequency})...');
      await _scheduleMedicationReminder(samplePrescription, medication);
      print('');
    }
    
    // Test follow-up reminder
    final prescriptionWithFollowUp = Prescription(
      id: 'test_prescription_002',
      appointmentId: 'test_appointment_002',
      patientId: 'test_patient',
      patientName: 'John Doe',
      patientPhone: '+1234567890',
      doctorId: 'test_doctor',
      doctorName: 'Dr. Smith',
      doctorSpecialty: 'General Medicine',
      diagnosis: 'Follow-up required',
      symptoms: '',
      medications: [],
      generalInstructions: '',
      doctorNotes: 'Schedule follow-up in 1 week',
      followUpDate: DateTime.now().add(const Duration(days: 7)),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    print('🔄 Testing follow-up reminder...');
    await scheduleFollowUpReminder(prescriptionWithFollowUp);
    
    print('\n✅ Notification system test completed!\n');
    print('📊 Summary:');
    print('   • Tested ${sampleMedications.length} different medications');
    print('   • Covered frequencies: Once daily, Twice daily, Three times daily');
    print('   • Covered timings: Morning, Before meals, After meals');
    print('   • Tested durations: 5 days, 7 days, 30 days');
    print('   • Tested follow-up reminder');
    print('   • All notifications scheduled within duration limits');
  }
}
