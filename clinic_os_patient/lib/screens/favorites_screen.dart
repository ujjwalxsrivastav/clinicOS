import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/doctor.dart';
import '../providers/favorite_doctors_provider.dart';
import '../widgets/quick_booking_card.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteDoctors = ref.watch(favoriteDoctorsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Favorite Doctors',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      body: favoriteDoctors.when(
        data: (favorites) {
          if (favorites.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No favorite doctors yet',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add doctors to your favorites\nfor quick booking',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 16),
            itemCount: favorites.length,
            itemBuilder: (context, index) {
              final doctorId = favorites.elementAt(index);
              // TODO: Fetch doctor details from Firestore
              // For now using dummy data
              // In a real app, we would fetch the doctor details from Firestore using doctorId
              final doctor = Doctor(
                id: doctorId.toString(),
                name: 'Dr. John Doe',
                specialty: 'General Practitioner',
                city: 'New York',
                fee: 100,
                workingDays: ['Monday', 'Tuesday', 'Wednesday'],
                startTime: '09:00',
                endTime: '17:00',
                slotDurationMinutes: 30,
                photoUrl: '',
                bio: 'Experienced doctor with 10+ years of practice.',
                rating: 4.5,
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              );

              return QuickBookingCard(doctor: doctor);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Text(
            'Error loading favorites: $error',
            style: GoogleFonts.poppins(fontSize: 16, color: Colors.red),
          ),
        ),
      ),
    );
  }
}
