import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/city.dart';
import '../providers/cities_provider.dart';
import '../providers/location_provider.dart';
import '../services/location_service.dart';

class LocationSelector extends ConsumerStatefulWidget {
  final bool autoClose;
  final Function(City)? onCitySelected;

  const LocationSelector({
    super.key,
    this.autoClose = true,
    this.onCitySelected,
  });

  @override
  ConsumerState<LocationSelector> createState() => _LocationSelectorState();
}

class _LocationSelectorState extends ConsumerState<LocationSelector> {
  final TextEditingController _searchController = TextEditingController();
  final LocationService _locationService = LocationService();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    final position = await _locationService.getCurrentLocation();
    if (position != null) {
      final city = await _locationService.getCityFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (city != null) {
        await ref.read(locationProvider.notifier).setCity(city);
        if (widget.onCitySelected != null) {
          widget.onCitySelected!(city);
        }
        if (widget.autoClose && mounted) {
          Navigator.pop(context);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final citiesAsync = ref.watch(
      filteredCitiesProvider(_searchController.text),
    );

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                style: GoogleFonts.poppins(color: Colors.black87, fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'Search cities...',
                  hintStyle: GoogleFonts.poppins(color: Colors.grey),
                  border: InputBorder.none,
                ),
                onChanged: (value) {
                  setState(() {});
                },
                autofocus: true,
              )
            : Text('Select Location', style: GoogleFonts.poppins()),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _searchController.clear();
                }
                _isSearching = !_isSearching;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Current location button
          ListTile(
            leading: const Icon(Icons.my_location, color: Colors.blue),
            title: Text('Use current location', style: GoogleFonts.poppins()),
            onTap: _getCurrentLocation,
          ),
          const Divider(),
          // Cities list
          Expanded(
            child: citiesAsync.when(
              data: (cities) {
                if (cities.isEmpty) {
                  return Center(
                    child: Text(
                      'No cities found',
                      style: GoogleFonts.poppins(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: cities.length,
                  itemBuilder: (context, index) {
                    final city = cities[index];
                    return ListTile(
                      title: Text(city.name, style: GoogleFonts.poppins()),
                      subtitle: Text(
                        city.state,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      onTap: () async {
                        await ref.read(locationProvider.notifier).setCity(city);
                        if (widget.onCitySelected != null) {
                          widget.onCitySelected!(city);
                        }
                        if (widget.autoClose && mounted) {
                          Navigator.pop(context);
                        }
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(
                child: Text(
                  'Error loading cities',
                  style: GoogleFonts.poppins(color: Colors.red),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
