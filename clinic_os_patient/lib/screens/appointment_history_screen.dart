import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/appointment.dart';
import '../models/doctor.dart';
import '../providers/auth_provider.dart';
import '../providers/doctors_provider.dart';
import '../services/prescription_service.dart';
import '../screens/prescription_detail_screen.dart';
import '../theme/app_theme.dart';

/// Appointment History Screen - Shows all user's appointments (upcoming + past)
class AppointmentHistoryScreen extends ConsumerStatefulWidget {
  const AppointmentHistoryScreen({super.key});

  @override
  ConsumerState<AppointmentHistoryScreen> createState() => _AppointmentHistoryScreenState();
}

class _AppointmentHistoryScreenState extends ConsumerState<AppointmentHistoryScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scaleController;

  // Cache for doctor data to avoid repeated Firestore calls
  final Map<String, Doctor?> _doctorCache = {};
  
  
  final PrescriptionService _prescriptionService = PrescriptionService();

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fadeController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  /// Get doctor by ID with improved network handling
  Future<Doctor?> _getDoctorById(String doctorId) async {
    // Check cache first
    if (_doctorCache.containsKey(doctorId)) {
      print('🔍 DEBUG - Using cached doctor for ID: $doctorId');
      return _doctorCache[doctorId];
    }

    try {
      print('🔍 DEBUG - Fetching doctor with ID: $doctorId');

      // Try to get from doctors provider first
      final doctorsNotifier = ref.read(doctorsProvider.notifier);
      final doctorFromProvider = doctorsNotifier.getDoctorById(doctorId);

      if (doctorFromProvider != null) {
        print('🔍 DEBUG - Found doctor in provider: ${doctorFromProvider.name}');
        _doctorCache[doctorId] = doctorFromProvider;
        return doctorFromProvider;
      }

      // If not found in provider, try Firestore with timeout and cache options
      print('🔍 DEBUG - Doctor not found in provider, trying Firestore');

      final doc = await FirebaseFirestore.instance
          .collection('doctors')
          .doc(doctorId)
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(
            const Duration(seconds: 8),
            onTimeout: () {
              print('🔍 DEBUG - Firestore timeout, trying cache only');
              return FirebaseFirestore.instance
                  .collection('doctors')
                  .doc(doctorId)
                  .get(const GetOptions(source: Source.cache));
            },
          );

      print('🔍 DEBUG - Doctor document exists: ${doc.exists}');
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        print('🔍 DEBUG - Doctor data: $data');
        final doctor = Doctor.fromFirestore(doc.id, data);
        print('🔍 DEBUG - Doctor name: ${doctor.name}');

        // Cache the result
        _doctorCache[doctorId] = doctor;
        return doctor;
      } else {
        print('🔍 DEBUG - Doctor document not found for ID: $doctorId');
        return _createFallbackDoctor(doctorId);
      }

    } on TimeoutException catch (e) {
      print('❌ Timeout error loading doctor $doctorId: $e');
      return _createFallbackDoctor(doctorId);
    } catch (e) {
      print('❌ Error loading doctor $doctorId: $e');
      return _createFallbackDoctor(doctorId);
    }
  }

  /// Create fallback doctor
  Doctor _createFallbackDoctor(String doctorId) {
    final fallbackDoctor = Doctor(
      id: doctorId,
      name: 'Dr. Available',
      specialty: 'General Physician',
      fee: 500,
      rating: 4.5,
      bio: 'Experienced doctor providing quality healthcare',
      city: 'Delhi',
      startTime: '09:00',
      endTime: '18:00',
      workingDays: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'],
      slotDurationMinutes: 30,
      photoUrl: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _doctorCache[doctorId] = fallbackDoctor;
    return fallbackDoctor;
  }

  /// Check if cancellation is allowed (up to 3 hours before)
  bool _canCancelAppointment(Appointment appointment) {
    final appointmentDateTime = DateTime(
      appointment.date.year,
      appointment.date.month,
      appointment.date.day,
      int.parse(appointment.startTime.split(':')[0]),
      int.parse(appointment.startTime.split(':')[1]),
    );

    final now = DateTime.now();
    final difference = appointmentDateTime.difference(now);
    
    print('🔍 DEBUG Cancel Check:');
    print('  Appointment: ${appointment.id}');
    print('  DateTime: $appointmentDateTime');
    print('  Now: $now');
    print('  Hours difference: ${difference.inHours}');
    print('  Status: ${appointment.status}');
    print('  Can cancel: ${difference.inHours >= 3 && appointment.status != AppointmentStatus.cancelled}');

    return difference.inHours >= 3 &&
        appointment.status != AppointmentStatus.cancelled;
  }

  /// Show cancellation confirmation modal
  void _showCancellationModal(Appointment appointment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.cancel_outlined,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cancel Appointment',
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            'This action cannot be undone',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Appointment Details
                _DoctorNameModalWidget(
                  doctorId: appointment.doctorId,
                  appointment: appointment,
                  getDoctorById: _getDoctorById,
                  buildCancellationDetailRow: _buildCancellationDetailRow,
                ),

                const SizedBox(height: 24),

                // Cancellation Policy
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 20,
                            color: Colors.orange.shade700,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Cancellation Policy',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '• Cancellations allowed up to 6 hours before appointment\n• ₹100 cancellation fee will be charged\n• Doctor will be notified immediately\n• No refund for cancellations within 6 hours',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.orange.shade700,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: const BorderSide(color: Colors.grey),
                        ),
                        child: Text(
                          'Keep Appointment',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _cancelAppointment(appointment),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Cancel Appointment',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCancellationDetailRow(String label, String value) {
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

  /// Cancel appointment with transaction safety
  Future<void> _cancelAppointment(Appointment appointment) async {
    Navigator.of(context).pop(); // Close modal

    setState(() {
      _scaleController.forward();
    });

    try {
      // Use Firestore transaction for atomic cancellation
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        // Get appointment document
        final appointmentRef = FirebaseFirestore.instance
            .collection('appointments')
            .doc(appointment.id);

        final appointmentDoc = await transaction.get(appointmentRef);

        if (!appointmentDoc.exists) {
          throw Exception('Appointment not found');
        }

        // Update appointment status
        transaction.update(appointmentRef, {
          'status': 'cancelled',
          'cancelledAt': DateTime.now().toIso8601String(),
          'cancelReason': 'Cancelled by patient',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Appointment cancelled successfully',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      }

      // Refresh the bookings list
      setState(() {});

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to cancel appointment: $e',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } finally {
      _scaleController.reverse();
    }
  }

  /// Build status chip
  Widget _buildStatusChip(AppointmentStatus status) {
    Color backgroundColor;
    Color textColor;
    String statusText;

    switch (status) {
      case AppointmentStatus.pending:
        backgroundColor = Colors.orange.shade50;
        textColor = Colors.orange.shade700;
        statusText = 'Pending';
        break;
      case AppointmentStatus.confirmed:
        backgroundColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        statusText = 'Confirmed';
        break;
      case AppointmentStatus.cancelled:
        backgroundColor = Colors.red.shade50;
        textColor = Colors.red.shade700;
        statusText = 'Cancelled';
        break;
      case AppointmentStatus.completed:
        backgroundColor = Colors.blue.shade50;
        textColor = Colors.blue.shade700;
        statusText = 'Completed';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: textColor.withOpacity(0.3)),
      ),
      child: Text(
        statusText,
        style: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  /// Build appointment card
  Widget _buildAppointmentCard(Appointment appointment) {
    final appointmentDateTime = DateTime(
      appointment.date.year,
      appointment.date.month,
      appointment.date.day,
      int.parse(appointment.startTime.split(':')[0]),
      int.parse(appointment.startTime.split(':')[1]),
    );
    
    // Check if appointment is upcoming
    final now = DateTime.now();
    final isUpcoming = appointmentDateTime.isAfter(now) && 
        (appointment.status == AppointmentStatus.confirmed || 
         appointment.status == AppointmentStatus.pending);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Card(
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with status and cancel button
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatusChip(appointment.status),
                        const SizedBox(height: 8),
                        Text(
                          isUpcoming
                              ? 'Upcoming - ${_getTimeRemaining(appointmentDateTime)}'
                              : 'Past Appointment',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // DEBUG: Always show cancel button for upcoming appointments
                  if (isUpcoming)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        onPressed: _canCancelAppointment(appointment) 
                            ? () => _showCancellationModal(appointment)
                            : null,
                        icon: Icon(
                          Icons.cancel_outlined,
                          color: _canCancelAppointment(appointment) 
                              ? Colors.red 
                              : Colors.grey,
                          size: 24,
                        ),
                        tooltip: _canCancelAppointment(appointment)
                            ? 'Cancel Appointment'
                            : 'Cannot cancel (less than 3 hours)',
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 16),

              // Appointment details
              Row(
                children: [
                  // Doctor Avatar
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0062FF).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person,
                      color: Color(0xFF0062FF),
                      size: 24,
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Doctor Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DoctorNameWidget(
                          doctorId: appointment.doctorId,
                          getDoctorById: _getDoctorById,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          appointment.formattedTimeRange,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('EEE, MMM d, yyyy').format(appointment.date),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        if (appointment.forOther) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Text(
                              'For: ${appointment.patientName}',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Fee and Payment Status
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₹${appointment.fee}',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0062FF),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: appointment.paid
                              ? Colors.green.shade50
                              : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          appointment.paid ? 'Paid' : 'Pending',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: appointment.paid
                                ? Colors.green.shade700
                                : Colors.orange.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _viewAppointmentDetails(appointment),
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: Text(
                        'View Details',
                        style: GoogleFonts.poppins(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Show prescription button for completed appointments
                  if (appointment.status == AppointmentStatus.completed)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _viewPrescription(appointment),
                        icon: const Icon(Icons.medical_services_outlined, size: 16),
                        label: Text(
                          'View Prescription',
                          style: GoogleFonts.poppins(fontSize: 12),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    )
                  else if (appointment.paid)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _addToCalendar(appointment),
                        icon: const Icon(Icons.add_to_queue_outlined, size: 16),
                        label: Text(
                          'Add to Calendar',
                          style: GoogleFonts.poppins(fontSize: 12),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00C6FF),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Get time remaining until appointment
  String _getTimeRemaining(DateTime appointmentDateTime) {
    final now = DateTime.now();
    final difference = appointmentDateTime.difference(now);

    if (difference.isNegative) {
      return 'Past';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ${difference.inHours % 24}h';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ${difference.inMinutes % 60}m';
    } else {
      return '${difference.inMinutes}m';
    }
  }

  void _viewAppointmentDetails(Appointment appointment) {
    showDialog(
      context: context,
      builder: (context) => _AppointmentDetailsDialog(appointment: appointment),
    );
  }

  void _addToCalendar(Appointment appointment) {
    // TODO: Add to device calendar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added to calendar - Coming soon!',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  /// View prescription for completed appointment
  Future<void> _viewPrescription(Appointment appointment) async {
    try {
      HapticFeedback.lightImpact();
      
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Fetch prescription from Firebase
      final prescription = await _prescriptionService.getPrescriptionByAppointmentId(appointment.id);
      
      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      if (prescription != null) {
        // Navigate to prescription detail screen
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => PrescriptionDetailScreen(prescription: prescription),
          ),
        );
      } else {
        // Show no prescription found message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No prescription found for this appointment',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: AppTheme.warningColor,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if still open
      if (mounted) Navigator.of(context).pop();
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error loading prescription: ${e.toString()}',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final user = authState.value;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Appointment History',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
        ),
        body: Center(
          child: Text(
            'Please log in to view your appointment history',
            style: GoogleFonts.poppins(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          'Appointment History',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
      ),
      body: FadeTransition(
        opacity: _fadeController,
        child: RefreshIndicator(
          onRefresh: () async {
            // Refresh the data
            setState(() {});
          },
          child: StreamBuilder<QuerySnapshot>(
            // ULTRA SIMPLE: Just get all user appointments, no ordering
            stream: FirebaseFirestore.instance
                .collection('appointments')
                .where('patientId', isEqualTo: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Error loading appointment history',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final allAppointments = snapshot.data?.docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return Appointment.fromFirestore(doc.id, data);
              }).toList() ?? [];

              // Sort all appointments by date (newest first for history view)
              allAppointments.sort((a, b) {
                final dateComparison = b.date.compareTo(a.date); // Reverse order
                if (dateComparison != 0) return dateComparison;
                return b.startTime.compareTo(a.startTime); // Reverse order
              });

              // Separate into upcoming and past appointments
              final now = DateTime.now();
              final upcomingAppointments = <Appointment>[];
              final pastAppointments = <Appointment>[];

              for (final apt in allAppointments) {
                // Only include confirmed, pending, completed, or cancelled appointments
                if (apt.status == AppointmentStatus.confirmed || 
                    apt.status == AppointmentStatus.pending ||
                    apt.status == AppointmentStatus.completed ||
                    apt.status == AppointmentStatus.cancelled) {
                  
                  final today = DateTime(now.year, now.month, now.day);
                  final appointmentDate = DateTime(apt.date.year, apt.date.month, apt.date.day);
                  
                  if (appointmentDate.isAfter(today)) {
                    upcomingAppointments.add(apt);
                  } else if (appointmentDate.isAtSameMomentAs(today)) {
                    // Check if time has passed for today's appointments
                    try {
                      final timeParts = apt.startTime.split(':');
                      final appointmentDateTime = DateTime(
                        now.year, now.month, now.day,
                        int.parse(timeParts[0]),
                        int.parse(timeParts[1]),
                      );
                      if (appointmentDateTime.isAfter(now)) {
                        upcomingAppointments.add(apt);
                      } else {
                        pastAppointments.add(apt);
                      }
                    } catch (e) {
                      pastAppointments.add(apt);
                    }
                  } else {
                    pastAppointments.add(apt);
                  }
                }
              }

              if (allAppointments.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history,
                        size: 80,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No appointment history',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your appointment history will appear here',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Upcoming Appointments
                    if (upcomingAppointments.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                        child: Text(
                          'Upcoming Appointments',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ),
                      ...upcomingAppointments.map(_buildAppointmentCard),
                    ],

                    // Past Appointments (History)
                    if (pastAppointments.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                        child: Text(
                          'Appointment History',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                      ...pastAppointments.map(_buildAppointmentCard),
                    ],

                    const SizedBox(height: 32),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// Separate widget for doctor name in appointment cards
class _DoctorNameWidget extends StatefulWidget {
  final String doctorId;
  final Future<Doctor?> Function(String) getDoctorById;

  const _DoctorNameWidget({
    required this.doctorId,
    required this.getDoctorById,
  });

  @override
  State<_DoctorNameWidget> createState() => _DoctorNameWidgetState();
}

class _DoctorNameWidgetState extends State<_DoctorNameWidget> {
  Doctor? _doctor;
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadDoctor();
  }

  Future<void> _loadDoctor() async {
    try {
      final doctor = await widget.getDoctorById(widget.doctorId);
      if (mounted) {
        setState(() {
          _doctor = doctor;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Row(
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.grey.shade400),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Loading...',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      );
    }

    if (_error.isNotEmpty || _doctor == null) {
      return Text(
        'Doctor not available',
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.red.shade400,
        ),
      );
    }

    return Text(
      _doctor!.name,
      style: GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
    );
  }
}

// Separate widget for doctor name in modal
class _DoctorNameModalWidget extends StatefulWidget {
  final String doctorId;
  final Appointment appointment;
  final Future<Doctor?> Function(String) getDoctorById;
  final Widget Function(String, String) buildCancellationDetailRow;

  const _DoctorNameModalWidget({
    required this.doctorId,
    required this.appointment,
    required this.getDoctorById,
    required this.buildCancellationDetailRow,
  });

  @override
  State<_DoctorNameModalWidget> createState() => _DoctorNameModalWidgetState();
}

class _DoctorNameModalWidgetState extends State<_DoctorNameModalWidget> {
  Doctor? _doctor;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDoctor();
  }

  Future<void> _loadDoctor() async {
    try {
      final doctor = await widget.getDoctorById(widget.doctorId);
      if (mounted) {
        setState(() {
          _doctor = doctor;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String doctorName = 'Loading...';
    if (!_isLoading) {
      doctorName = _doctor?.name ?? 'Doctor not available';
    }

    return Column(
      children: [
        widget.buildCancellationDetailRow('Doctor', doctorName),
        widget.buildCancellationDetailRow('Date', DateFormat('EEEE, MMM d, yyyy').format(widget.appointment.date)),
        widget.buildCancellationDetailRow('Time', widget.appointment.formattedTimeRange),
        widget.buildCancellationDetailRow('Fee', '₹${widget.appointment.fee}'),
        if (widget.appointment.forOther && widget.appointment.patientName != 'Self')
          widget.buildCancellationDetailRow('Patient', widget.appointment.patientName),
      ],
    );
  }
}

// Appointment Details Dialog (same as My Bookings)
class _AppointmentDetailsDialog extends StatelessWidget {
  final Appointment appointment;

  const _AppointmentDetailsDialog({required this.appointment});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.calendar_today,
                    color: Colors.blue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Appointment Details',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Booking ID: ${appointment.id}',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Appointment Info
            _buildDetailRow('Date', DateFormat('EEEE, MMM d, yyyy').format(appointment.date)),
            _buildDetailRow('Time', '${appointment.startTime} - ${appointment.endTime}'),
            _buildDetailRow('Status', _getStatusText(appointment.status)),
            _buildDetailRow('Payment', appointment.paid ? 'Paid' : 'Pending'),
            
            const SizedBox(height: 16),
            
            // Patient Details Section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Patient Information',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  if (appointment.forOther && appointment.otherPatient != null) ...[
                    // Booking for someone else
                    _buildDetailRow('Booking Type', 'For Someone Else'),
                    _buildDetailRow('Patient Name', appointment.otherPatient!['name'] ?? 'N/A'),
                    _buildDetailRow('Gender', appointment.otherPatient!['sex'] ?? 'N/A'),
                    _buildDetailRow('Phone', appointment.otherPatient!['phone'] ?? 'N/A'),
                    _buildDetailRow('Email', appointment.otherPatient!['email'] ?? 'N/A'),
                  ] else ...[
                    // Booking for self
                    _buildDetailRow('Booking Type', 'For Self'),
                    Consumer(
                      builder: (context, ref, child) {
                        final authState = ref.watch(authStateProvider);
                        final user = authState.value;
                        return Column(
                          children: [
                            _buildDetailRow('Patient Name', user?.displayName ?? user?.email ?? 'N/A'),
                            _buildDetailRow('Email', user?.email ?? 'N/A'),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Close Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Close',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  String _getStatusText(AppointmentStatus status) {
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
}
