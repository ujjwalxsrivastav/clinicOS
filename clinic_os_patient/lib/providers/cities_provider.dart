import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/city.dart';

/// Provider for all Indian cities
final indianCitiesProvider = FutureProvider<List<City>>((ref) async {
  // Load cities from JSON asset
  final String jsonString = await rootBundle.loadString(
    'assets/indian_cities.json',
  );
  final List<dynamic> jsonList = json.decode(jsonString);
  return jsonList.map((json) => City.fromMap(json)).toList();
});

/// Provider for filtered cities based on search query
final filteredCitiesProvider = FutureProvider.family<List<City>, String>((
  ref,
  query,
) async {
  final cities = await ref.watch(indianCitiesProvider.future);
  if (query.isEmpty) {
    return cities.take(10).toList(); // Return top 10 major cities
  }

  final lowercaseQuery = query.toLowerCase();
  return cities
      .where(
        (city) =>
            city.name.toLowerCase().contains(lowercaseQuery) ||
            city.state.toLowerCase().contains(lowercaseQuery),
      )
      .take(10) // Limit results to 10
      .toList();
});
