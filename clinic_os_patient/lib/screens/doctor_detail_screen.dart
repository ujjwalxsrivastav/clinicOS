import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/doctor.dart'; // Added missing import
import '../models/appointment.dart'; // Added missing import
import '../models/time_slot.dart' as ts;
import '../services/appointments_service.dart' as service;
import '../providers/favorite_doctors_provider.dart';
import '../widgets/slot_picker.dart'; // Add this if SlotPicker is in separate file
import '../screens/booking_confirmation_screen.dart'; // Add this if you have separate booking screen

class DoctorDetailScreen extends ConsumerStatefulWidget {
  final Doctor doctor;

  const DoctorDetailScreen({super.key, required this.doctor});

  @override
  ConsumerState<DoctorDetailScreen> createState() => _DoctorDetailScreenState();
}

class _DoctorDetailScreenState extends ConsumerState<DoctorDetailScreen>
    with TickerProviderStateMixin {
  late AnimationController _heroController;
  late AnimationController _slideController;
  late Animation<double> _heroAnimation;
  late Animation<Offset> _slideAnimation;

  DateTime? _selectedDate;
  ts.TimeSlot? _selectedSlot;
  final bool _isBooking = false;
  bool _isFavorite = false;

  final service.AppointmentsService _appointmentsService =
      service.AppointmentsService();

  @override
  void initState() {
    super.initState();

    // Validate doctor data
    if (widget.doctor.startTime.isEmpty || widget.doctor.endTime.isEmpty) {
      print(
        'Warning: Doctor ${widget.doctor.name} has incomplete working hours',
      );
    }

    if (widget.doctor.slotDurationMinutes <= 0) {
      print('Warning: Doctor ${widget.doctor.name} has invalid slot duration');
    }

    // Check favorite status
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final isFavorite = await ref
            .read(favoriteDoctorsProvider.notifier)
            .isFavorite(widget.doctor.id);
        if (mounted) {
          setState(() {
            _isFavorite = isFavorite;
          });
        }
      } catch (e) {
        print('Error checking favorite status: $e');
      }
    });

    _heroController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _heroAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _heroController, curve: Curves.easeOutCubic),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );

    // Start animations
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _heroController.forward();
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) _slideController.forward();
      });
    });
  }

  @override
  void dispose() {
    _heroController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  /// Get next 14 days starting from today
  List<DateTime> _getNext14Days() {
    final today = DateTime.now();
    return List.generate(14, (index) => today.add(Duration(days: index)));
  }

  /// Check if a date is a working day for the doctor
  bool _isWorkingDay(DateTime date) {
    final dayName = _getDayName(date.weekday);
    return widget.doctor.workingDays.any(
      (day) => day.toLowerCase() == dayName.toLowerCase(),
    );
  }

  /// Get day name from weekday number
  String _getDayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      case 7:
        return 'Sun';
      default:
        return 'Mon';
    }
  }

  /// Show booking confirmation screen
  void _showBookingConfirmation() {
    if (_selectedDate == null ||
        _selectedSlot == null ||
        !_selectedSlot!.isAvailable) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookingConfirmationScreen(
          doctor: widget.doctor,
          selectedDate: _selectedDate!,
          selectedSlot: _selectedSlot!,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }


  // Helper method to get doctor initials
  String _getDoctorInitials(String name) {
    final names = name.split(' ');
    if (names.length >= 2) {
      return '${names[0][0]}${names[1][0]}'.toUpperCase();
    } else if (names.isNotEmpty) {
      return names[0].length >= 2
          ? names[0].substring(0, 2).toUpperCase()
          : names[0][0].toUpperCase() +
                (names[0].length > 1 ? names[0][1].toUpperCase() : 'R');
    }
    return 'DR';
  }

  @override
  Widget build(BuildContext context) {
    final next14Days = _getNext14Days();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar with Hero Avatar
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: Colors.blue.shade600,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.blue.shade600, Colors.blue.shade400],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Hero Avatar
                    Hero(
                      tag: 'doctor_avatar_${widget.doctor.id}',
                      child: ScaleTransition(
                        scale: _heroAnimation,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              _getDoctorInitials(widget.doctor.name),
                              style: GoogleFonts.poppins(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Doctor Info
                    Text(
                      widget.doctor.name,
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      widget.doctor.specialty,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Rating and Fee
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade600,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.star,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.doctor.rating.toStringAsFixed(1),
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 16),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            '₹${widget.doctor.fee}',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: _isFavorite ? Colors.red : Colors.white,
                ),
                onPressed: () async {
                  try {
                    await ref
                        .read(favoriteDoctorsProvider.notifier)
                        .toggleFavorite(widget.doctor);
                    if (mounted) {
                      setState(() {
                        _isFavorite = !_isFavorite;
                      });
                    }
                  } catch (e) {
                    print('Error toggling favorite: $e');
                  }
                },
              ),
            ],
          ),

          // Content
          SliverToBoxAdapter(
            child: SlideTransition(
              position: _slideAnimation,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Bio Section
                    Text(
                      'About',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      widget.doctor.bio ??
                          'Experienced healthcare professional dedicated to providing quality medical care.',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Working Days
                    Text(
                      'Available Days',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Days chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          [
                            'Mon',
                            'Tue',
                            'Wed',
                            'Thu',
                            'Fri',
                            'Sat',
                            'Sun',
                          ].map((day) {
                            final isWorkingDay = widget.doctor.workingDays.any(
                              (workDay) => workDay.toLowerCase().startsWith(
                                day.toLowerCase(),
                              ),
                            );
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isWorkingDay
                                    ? Colors.green.shade50
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isWorkingDay
                                      ? Colors.green.shade200
                                      : Colors.grey.shade300,
                                ),
                              ),
                              child: Text(
                                day,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: isWorkingDay
                                      ? Colors.green.shade700
                                      : Colors.grey.shade500,
                                ),
                              ),
                            );
                          }).toList(),
                    ),

                    const SizedBox(height: 32),

                    // Date Selection
                    Text(
                      'Select Date',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Date picker
                    SizedBox(
                      height: 80,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: next14Days.length,
                        itemBuilder: (context, index) {
                          final date = next14Days[index];
                          final isSelected =
                              _selectedDate?.day == date.day &&
                              _selectedDate?.month == date.month &&
                              _selectedDate?.year == date.year;
                          final isWorkingDay = _isWorkingDay(date);

                          return GestureDetector(
                            onTap: isWorkingDay
                                ? () {
                                    setState(() {
                                      _selectedDate = date;
                                      _selectedSlot =
                                          null; // Reset slot selection
                                    });
                                  }
                                : null,
                            child: Container(
                              width: 70,
                              margin: const EdgeInsets.only(right: 12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.blue
                                    : isWorkingDay
                                    ? Colors.white
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.blue
                                      : isWorkingDay
                                      ? Colors.blue.shade200
                                      : Colors.grey.shade300,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: Colors.blue.withOpacity(0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _getDayName(date.weekday),
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isSelected
                                          ? Colors.white
                                          : isWorkingDay
                                          ? Colors.blue.shade600
                                          : Colors.grey.shade500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    date.day.toString(),
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected
                                          ? Colors.white
                                          : isWorkingDay
                                          ? Colors.black87
                                          : Colors.grey.shade500,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('MMM').format(date),
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      color: isSelected
                                          ? Colors.white70
                                          : Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Time Slots (only show if date is selected)
                    if (_selectedDate != null) ...[
                      Text(
                        'Available Time Slots',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Show warning if doctor has incomplete working hours
                      if (widget.doctor.startTime.isEmpty ||
                          widget.doctor.endTime.isEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: Colors.orange.shade600,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Doctor\'s working hours are not properly configured. Please contact the clinic for available slots.',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.orange.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Slot Picker
                      FutureBuilder<List<Appointment>>(
                        future: _appointmentsService
                            .getDoctorAppointmentsForDate(
                              doctorId: widget.doctor.id,
                              date: _selectedDate!,
                            ),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          final existingAppointments = snapshot.data ?? [];

                          return SlotPicker(
                            doctor: widget.doctor,
                            selectedDate: _selectedDate!,
                            existingAppointments: existingAppointments,
                            onSlotSelected: (slot) {
                              if (slot.isAvailable) {
                                // Convert appointment.dart TimeSlot to time_slot.dart TimeSlot
                                final tsSlot = ts.TimeSlot(
                                  startTime: slot.startTime,
                                  endTime: slot.endTime,
                                  isAvailable: slot.isAvailable,
                                  isBooked: slot.isBooked,
                                  date: _selectedDate!,
                                  doctorId: widget.doctor.id,
                                );
                                setState(() {
                                  _selectedSlot = tsSlot;
                                });
                                _showBookingConfirmation();
                              } else {
                                // Reset slot selection if slot is not available
                                setState(() {
                                  _selectedSlot = null;
                                });
                                // Show message for unavailable slots
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('This slot is not available'),
                                    backgroundColor: Colors.orange,
                                    behavior: SnackBarBehavior.floating,
                                    margin: EdgeInsets.all(16),
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Simple TimeSlot extension to add period checking methods
extension TimeSlotExtension on ts.TimeSlot {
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
