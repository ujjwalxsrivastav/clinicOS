import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/doctor.dart';
import '../models/appointment.dart';
import '../services/appointments_service.dart' as appointment_service;

/// Slot picker widget for selecting appointment time slots
class SlotPicker extends StatefulWidget {
  final Doctor doctor;
  final DateTime selectedDate;
  final List<Appointment>? existingAppointments;
  final Function(TimeSlot) onSlotSelected;

  const SlotPicker({
    super.key,
    required this.doctor,
    required this.selectedDate,
    this.existingAppointments,
    required this.onSlotSelected,
  });

  @override
  State<SlotPicker> createState() => _SlotPickerState();
}

class _SlotPickerState extends State<SlotPicker> with TickerProviderStateMixin {
  late List<TimeSlot> _timeSlots;
  late AnimationController _fadeController;
  final appointment_service.AppointmentsService _appointmentsService =
      appointment_service.AppointmentsService();

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _generateSlots();
    _fadeController.forward();
  }

  @override
  void didUpdateWidget(SlotPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate != widget.selectedDate ||
        oldWidget.existingAppointments != widget.existingAppointments) {
      _generateSlots();
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _generateSlots() {
    setState(() {
      _timeSlots = _appointmentsService.generateTimeSlots(
        doctor: widget.doctor,
        date: widget.selectedDate,
        existingAppointments: widget.existingAppointments,
      );
    });
  }

  List<TimeSlot> get _morningSlots =>
      _timeSlots.where((slot) => slot.isMorningSlot).toList();
  List<TimeSlot> get _afternoonSlots =>
      _timeSlots.where((slot) => slot.isAfternoonSlot).toList();
  List<TimeSlot> get _eveningSlots =>
      _timeSlots.where((slot) => slot.isEveningSlot).toList();

  @override
  Widget build(BuildContext context) {
    if (_timeSlots.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.schedule_outlined,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 24),
            Text(
              'Unable to load slots',
              style: GoogleFonts.poppins(
                fontSize: 20,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Please check doctor availability or try again',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Show slots even if all are unavailable
    final availableSlots = _timeSlots
        .where((slot) => slot.isAvailable && !slot.isBooked)
        .length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Add status header
        if (availableSlots == 0 && _timeSlots.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.orange.shade600,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'All slots are full or unavailable for this date. Try selecting another date.',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.orange.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Rest of your existing slot display code
        Flexible(
          fit: FlexFit.loose,
          child: FadeTransition(
            opacity: _fadeController,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Morning Slots
                  if (_morningSlots.isNotEmpty) ...[
                    _buildTimeSlotSection(
                      'Morning',
                      Icons.wb_sunny_outlined,
                      _morningSlots,
                      Colors.amber.shade100,
                      Colors.amber.shade700,
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Afternoon Slots
                  if (_afternoonSlots.isNotEmpty) ...[
                    _buildTimeSlotSection(
                      'Afternoon',
                      Icons.wb_sunny,
                      _afternoonSlots,
                      Colors.orange.shade100,
                      Colors.orange.shade700,
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Evening Slots
                  if (_eveningSlots.isNotEmpty) ...[
                    _buildTimeSlotSection(
                      'Evening',
                      Icons.nights_stay_outlined,
                      _eveningSlots,
                      Colors.indigo.shade100,
                      Colors.indigo.shade700,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeSlotSection(
    String title,
    IconData icon,
    List<TimeSlot> slots,
    Color backgroundColor,
    Color textColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: textColor.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: textColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
              const Spacer(),
              Text(
                '${slots.where((slot) => slot.isAvailable && !slot.isBooked).length} available',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: textColor.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Slots Grid
        AnimationLimiter(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: List.generate(slots.length, (index) {
              return AnimationConfiguration.staggeredList(
                position: index,
                duration: const Duration(milliseconds: 375),
                child: SlideAnimation(
                  verticalOffset: 50.0,
                  child: FadeInAnimation(
                    child: _buildSlotCard(slots[index], index),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotCard(TimeSlot slot, int index) {
    final isAvailable = slot.isAvailable && !slot.isBooked;
    final isBooked = slot.isBooked;

    // DETERMINE WHY SLOT IS UNAVAILABLE
    String unavailableReason = 'Available';
    Color reasonColor = Colors.green.shade700;
    Color reasonBgColor = Colors.green.shade50;

    if (isBooked) {
      unavailableReason = 'Booked';
      reasonColor = Colors.red.shade700;
      reasonBgColor = Colors.red.shade100;
    } else if (!slot.isAvailable) {
      // Check specific reasons why slot is unavailable
      final today = DateTime.now();
      final normalizedToday = DateTime(today.year, today.month, today.day);
      final selectedNormalized = DateTime(
        widget.selectedDate.year,
        widget.selectedDate.month,
        widget.selectedDate.day,
      );

      if (selectedNormalized.isBefore(normalizedToday)) {
        unavailableReason = 'Past Date';
        reasonColor = Colors.grey.shade600;
        reasonBgColor = Colors.grey.shade200;
      } else if (selectedNormalized.isAtSameMomentAs(normalizedToday)) {
        // Check if time has passed for today
        try {
          final slotHour = int.parse(slot.startTime.split(':')[0]);
          final slotMinute = int.parse(slot.startTime.split(':')[1]);
          final slotDateTime = DateTime(
            today.year,
            today.month,
            today.day,
            slotHour,
            slotMinute,
          );

          if (slotDateTime.isBefore(today.add(const Duration(minutes: 15)))) {
            unavailableReason = 'Past Time';
            reasonColor = Colors.grey.shade600;
            reasonBgColor = Colors.grey.shade200;
          } else {
            // Check if it's a working day
            final dayName = _getDayName(widget.selectedDate.weekday);
            final isWorkingDay = widget.doctor.workingDays.any(
              (day) => day.toLowerCase() == dayName.toLowerCase(),
            );

            if (!isWorkingDay) {
              unavailableReason = 'Holiday';
              reasonColor = Colors.orange.shade700;
              reasonBgColor = Colors.orange.shade100;
            } else {
              unavailableReason = 'Unavailable';
              reasonColor = Colors.grey.shade600;
              reasonBgColor = Colors.grey.shade200;
            }
          }
        } catch (e) {
          unavailableReason = 'Error';
          reasonColor = Colors.red.shade600;
          reasonBgColor = Colors.red.shade100;
        }
      } else {
        // Future date - check working day
        final dayName = _getDayName(widget.selectedDate.weekday);
        final isWorkingDay = widget.doctor.workingDays.any(
          (day) => day.toLowerCase() == dayName.toLowerCase(),
        );

        if (!isWorkingDay) {
          unavailableReason = 'Holiday';
          reasonColor = Colors.orange.shade700;
          reasonBgColor = Colors.orange.shade100;
        } else {
          unavailableReason = 'Unavailable';
          reasonColor = Colors.grey.shade600;
          reasonBgColor = Colors.grey.shade200;
        }
      }
    }

    return GestureDetector(
      onTap: isAvailable ? () => widget.onSlotSelected(slot) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 110,
        constraints: const BoxConstraints(
          minHeight: 80,
          minWidth: 110,
        ),
        decoration: BoxDecoration(
          color: isAvailable
              ? Colors.white
              : isBooked
              ? Colors.red.shade50
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isAvailable
                ? Colors.blue.shade200
                : isBooked
                ? Colors.red.shade200
                : Colors.grey.shade300,
            width: isAvailable ? 2 : 1,
          ),
          boxShadow: isAvailable
              ? [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : isBooked
              ? [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Stack(
          children: [
            // Main Content
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Time Display
                  Text(
                    _formatTimeRange(slot.startTime, slot.endTime),
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isAvailable
                          ? Colors.black87
                          : isBooked
                          ? Colors.red.shade600
                          : Colors.grey.shade500,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 6),

                  // Status or Fee - UPDATED LOGIC
                  if (isAvailable)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '₹${widget.doctor.fee}',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade700,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: reasonBgColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        unavailableReason,
                        style: GoogleFonts.poppins(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: reasonColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Available indicator
            if (isAvailable)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.green.shade500,
                    shape: BoxShape.circle,
                  ),
                ),
              ),

            // Tap effect overlay
            if (isAvailable)
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => widget.onSlotSelected(slot),
                    borderRadius: BorderRadius.circular(16),
                    splashColor: Colors.blue.withOpacity(0.1),
                    highlightColor: Colors.blue.withOpacity(0.05),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Helper method to get day name
  String _getDayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'Monday';
      case 2:
        return 'Tuesday';
      case 3:
        return 'Wednesday';
      case 4:
        return 'Thursday';
      case 5:
        return 'Friday';
      case 6:
        return 'Saturday';
      case 7:
        return 'Sunday';
      default:
        return 'Unknown';
    }
  }

  String _formatTimeRange(String startTime, String endTime) {
    try {
      // Convert 24-hour to 12-hour format
      final start = _formatTo12Hour(startTime);
      final end = _formatTo12Hour(endTime);
      return '$start\n$end';
    } catch (e) {
      return '$startTime\n$endTime';
    }
  }

  String _formatTo12Hour(String time24) {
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
}

// Extension for TimeSlot to add period checking methods
extension TimeSlotExtension on TimeSlot {
  bool get isMorningSlot {
    try {
      final hour = int.parse(startTime.split(':')[0]);
      return hour >= 6 && hour < 12;
    } catch (e) {
      return false;
    }
  }

  bool get isAfternoonSlot {
    try {
      final hour = int.parse(startTime.split(':')[0]);
      return hour >= 12 && hour < 17;
    } catch (e) {
      return false;
    }
  }

  bool get isEveningSlot {
    try {
      final hour = int.parse(startTime.split(':')[0]);
      return hour >= 17 && hour < 24;
    } catch (e) {
      return false;
    }
  }
}
