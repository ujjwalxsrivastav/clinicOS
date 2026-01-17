import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/city.dart';

/// Production-ready location service for detecting and managing user location
class LocationService {
  static const Duration _locationTimeout = Duration(seconds: 10);
  static const double _accuracyThreshold = 100.0; // meters;

  /// Initialize location services and request permissions if needed
  Future<bool> initializeLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return false;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return false;
      }

      return true;
    } catch (e) {
      print('Error initializing location services: $e');
      return false;
    }
  }

  /// Get the current device location
  Future<Position?> getCurrentLocation() async {
    try {
      if (!await initializeLocation()) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: _locationTimeout,
      ).timeout(_locationTimeout);

      if (position.accuracy > _accuracyThreshold) {
        print('Location accuracy too low: ${position.accuracy}m');
        return null;
      }

      print('Got location: ${position.latitude}, ${position.longitude}');
      return position;
    } catch (e) {
      print('Error getting location: $e');
      return null;
    }
  }

  /// Get city information from coordinates
  Future<City?> getCityFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      ).timeout(const Duration(seconds: 5));

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        
        // Debug: Print all available location fields
        print('🔍 DEBUG - All placemark fields:');
        print('  locality: ${place.locality}');
        print('  subLocality: ${place.subLocality}');
        print('  administrativeArea: ${place.administrativeArea}');
        print('  subAdministrativeArea: ${place.subAdministrativeArea}');
        print('  country: ${place.country}');
        print('  postalCode: ${place.postalCode}');
        print('  thoroughfare: ${place.thoroughfare}');
        print('  subThoroughfare: ${place.subThoroughfare}');
        
        // Priority order: locality (city) > subAdministrativeArea (district) > administrativeArea (state)
        String? city;
        if (place.locality != null && place.locality!.isNotEmpty) {
          city = place.locality;
          print('🎯 Using locality: $city');
        } else if (place.subAdministrativeArea != null && place.subAdministrativeArea!.isNotEmpty) {
          city = place.subAdministrativeArea;
          print('🎯 Using subAdministrativeArea: $city');
        } else if (place.administrativeArea != null && place.administrativeArea!.isNotEmpty) {
          city = place.administrativeArea;
          print('🎯 Using administrativeArea: $city');
        } else if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          city = place.subLocality;
          print('🎯 Using subLocality (fallback): $city');
        }
        
        final state = place.administrativeArea ?? 'Unknown';

        if (city != null && city.isNotEmpty) {
          final normalizedCity = _normalizeCityName(city);
          print('✅ Final detected city: $normalizedCity');

          return City(
            name: normalizedCity,
            state: state,
            latitude: latitude,
            longitude: longitude,
          );
        }
      }

      print('No valid city found in placemarks');
      return null;
    } catch (e) {
      print('Error getting city name: $e');
      return null;
    }
  }

  /// Saves the patient city to Firestore
  Future<bool> savePatientCityToFirestore(
    String uid,
    String city, {
    bool isManual = false,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final patientRef = firestore.collection('patients').doc(uid);

      await patientRef.set({
        'city': city,
        'cityDetectedAt': FieldValue.serverTimestamp(),
        'citySource': isManual ? 'manual' : 'auto',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print(
        'Successfully saved ${isManual ? "manual" : "auto"} city "$city" for patient $uid',
      );
      return true;
    } catch (e) {
      print('Error saving city to Firestore: $e');
      return false;
    }
  }

  /// Gets the saved city for a patient from Firestore
  Future<String?> getPatientCityFromFirestore(String uid) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final patientDoc = await firestore.collection('patients').doc(uid).get();

      if (patientDoc.exists && patientDoc.data() != null) {
        return patientDoc.data()!['city'] as String?;
      }

      return null;
    } catch (e) {
      print('Error getting patient city from Firestore: $e');
      return null;
    }
  }

  /// Normalizes city names to lowercase and handles common variations
  String _normalizeCityName(String cityName) {
    // Convert to lowercase and remove extra spaces
    String normalized = cityName.toLowerCase().trim();
    
    print('🔧 Normalizing city: "$cityName" -> "$normalized"');

    // Handle common variations and abbreviations
    final cityVariations = {
      // Delhi variations
      'new delhi': 'delhi',
      'ncr': 'delhi',
      'gurugram': 'delhi',
      'gurgaon': 'delhi',
      'noida': 'delhi',
      'ghaziabad': 'delhi',
      'faridabad': 'delhi',
      'greater noida': 'delhi',
      'national capital territory of delhi': 'delhi',
      'delhi division': 'delhi',
      'central delhi': 'delhi',
      'north delhi': 'delhi',
      'south delhi': 'delhi',
      'east delhi': 'delhi',
      'west delhi': 'delhi',
      
      // Dehradun variations
      'dehra dun': 'dehradun',
      'dehradoon': 'dehradun',
      
      // Mumbai variations
      'mumbai': 'mumbai',
      'bombay': 'mumbai',
      'greater mumbai': 'mumbai',
      
      // Bangalore variations
      'bangalore': 'bangalore',
      'bengaluru': 'bangalore',
      'bengalooru': 'bangalore',
      
      // Other major cities
      'hyderabad': 'hyderabad',
      'chennai': 'chennai',
      'madras': 'chennai',
      'kolkata': 'kolkata',
      'calcutta': 'kolkata',
      'pune': 'pune',
      'poona': 'pune',
      'ahmedabad': 'ahmedabad',
      'amdavad': 'ahmedabad',
      'jaipur': 'jaipur',
      'lucknow': 'lucknow',
      'kanpur': 'kanpur',
      'nagpur': 'nagpur',
      'indore': 'indore',
      'thane': 'thane',
      'bhopal': 'bhopal',
      'visakhapatnam': 'visakhapatnam',
      'vizag': 'visakhapatnam',
      'pimpri chinchwad': 'pimpri chinchwad',
      'patna': 'patna',
      'vadodara': 'vadodara',
      'baroda': 'vadodara',
      'ludhiana': 'ludhiana',
      'agra': 'agra',
      'nashik': 'nashik',
      'faridabad': 'faridabad',
      'meerut': 'meerut',
      'rajkot': 'rajkot',
      'kalyan dombivali': 'kalyan dombivali',
      'vasai virar': 'vasai virar',
      'varanasi': 'varanasi',
      'banaras': 'varanasi',
      'srinagar': 'srinagar',
      'aurangabad': 'aurangabad',
      'dhanbad': 'dhanbad',
      'amritsar': 'amritsar',
      'navi mumbai': 'navi mumbai',
      'allahabad': 'allahabad',
      'prayagraj': 'allahabad',
      'ranchi': 'ranchi',
      'howrah': 'howrah',
      'coimbatore': 'coimbatore',
      'jabalpur': 'jabalpur',
      'gwalior': 'gwalior',
      'vijayawada': 'vijayawada',
      'jodhpur': 'jodhpur',
      'madurai': 'madurai',
      'raipur': 'raipur',
      'kota': 'kota',
      'chandigarh': 'chandigarh',
      'guwahati': 'guwahati',
      'solapur': 'solapur',
      'hubballi dharwad': 'hubballi dharwad',
      'hubli': 'hubballi dharwad',
      'tiruchirappalli': 'tiruchirappalli',
      'trichy': 'tiruchirappalli',
      'bareilly': 'bareilly',
      'moradabad': 'moradabad',
      'mysore': 'mysore',
      'mysuru': 'mysore',
      'tiruppur': 'tiruppur',
      'gurgaon': 'gurgaon',
      'aligarh': 'aligarh',
      'jalandhar': 'jalandhar',
      'bhubaneswar': 'bhubaneswar',
      'salem': 'salem',
      'warangal': 'warangal',
      'guntur': 'guntur',
      'bhiwandi': 'bhiwandi',
      'saharanpur': 'saharanpur',
      'gorakhpur': 'gorakhpur',
      'bikaner': 'bikaner',
      'amravati': 'amravati',
      'noida': 'noida',
      'jamshedpur': 'jamshedpur',
      'bhilai nagar': 'bhilai nagar',
      'cuttack': 'cuttack',
      'firozabad': 'firozabad',
      'kochi': 'kochi',
      'cochin': 'kochi',
      'bhavnagar': 'bhavnagar',
      'dehradun': 'dehradun',
      'durgapur': 'durgapur',
      'asansol': 'asansol',
      'rourkela': 'rourkela',
      'nanded': 'nanded',
      'kolhapur': 'kolhapur',
      'ajmer': 'ajmer',
      'akola': 'akola',
      'gulbarga': 'gulbarga',
      'jamnagar': 'jamnagar',
      'ujjain': 'ujjain',
      'loni': 'loni',
      'siliguri': 'siliguri',
      'jhansi': 'jhansi',
      'ulhasnagar': 'ulhasnagar',
      'nellore': 'nellore',
      'jammu': 'jammu',
      'sangli miraj kupwad': 'sangli miraj kupwad',
      'belgaum': 'belgaum',
      'mangalore': 'mangalore',
      'ambattur': 'ambattur',
      'tirunelveli': 'tirunelveli',
      'malegaon': 'malegaon',
      'gaya': 'gaya',
      'jalgaon': 'jalgaon',
      'udaipur': 'udaipur',
      'maheshtala': 'maheshtala',
    };

    final mappedCity = cityVariations[normalized] ?? normalized;
    print('🔧 After mapping: "$mappedCity"');

    // Convert back to title case for supported cities
    if (mappedCity == 'delhi') return 'Delhi';
    if (mappedCity == 'dehradun') return 'Dehradun';

    // For other cities, convert to proper title case
    return _toTitleCase(mappedCity);
  }
  
  /// Convert string to title case
  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  /// Checks if the detected city is one of our supported cities
  bool isSupportedCity(String city) {
    final supportedCities = {
      'Delhi', 'Dehradun', 'Mumbai', 'Bangalore', 'Hyderabad', 
      'Chennai', 'Kolkata', 'Pune', 'Ahmedabad', 'Jaipur',
      'Lucknow', 'Kanpur', 'Nagpur', 'Indore', 'Thane',
      'Bhopal', 'Visakhapatnam', 'Patna', 'Vadodara', 'Ludhiana',
      'Agra', 'Nashik', 'Faridabad', 'Meerut', 'Rajkot',
      'Kalyan Dombivali', 'Vasai Virar', 'Varanasi', 'Srinagar',
      'Aurangabad', 'Dhanbad', 'Amritsar', 'Navi Mumbai', 'Allahabad',
      'Ranchi', 'Howrah', 'Coimbatore', 'Jabalpur', 'Gwalior',
      'Vijayawada', 'Jodhpur', 'Madurai', 'Raipur', 'Kota',
      'Chandigarh', 'Guwahati', 'Solapur', 'Hubballi Dharwad',
      'Tiruchirappalli', 'Bareilly', 'Moradabad', 'Mysore',
      'Tiruppur', 'Gurgaon', 'Aligarh', 'Jalandhar', 'Bhubaneswar',
      'Salem', 'Warangal', 'Guntur', 'Bhiwandi', 'Saharanpur',
      'Gorakhpur', 'Bikaner', 'Amravati', 'Noida', 'Jamshedpur',
      'Bhilai Nagar', 'Cuttack', 'Firozabad', 'Kochi', 'Bhavnagar',
      'Durgapur', 'Asansol', 'Rourkela', 'Nanded', 'Kolhapur',
      'Ajmer', 'Akola', 'Gulbarga', 'Jamnagar', 'Ujjain',
      'Loni', 'Siliguri', 'Jhansi', 'Ulhasnagar', 'Nellore',
      'Jammu', 'Sangli Miraj Kupwad', 'Belgaum', 'Mangalore',
      'Ambattur', 'Tirunelveli', 'Malegaon', 'Gaya', 'Jalgaon',
      'Udaipur', 'Maheshtala'
    };
    return supportedCities.contains(city);
  }
}
