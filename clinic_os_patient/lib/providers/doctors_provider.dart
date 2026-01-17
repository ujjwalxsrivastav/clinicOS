import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/doctor.dart';
import 'location_provider.dart';

/// Doctor filter enum for different filter types
enum DoctorFilter {
  all,
  specialtySurgeon,
  specialtyPhysician,
  feeLow, // < 500
  feeMedium, // 500-1000
  timeMorning, // 9 AM - 12 PM
  timeEvening, // 12 PM - 6 PM
}

/// Doctor search and filter state
class DoctorSearchState {
  final String searchQuery;
  final DoctorFilter selectedFilter;
  final List<Doctor> filteredDoctors;
  final bool isLoading;
  final String? error;

  const DoctorSearchState({
    this.searchQuery = '',
    this.selectedFilter = DoctorFilter.all,
    this.filteredDoctors = const [],
    this.isLoading = false,
    this.error,
  });

  DoctorSearchState copyWith({
    String? searchQuery,
    DoctorFilter? selectedFilter,
    List<Doctor>? filteredDoctors,
    bool? isLoading,
    String? error,
  }) {
    return DoctorSearchState(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      filteredDoctors: filteredDoctors ?? this.filteredDoctors,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

/// Riverpod provider for doctors data management
final doctorsProvider =
    StateNotifierProvider<DoctorsNotifier, DoctorSearchState>((ref) {
      return DoctorsNotifier(ref);
    });

/// Notifier for managing doctors data
class DoctorsNotifier extends StateNotifier<DoctorSearchState> {
  final Ref ref;
  List<Doctor> _allDoctors = []; // In-memory cache

  DoctorsNotifier(this.ref) : super(const DoctorSearchState()) {
    _initialize();
  }

  void _initialize() {
    // Listen to location changes to refetch doctors when city changes
    ref.listen<LocationState>(locationProvider, (previous, next) {
      if (next.city?.name != previous?.city?.name) {
        if (next.city?.name != null) {
          _loadDoctorsForCity(next.city!.name);
        }
      }
    });

  // Load doctors for current city if available
  final locationState = ref.read(locationProvider);
  if (locationState.city?.name != null) {
    _loadDoctorsForCity(locationState.city!.name);
  } else {
    // If no city is selected, load all doctors as fallback
    print('🔄 No city selected, loading all doctors as fallback');
    _loadAllDoctors();
  }
  }

  Future<void> _loadAllDoctors() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      print('🔄 Loading all doctors (no city filter)');

      // Query Firestore for all doctors
      final querySnapshot = await FirebaseFirestore.instance
          .collection('doctors')
          .get();

      print('Found ${querySnapshot.docs.length} total doctors');
      // Print all docs for debugging
      for (var doc in querySnapshot.docs) {
        print('Doctor: ${doc.data()}');
      }

      // Convert documents to Doctor objects
      final doctors = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return Doctor.fromFirestore(doc.id, data);
      }).toList();

      // Cache in memory
      _allDoctors = doctors;

      print('✅ Loaded ${doctors.length} total doctors');

      // Apply current filters
      _applyFilters();
    } catch (e) {
      print('❌ Error loading all doctors: $e');
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load doctors: $e',
      );
    }
  }

  Future<void> _loadDoctorsForCity(String city) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      print('🔄 Loading doctors for city: $city');

      // Query Firestore for doctors in the specified city (case-insensitive)
      final querySnapshot = await FirebaseFirestore.instance
          .collection('doctors')
          .where('city', isEqualTo: city)
          .get();

      print('Found ${querySnapshot.docs.length} doctors in ${city.toLowerCase()}');
      // Print all docs for debugging
      for (var doc in querySnapshot.docs) {
        print('Doctor: ${doc.data()}');
      }

      // Convert documents to Doctor objects
      final doctors = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return Doctor.fromFirestore(doc.id, data);
      }).toList();

      // Cache in memory
      _allDoctors = doctors;

      print('✅ Loaded ${doctors.length} doctors for $city');

      // Apply current filters
      _applyFilters();
    } catch (e) {
      print('❌ Error loading doctors: $e');
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load doctors: $e',
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
    _applyFilters();
  }

  void setFilter(DoctorFilter filter) {
    state = state.copyWith(selectedFilter: filter);
    _applyFilters();
  }

  void _applyFilters() {
    if (_allDoctors.isEmpty) {
      state = state.copyWith(filteredDoctors: [], isLoading: false);
      return;
    }

    List<Doctor> filtered = [..._allDoctors];

    // Apply search filter
    if (state.searchQuery.isNotEmpty) {
      final query = state.searchQuery.toLowerCase();
      filtered = filtered.where((doctor) {
        return doctor.name.toLowerCase().contains(query) ||
            doctor.specialty.toLowerCase().contains(query) ||
            doctor.bio.toLowerCase().contains(query);
      }).toList();
    }

    // Apply category filters
    switch (state.selectedFilter) {
      case DoctorFilter.specialtySurgeon:
        filtered = filtered
            .where((doctor) => doctor.specialty == 'Surgeon')
            .toList();
        break;
      case DoctorFilter.specialtyPhysician:
        filtered = filtered
            .where((doctor) => doctor.specialty == 'Physician')
            .toList();
        break;
      case DoctorFilter.feeLow:
        filtered = filtered.where((doctor) => doctor.fee < 500).toList();
        break;
      case DoctorFilter.feeMedium:
        filtered = filtered
            .where((doctor) => doctor.fee >= 500 && doctor.fee <= 1000)
            .toList();
        break;
      case DoctorFilter.timeMorning:
        filtered = filtered.where((doctor) {
          // Check if doctor works in morning hours
          final startTime = _parseTime(doctor.startTime);
          return startTime.hour < 12;
        }).toList();
        break;
      case DoctorFilter.timeEvening:
        filtered = filtered.where((doctor) {
          // Check if doctor works in evening hours
          final endTime = _parseTime(doctor.endTime);
          return endTime.hour >= 18; // 6 PM or later
        }).toList();
        break;
      case DoctorFilter.all:
        // No additional filtering
        break;
    }

    state = state.copyWith(
      filteredDoctors: filtered,
      isLoading: false,
      error: null,
    );
  }

  DateTime _parseTime(String timeString) {
    // Simple time parsing - assumes HH:MM format
    final parts = timeString.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    return DateTime(2024, 1, 1, hour, minute); // Dummy date
  }

  /// Refresh doctors data (useful for pull-to-refresh)
  Future<void> refreshDoctors() async {
    final locationState = ref.read(locationProvider);
    if (locationState.city?.name != null) {
      await _loadDoctorsForCity(locationState.city!.name);
    } else {
      await _loadAllDoctors();
    }
  }

  /// Get doctor by ID (for navigation to details)
  Doctor? getDoctorById(String id) {
    try {
      return _allDoctors.firstWhere((doctor) => doctor.id == id);
    } catch (e) {
      return null;
    }
  }
}
