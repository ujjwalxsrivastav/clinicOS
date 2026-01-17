import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/city.dart';
import '../services/location_service.dart';

/// Provider for location service
final locationServiceProvider = Provider((ref) => LocationService());

/// Status enum for location operations
enum LocationStatus {
  idle, // Initial state, no operation in progress
  loading, // Location detection in progress
  success, // Location successfully detected/set
  error, // Error occurred during location detection
}

/// Represents the state of location detection and selection
class LocationState {
  final City? city;
  final bool isManual;
  final LocationStatus status;
  final String? errorMessage;

  const LocationState({
    this.city,
    this.isManual = false,
    this.status = LocationStatus.idle,
    this.errorMessage,
  });

  /// Creates a new state with updated values
  LocationState copyWith({
    City? city,
    bool? isManual,
    LocationStatus? status,
    String? errorMessage,
  }) {
    return LocationState(
      city: city ?? this.city,
      isManual: isManual ?? this.isManual,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  String toString() {
    return 'LocationState(city: ${city?.name}, isManual: $isManual, status: $status, error: $errorMessage)';
  }
}

/// Provider for location state
final locationProvider = StateNotifierProvider<LocationNotifier, LocationState>(
  (ref) {
    return LocationNotifier(ref.read(locationServiceProvider));
  },
);

/// Notifier class for managing location state
class LocationNotifier extends StateNotifier<LocationState> {
  String _normalizeCity(String input) {
    return input
        .trim()
        .split(' ')
        .map(
          (word) => word.isNotEmpty
              ? word[0].toUpperCase() + word.substring(1).toLowerCase()
              : '',
        )
        .join(' ');
  }

  final LocationService _locationService;
  static const String _locationKey = 'selected_city';

  LocationNotifier(this._locationService) : super(const LocationState()) {
    _loadSavedCity();
  }

  Future<void> _loadSavedCity() async {
    try {
      state = state.copyWith(status: LocationStatus.loading);

      final prefs = await SharedPreferences.getInstance();
      final cityString = prefs.getString(_locationKey);

      if (cityString != null) {
        final parts = cityString.split('|');
        if (parts.length >= 2) {
          final normalizedCity = _normalizeCity(parts[0]);
          print('Loading saved city: $normalizedCity');

          state = state.copyWith(
            city: City(
              name: normalizedCity,
              state: parts[1],
              latitude: parts.length > 2 ? double.parse(parts[2]) : null,
              longitude: parts.length > 3 ? double.parse(parts[3]) : null,
            ),
            status: LocationStatus.success,
          );
          print('LocationState updated: $state');
          return;
        }
      }

      state = state.copyWith(status: LocationStatus.idle);
    } catch (e) {
      state = state.copyWith(
        status: LocationStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> detectCurrentCity() async {
    try {
      state = state.copyWith(status: LocationStatus.loading);

      final position = await _locationService.getCurrentLocation();
      if (position == null) {
        state = state.copyWith(
          status: LocationStatus.error,
          errorMessage: 'Could not get current location',
        );
        return;
      }

      final city = await _locationService.getCityFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (city == null) {
        state = state.copyWith(
          status: LocationStatus.error,
          errorMessage: 'Could not detect city from location',
        );
        return;
      }

      // Check if it's a supported city
      if (!_locationService.isSupportedCity(city.name)) {
        state = state.copyWith(
          city: city,
          status: LocationStatus.error,
          errorMessage: 'This city is not supported yet',
        );
        return;
      }

      await _saveCity(city);
      state = state.copyWith(
        city: city,
        isManual: false,
        status: LocationStatus.success,
      );
    } catch (e) {
      state = state.copyWith(
        status: LocationStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> setCity(City city) async {
    try {
      state = state.copyWith(status: LocationStatus.loading);

      if (!_locationService.isSupportedCity(city.name)) {
        state = state.copyWith(
          status: LocationStatus.error,
          errorMessage: 'This city is not supported yet',
        );
        return;
      }

      await _saveCity(city);
      state = state.copyWith(
        city: city,
        isManual: true,
        status: LocationStatus.success,
      );
    } catch (e) {
      state = state.copyWith(
        status: LocationStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> clearCity() async {
    try {
      state = state.copyWith(status: LocationStatus.loading);

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_locationKey);

      state = const LocationState();
    } catch (e) {
      state = state.copyWith(
        status: LocationStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> _saveCity(City city) async {
    final prefs = await SharedPreferences.getInstance();
    final cityString =
        '${city.name}|${city.state}|${city.latitude ?? ''}|${city.longitude ?? ''}';
    await prefs.setString(_locationKey, cityString);
  }

  /// Gets supported cities list
  List<String> getSupportedCities() => ['Delhi', 'Dehradun'];
}
