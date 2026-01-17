class TimeSlot {
  final String startTime;
  final String endTime;
  final bool isAvailable;
  final bool isBooked;
  final DateTime date;
  final String doctorId;

  TimeSlot({
    required this.startTime,
    required this.endTime,
    required this.isAvailable,
    required this.isBooked,
    required this.date,
    required this.doctorId,
  });

  TimeSlot copyWith({
    String? startTime,
    String? endTime,
    bool? isAvailable,
    bool? isBooked,
    DateTime? date,
    String? doctorId,
  }) {
    return TimeSlot(
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isAvailable: isAvailable ?? this.isAvailable,
      isBooked: isBooked ?? this.isBooked,
      date: date ?? this.date,
      doctorId: doctorId ?? this.doctorId,
    );
  }

  @override
  String toString() {
    return 'TimeSlot(startTime: $startTime, endTime: $endTime, available: $isAvailable, booked: $isBooked)';
  }
}
