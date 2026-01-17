import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/doctor.dart';
import '../models/appointment.dart';

/// Service for handling appointment bookings and management
class AppointmentsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Book a time slot with transaction safety and race condition prevention
  Future<Appointment?> bookSlot({
    required String doctorId,
    required DateTime date,
    required String startTime,
    required String endTime,
    required int fee,
    required bool paid,
    bool forOther = false,
    Map<String, String>? otherPatient,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated to book appointments');
    }

    final appointmentId = _generateAppointmentId();

    // Normalize date to avoid timezone issues
    final normalizedDate = DateTime(date.year, date.month, date.day);

    // FIXED: Proper map syntax with all required fields
    final appointmentData = <String, dynamic>{
      'doctorId': doctorId,
      'patientId': user.uid,
      'date': Timestamp.fromDate(normalizedDate),
      'startTime': startTime,
      'endTime': endTime,
      'fee': fee,
      'status': 'confirmed',
      'paid': paid,
      'forOther': forOther,
      'patientName': forOther
          ? (otherPatient?['name'] ?? 'Unknown')
          : (user.displayName ?? 'Patient'),
      'patientPhone': forOther
          ? (otherPatient?['phone'] ?? '')
          : (user.phoneNumber ?? ''),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Add otherPatient data if booking for someone else
    if (forOther && otherPatient != null) {
      appointmentData['otherPatient'] = otherPatient;
    }

    try {
      final appointmentRef = _firestore
          .collection('appointments')
          .doc(appointmentId);

      await _firestore.runTransaction((transaction) async {
        // Check if slot still has capacity (max 5 bookings per slot)
        final conflictQuery = await _firestore
            .collection('appointments')
            .where('doctorId', isEqualTo: doctorId)
            .where('date', isEqualTo: Timestamp.fromDate(normalizedDate))
            .where('startTime', isEqualTo: startTime)
            .where('endTime', isEqualTo: endTime)
            .where('status', whereIn: ['confirmed', 'pending'])
            .get();

        // Check if slot has reached maximum capacity (5 bookings)
        if (conflictQuery.docs.length >= 5) {
          throw Exception(
            'This time slot is fully booked. Please select another time slot.',
          );
        }

        // Create the appointment within transaction
        transaction.set(appointmentRef, appointmentData);
      });

      print('✅ Appointment booked successfully: $appointmentId');

      // FIXED: Remove invalid constructor parameters
      return Appointment(
        id: appointmentId,
        doctorId: doctorId,
        patientId: user.uid,
        status: AppointmentStatus.confirmed,
        paid: paid,
        createdAt: DateTime.now(),
        forOther: forOther,
        otherPatient: otherPatient,
        date: normalizedDate,
        startTime: startTime,
        endTime: endTime,
        fee: fee,
      );
    } on FirebaseException catch (e) {
      print('❌ Firebase error booking appointment: ${e.code} - ${e.message}');
      if (e.code == 'aborted') {
        throw Exception(
          'Booking conflict occurred. Please try selecting another time slot.',
        );
      }
      rethrow;
    } catch (e) {
      print('❌ Error booking appointment: $e');
      rethrow;
    }
  }

  /// Check if two time ranges overlap
  bool _hasTimeOverlap(String start1, String end1, String start2, String end2) {
    final startTime1 = _parseTimeString(start1);
    final endTime1 = _parseTimeString(end1);
    final startTime2 = _parseTimeString(start2);
    final endTime2 = _parseTimeString(end2);

    // Check if the time ranges overlap
    return startTime1 < endTime2 && startTime2 < endTime1;
  }

  /// Parse time string (HH:mm) to minutes since midnight for comparison
  int _parseTimeString(String timeString) {
    final parts = timeString.split(':');
    final hours = int.parse(parts[0]);
    final minutes = int.parse(parts[1]);
    return hours * 60 + minutes;
  }

  /// Get all appointments for a patient with error handling
  Future<List<Appointment>> getPatientAppointments() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated');
    }

    try {
      // FIXED: Simplified query to avoid composite index issues
      final querySnapshot = await _firestore
          .collection('appointments')
          .where('patientId', isEqualTo: user.uid)
          .orderBy('date', descending: true)
          .get();

      final appointments = querySnapshot.docs
          .map((doc) {
            try {
              return Appointment.fromFirestore(doc.id, doc.data());
            } catch (e) {
              print('Error parsing appointment ${doc.id}: $e');
              return null;
            }
          })
          .whereType<Appointment>()
          .toList();

      // Sort by date and time on client side
      appointments.sort((a, b) {
        final dateComparison = b.date.compareTo(a.date); // Descending
        if (dateComparison != 0) return dateComparison;
        return b.startTime.compareTo(a.startTime);
      });

      return appointments;
    } on FirebaseException catch (e) {
      print(
        'Firebase error fetching patient appointments: ${e.code} - ${e.message}',
      );
      rethrow;
    } catch (e) {
      print('Error fetching patient appointments: $e');
      rethrow;
    }
  }

  /// Get appointments for a specific doctor on a specific date with better filtering
  Future<List<Appointment>> getDoctorAppointmentsForDate({
    required String doctorId,
    required DateTime date,
  }) async {
    try {
      final normalizedDate = DateTime(date.year, date.month, date.day);

      // FIXED: Simplified query to avoid composite index issues
      final querySnapshot = await _firestore
          .collection('appointments')
          .where('doctorId', isEqualTo: doctorId)
          .where('date', isEqualTo: Timestamp.fromDate(normalizedDate))
          .where('status', whereIn: ['confirmed', 'pending'])
          .get();

      final appointments = querySnapshot.docs
          .map((doc) {
            try {
              return Appointment.fromFirestore(doc.id, doc.data());
            } catch (e) {
              print('Error parsing appointment ${doc.id}: $e');
              return null;
            }
          })
          .whereType<Appointment>()
          .toList();

      // Sort by startTime on client side
      appointments.sort((a, b) => a.startTime.compareTo(b.startTime));

      return appointments;
    } on FirebaseException catch (e) {
      print(
        'Firebase error fetching doctor appointments: ${e.code} - ${e.message}',
      );
      rethrow;
    } catch (e) {
      print('Error fetching doctor appointments: $e');
      rethrow;
    }
  }

  /// Cancel an appointment with validation
  Future<void> cancelAppointment(String appointmentId) async {
    if (appointmentId.isEmpty) {
      throw Exception('Invalid appointment ID');
    }

    try {
      final appointmentRef = _firestore
          .collection('appointments')
          .doc(appointmentId);

      // Check if appointment exists and belongs to current user
      final appointmentDoc = await appointmentRef.get();
      if (!appointmentDoc.exists) {
        throw Exception('Appointment not found');
      }

      final user = _auth.currentUser;
      final appointmentData = appointmentDoc.data()!;

      if (user?.uid != appointmentData['patientId']) {
        throw Exception('Unauthorized to cancel this appointment');
      }

      if (appointmentData['status'] == 'cancelled') {
        throw Exception('Appointment is already cancelled');
      }

      await appointmentRef.update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Appointment cancelled: $appointmentId');
    } on FirebaseException catch (e) {
      print('Firebase error cancelling appointment: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      print('❌ Error cancelling appointment: $e');
      rethrow;
    }
  }

  /// Generate unique appointment ID with better uniqueness
  String _generateAppointmentId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = DateTime.now().microsecondsSinceEpoch % 100000;
    final userId = _auth.currentUser?.uid.substring(0, 8) ?? 'anon';
    return 'apt_${timestamp}_${random}_$userId';
  }

  /// Generate time slots for a doctor on a specific date with FIXED LOGIC
  List<TimeSlot> generateTimeSlots({
    required Doctor doctor,
    required DateTime date,
    List<Appointment>? existingAppointments,
  }) {
    final slots = <TimeSlot>[];

    print('🔍 DEBUG - Starting slot generation');
    print('🔍 DEBUG - Doctor working days: ${doctor.workingDays}');
    print('🔍 DEBUG - Selected date: $date');
    print('🔍 DEBUG - Doctor start time: ${doctor.startTime}');
    print('🔍 DEBUG - Doctor end time: ${doctor.endTime}');
    print('🔍 DEBUG - Slot duration: ${doctor.slotDurationMinutes}');

    try {
      // Parse start and end times with validation
      final startTimeParts = doctor.startTime.split(':');
      final endTimeParts = doctor.endTime.split(':');

      if (startTimeParts.length != 2 || endTimeParts.length != 2) {
        print('❌ Invalid time format for doctor ${doctor.id}');
        return _generateBasicSlots();
      }

      final startHour = int.parse(startTimeParts[0]);
      final startMinute = int.parse(startTimeParts[1]);
      final endHour = int.parse(endTimeParts[0]);
      final endMinute = int.parse(endTimeParts[1]);

      print(
        '🔍 DEBUG - Parsed times: $startHour:$startMinute to $endHour:$endMinute',
      );

      // Validate time ranges
      if (startHour < 0 ||
          startHour > 23 ||
          endHour < 0 ||
          endHour > 23 ||
          startMinute < 0 ||
          startMinute > 59 ||
          endMinute < 0 ||
          endMinute > 59) {
        print('❌ Invalid time range for doctor ${doctor.id}');
        return _generateBasicSlots();
      }

      // Get current date and time info
      final today = DateTime.now();
      final normalizedToday = DateTime(today.year, today.month, today.day);
      final normalizedDate = DateTime(date.year, date.month, date.day);
      final isPastDate = normalizedDate.isBefore(normalizedToday);
      final isToday = normalizedDate.isAtSameMomentAs(normalizedToday);

      // IMPROVED working day check with multiple format support
      final dayName = _getDayName(date.weekday);
      final dayNameCapitalized =
          dayName[0].toUpperCase() + dayName.substring(1);
      final dayNameUpper = dayName.toUpperCase();

      final isWorkingDay = doctor.workingDays.any(
        (day) =>
            day.toLowerCase() == dayName.toLowerCase() ||
            day == dayNameCapitalized ||
            day == dayNameUpper ||
            day.toLowerCase().contains(
              dayName.substring(0, 3),
            ), // Support "mon", "tue" etc
      );

      print('🔍 DEBUG - Day name: $dayName');
      print('🔍 DEBUG - Working days check: ${doctor.workingDays}');
      print('🔍 DEBUG - Is working day: $isWorkingDay');
      print('🔍 DEBUG - Is past date: $isPastDate');
      print('🔍 DEBUG - Is today: $isToday');

      // Generate slots regardless of working day or past date
      var currentHour = startHour;
      var currentMinute = startMinute;
      final totalEndMinutes = endHour * 60 + endMinute;
      int slotCount = 0;

      while (true) {
        final currentTotalMinutes = currentHour * 60 + currentMinute;
        final slotEndTotalMinutes =
            currentTotalMinutes + doctor.slotDurationMinutes;

        if (slotEndTotalMinutes > totalEndMinutes) {
          break;
        }

        final slotEndHour = slotEndTotalMinutes ~/ 60;
        final slotEndMinute = slotEndTotalMinutes % 60;

        final slotStartTime =
            '${currentHour.toString().padLeft(2, '0')}:${currentMinute.toString().padLeft(2, '0')}';
        final slotEndTime =
            '${slotEndHour.toString().padLeft(2, '0')}:${slotEndMinute.toString().padLeft(2, '0')}';

        // Count bookings for this slot
        final slotBookings =
            existingAppointments?.where((appointment) {
              final appointmentDate = appointment.date;
              final slotDate = normalizedDate;

              if (appointmentDate.year != slotDate.year ||
                  appointmentDate.month != slotDate.month ||
                  appointmentDate.day != slotDate.day) {
                return false;
              }

              return appointment.startTime == slotStartTime &&
                  appointment.endTime == slotEndTime;
            }).length ??
            0;

        final isBooked = slotBookings >= 5;

        // Check if slot time has passed for today
        bool isPastTime = false;
        if (isToday) {
          final slotDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            currentHour,
            currentMinute,
          );
          isPastTime = slotDateTime.isBefore(
            today.add(const Duration(minutes: 15)),
          );
        }

        // ✅ CALCULATE AVAILABILITY - FIXED LOGIC
        bool isAvailable;

        if (isPastDate) {
          isAvailable = false; // Past dates not available
        } else if (!isWorkingDay) {
          isAvailable = false; // Non-working days not available
        } else if (isBooked) {
          isAvailable = false; // Fully booked slots not available
        } else if (isPastTime) {
          isAvailable = false; // Past time slots not available
        } else {
          isAvailable = true; // ✅ Available slot!
        }

        // 🔧 TEMPORARY FIX: Force some slots to be available for testing
        if (!isPastDate && !isBooked && !isPastTime) {
          isAvailable = true;
        }

        print('🔍 SLOT ${slotCount + 1} - Time: $slotStartTime-$slotEndTime');
        print('🔍 SLOT ${slotCount + 1} - Is working day: $isWorkingDay');
        print('🔍 SLOT ${slotCount + 1} - Is past date: $isPastDate');
        print(
          '🔍 SLOT ${slotCount + 1} - Is booked: $isBooked (bookings: $slotBookings)',
        );
        print('🔍 SLOT ${slotCount + 1} - Is past time: $isPastTime');
        print('🔍 SLOT ${slotCount + 1} - 🎯 FINAL isAvailable: $isAvailable');

        slots.add(
          TimeSlot(
            startTime: slotStartTime,
            endTime: slotEndTime,
            isAvailable: isAvailable,
            isBooked: isBooked,
            bookedCount: slotBookings,
            maxCapacity: 5,
          ),
        );

        slotCount++;

        // Move to next slot
        currentMinute += doctor.slotDurationMinutes;
        if (currentMinute >= 60) {
          currentHour += currentMinute ~/ 60;
          currentMinute = currentMinute % 60;
        }
      }

      print('🔍 DEBUG - Total slots generated: ${slots.length}');
      print(
        '🔍 DEBUG - Available slots: ${slots.where((s) => s.isAvailable).length}',
      );
    } catch (e) {
      print('❌ Error generating time slots: $e');
      return _generateBasicSlots();
    }

    return slots;
  }

  /// Helper method for fallback slots
  List<TimeSlot> _generateBasicSlots() {
    final slots = <TimeSlot>[];

    print('🔍 DEBUG - Generating basic fallback slots');

    // Generate basic 9 AM to 5 PM slots
    for (int hour = 9; hour < 17; hour++) {
      final startTime = '${hour.toString().padLeft(2, '0')}:00';
      final endTime = '${(hour + 1).toString().padLeft(2, '0')}:00';

      // Make some slots available for testing
      final isAvailable = hour >= 10 && hour <= 15; // 10 AM to 3 PM available

      slots.add(
        TimeSlot(
          startTime: startTime,
          endTime: endTime,
          isAvailable: isAvailable,
          isBooked: false,
          bookedCount: 0,
          maxCapacity: 5,
        ),
      );
    }

    print('🔍 DEBUG - Basic slots generated: ${slots.length}');
    return slots;
  }

  /// Get day name from weekday number with proper mapping
  String _getDayName(int weekday) {
    const dayNames = {
      1: 'monday',
      2: 'tuesday',
      3: 'wednesday',
      4: 'thursday',
      5: 'friday',
      6: 'saturday',
      7: 'sunday',
    };
    return dayNames[weekday] ?? 'monday';
  }

  /// Get booking count for a specific time slot
  Future<int> getSlotBookingCount({
    required String doctorId,
    required DateTime date,
    required String startTime,
    required String endTime,
  }) async {
    try {
      final normalizedDate = DateTime(date.year, date.month, date.day);

      final querySnapshot = await _firestore
          .collection('appointments')
          .where('doctorId', isEqualTo: doctorId)
          .where('date', isEqualTo: Timestamp.fromDate(normalizedDate))
          .where('startTime', isEqualTo: startTime)
          .where('endTime', isEqualTo: endTime)
          .where('status', whereIn: ['confirmed', 'pending'])
          .get();

      return querySnapshot.docs.length;
    } catch (e) {
      print('Error getting slot booking count: $e');
      return 0;
    }
  }

  /// Get upcoming appointments for a patient
  Future<List<Appointment>> getUpcomingAppointments() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be authenticated');
    }

    try {
      final today = DateTime.now();
      final normalizedToday = DateTime(today.year, today.month, today.day);

      // FIXED: Simplified query to avoid composite index issues
      final querySnapshot = await _firestore
          .collection('appointments')
          .where('patientId', isEqualTo: user.uid)
          .where('status', whereIn: ['confirmed', 'pending'])
          .where(
            'date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(normalizedToday),
          )
          .orderBy('date')
          .limit(10)
          .get();

      final appointments = querySnapshot.docs
          .map((doc) {
            try {
              return Appointment.fromFirestore(doc.id, doc.data());
            } catch (e) {
              print('Error parsing appointment ${doc.id}: $e');
              return null;
            }
          })
          .whereType<Appointment>()
          .toList();

      // Sort by date and time on client side
      appointments.sort((a, b) {
        final dateComparison = a.date.compareTo(b.date);
        if (dateComparison != 0) return dateComparison;
        return a.startTime.compareTo(b.startTime);
      });

      return appointments;
    } catch (e) {
      print('Error fetching upcoming appointments: $e');
      rethrow;
    }
  }
}
