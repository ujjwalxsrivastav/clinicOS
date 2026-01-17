import 'package:cloud_firestore/cloud_firestore.dart';

/// Appointment status enum
enum AppointmentStatus { pending, confirmed, cancelled, completed }

/// Appointment model representing a booking
class Appointment {
  final String id;
  final String doctorId;
  final String patientId;
  final DateTime date;
  final String startTime;
  final String endTime;
  final int fee;
  final AppointmentStatus status;
  final bool paid;
  final String? cancelledAt;
  final String? cancelReason;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool forOther;
  final Map<String, String>? otherPatient; // name, sex, phone, email

  Appointment({
    required this.id,
    required this.doctorId,
    required this.patientId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.fee,
    required this.status,
    required this.paid,
    this.cancelledAt,
    this.cancelReason,
    this.createdAt,
    this.updatedAt,
    this.forOther = false,
    this.otherPatient,
  });

  /// Create Appointment from Firestore document
  factory Appointment.fromFirestore(String id, Map<String, dynamic> data) {
    return Appointment(
      id: id,
      doctorId: data['doctorId'] as String? ?? '',
      patientId: data['patientId'] as String? ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      startTime: data['startTime'] as String? ?? '',
      endTime: data['endTime'] as String? ?? '',
      fee: _parseIntSafely(data['fee']),
      status: _parseStatus(data['status'] as String?),
      paid: data['paid'] as bool? ?? false,
      cancelledAt: data['cancelledAt'] as String?,
      cancelReason: data['cancelReason'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      forOther: data['forOther'] as bool? ?? false,
      otherPatient: data['otherPatient'] != null 
          ? Map<String, String>.from(data['otherPatient'] as Map)
          : null,
    );
  }

  /// Convert Appointment to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'doctorId': doctorId,
      'patientId': patientId,
      'date': Timestamp.fromDate(date),
      'startTime': startTime,
      'endTime': endTime,
      'fee': fee,
      'status': status.name,
      'paid': paid,
      'cancelledAt': cancelledAt,
      'cancelReason': cancelReason,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'forOther': forOther,
      'otherPatient': otherPatient,
    };
  }

  /// Get formatted date string (YYYY-MM-DD)
  String get formattedDate {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Get user-friendly formatted date
  String get displayDate {
    final months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month]} ${date.year}';
  }

  /// Get formatted time range
  String get formattedTimeRange {
    return '$startTime - $endTime';
  }

  /// Get formatted status with proper capitalization
  String get formattedStatus {
    switch (status) {
      case AppointmentStatus.pending:
        return 'Pending';
      case AppointmentStatus.confirmed:
        return 'Confirmed';
      case AppointmentStatus.cancelled:
        return 'Cancelled';
      case AppointmentStatus.completed:
        return 'Completed';
    }
  }

  /// Get status color for UI representation
  String get statusColor {
    switch (status) {
      case AppointmentStatus.pending:
        return 'orange';
      case AppointmentStatus.confirmed:
        return 'green';
      case AppointmentStatus.cancelled:
        return 'red';
      case AppointmentStatus.completed:
        return 'blue';
    }
  }

  /// Check if appointment is upcoming
  bool get isUpcoming {
    final now = DateTime.now();
    final appointmentDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(startTime.split(':')[0]),
      int.parse(startTime.split(':')[1]),
    );
    return appointmentDateTime.isAfter(now) &&
        (status == AppointmentStatus.confirmed ||
            status == AppointmentStatus.pending);
  }

  /// Check if appointment is today
  bool get isToday {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  /// Check if appointment can be cancelled
  bool get canBeCancelled {
    if (status == AppointmentStatus.cancelled ||
        status == AppointmentStatus.completed) {
      return false;
    }

    // Can't cancel if appointment is within 2 hours
    final now = DateTime.now();
    final appointmentDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(startTime.split(':')[0]),
      int.parse(startTime.split(':')[1]),
    );

    return appointmentDateTime.difference(now).inHours > 2;
  }

  /// Get patient name for display (self or other)
  String get patientName {
    if (forOther && otherPatient != null && otherPatient!['name'] != null) {
      return otherPatient!['name']!;
    }
    return 'Self';
  }

  /// Get patient sex for display
  String get patientSex {
    if (forOther && otherPatient != null && otherPatient!['sex'] != null) {
      return otherPatient!['sex']!;
    }
    return 'Not specified';
  }

  /// Get patient phone for display
  String get patientPhone {
    if (forOther && otherPatient != null && otherPatient!['phone'] != null) {
      return otherPatient!['phone']!;
    }
    return 'Not available';
  }

  /// Get patient email for display
  String get patientEmail {
    if (forOther && otherPatient != null && otherPatient!['email'] != null) {
      return otherPatient!['email']!;
    }
    return 'Not available';
  }

  /// Copy with optional parameters
  Appointment copyWith({
    String? id,
    String? doctorId,
    String? patientId,
    DateTime? date,
    String? startTime,
    String? endTime,
    int? fee,
    AppointmentStatus? status,
    bool? paid,
    String? cancelledAt,
    String? cancelReason,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? forOther,
    Map<String, String>? otherPatient,
  }) {
    return Appointment(
      id: id ?? this.id,
      doctorId: doctorId ?? this.doctorId,
      patientId: patientId ?? this.patientId,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      fee: fee ?? this.fee,
      status: status ?? this.status,
      paid: paid ?? this.paid,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancelReason: cancelReason ?? this.cancelReason,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      forOther: forOther ?? this.forOther,
      otherPatient: otherPatient ?? this.otherPatient,
    );
  }

  /// Override toString for debugging
  @override
  String toString() {
    return 'Appointment{id: $id, doctorId: $doctorId, date: $formattedDate, time: $formattedTimeRange, status: ${status.name}}';
  }

  /// Override equality operator
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Appointment && other.id == id;
  }

  /// Override hashCode
  @override
  int get hashCode => id.hashCode;

  /// Helper method to parse status from string safely
  static AppointmentStatus _parseStatus(String? status) {
    if (status == null) return AppointmentStatus.pending;

    switch (status.toLowerCase()) {
      case 'pending':
        return AppointmentStatus.pending;
      case 'confirmed':
        return AppointmentStatus.confirmed;
      case 'cancelled':
        return AppointmentStatus.cancelled;
      case 'completed':
        return AppointmentStatus.completed;
      default:
        return AppointmentStatus.pending;
    }
  }

  /// Helper method to safely parse integer values
  static int _parseIntSafely(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      return int.tryParse(value) ?? 0;
    }
    return 0;
  }

  /// Helper method to convert time string to minutes since midnight
  static int _parseTimeToMinutes(String timeString) {
    try {
      final parts = timeString.split(':');
      if (parts.length != 2) return 0;
      final hours = int.parse(parts[0]);
      final minutes = int.parse(parts[1]);
      return hours * 60 + minutes;
    } catch (e) {
      return 0;
    }
  }
}

/// Time slot model for slot picker
class TimeSlot {
  final String startTime;
  final String endTime;
  final bool isAvailable;
  final bool isBooked;
  final int bookedCount;
  final int maxCapacity;
  final String? reason; // Reason why slot is unavailable

  TimeSlot({
    required this.startTime,
    required this.endTime,
    this.isAvailable = true,
    this.isBooked = false,
    this.bookedCount = 0,
    this.maxCapacity = 5,
    this.reason,
  });

  /// Get formatted time range
  String get formattedTimeRange {
    return '$startTime - $endTime';
  }

  /// Get display time in 12-hour format
  String get displayTimeRange {
    return '${_formatTo12Hour(startTime)} - ${_formatTo12Hour(endTime)}';
  }

  /// Get slot duration in minutes
  int get durationMinutes {
    final start = _parseTimeToMinutes(startTime);
    final end = _parseTimeToMinutes(endTime);
    return end - start;
  }

  /// Check if this is a morning slot
  bool get isMorningSlot {
    final hour = int.parse(startTime.split(':')[0]);
    return hour < 12;
  }

  /// Check if this is an afternoon slot
  bool get isAfternoonSlot {
    final hour = int.parse(startTime.split(':')[0]);
    return hour >= 12 && hour < 17;
  }

  /// Check if this is an evening slot
  bool get isEveningSlot {
    final hour = int.parse(startTime.split(':')[0]);
    return hour >= 17;
  }

  /// Check if slot is fully booked
  bool get isFullyBooked {
    return bookedCount >= maxCapacity;
  }

  /// Get remaining capacity
  int get remainingCapacity {
    return maxCapacity - bookedCount;
  }

  /// Copy with optional parameters
  TimeSlot copyWith({
    String? startTime,
    String? endTime,
    bool? isAvailable,
    bool? isBooked,
    int? bookedCount,
    int? maxCapacity,
    String? reason,
  }) {
    return TimeSlot(
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isAvailable: isAvailable ?? this.isAvailable,
      isBooked: isBooked ?? this.isBooked,
      bookedCount: bookedCount ?? this.bookedCount,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      reason: reason ?? this.reason,
    );
  }

  /// Override toString for debugging
  @override
  String toString() {
    return 'TimeSlot{time: $formattedTimeRange, available: $isAvailable, booked: $isBooked, count: $bookedCount/$maxCapacity}';
  }

  /// Override equality operator
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TimeSlot &&
        other.startTime == startTime &&
        other.endTime == endTime;
  }

  /// Override hashCode
  @override
  int get hashCode => startTime.hashCode ^ endTime.hashCode;

  /// Helper method to format time to 12-hour format
  static String _formatTo12Hour(String time24) {
    try {
      final parts = time24.split(':');
      if (parts.length != 2) return time24;

      final hour24 = int.parse(parts[0]);
      final minutes = parts[1];

      if (hour24 == 0) {
        return '12:$minutes AM';
      } else if (hour24 < 12) {
        return '$hour24:$minutes AM';
      } else if (hour24 == 12) {
        return '12:$minutes PM';
      } else {
        return '${hour24 - 12}:$minutes PM';
      }
    } catch (e) {
      return time24;
    }
  }

  /// Helper method to convert time string to minutes since midnight
  static int _parseTimeToMinutes(String timeString) {
    try {
      final parts = timeString.split(':');
      if (parts.length != 2) return 0;
      final hours = int.parse(parts[0]);
      final minutes = int.parse(parts[1]);
      return hours * 60 + minutes;
    } catch (e) {
      return 0;
    }
  }
}
