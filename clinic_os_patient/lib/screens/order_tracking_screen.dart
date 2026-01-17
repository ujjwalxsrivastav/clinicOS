import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'dart:ui' as ui;
import '../models/pharmacy.dart';

class OrderTrackingScreen extends StatefulWidget {
  final MedicineOrder order;

  const OrderTrackingScreen({super.key, required this.order});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  GoogleMapController? _mapController;
  StreamSubscription<DocumentSnapshot>? _locationSubscription;
  StreamSubscription<DocumentSnapshot>? _orderSubscription;

  LatLng? _riderLocation;
  LatLng? _customerLocation;
  String _orderStatus = 'confirmed';
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  bool _isGettingCustomerLocation = false;
  double? _distanceInKm;
  String? _estimatedTime;
  BitmapDescriptor? _homeIcon;
  BitmapDescriptor? _bikeIcon;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(_pulseController);

    _createCustomIcons();
    _initializeTracking();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _locationSubscription?.cancel();
    _orderSubscription?.cancel();
    super.dispose();
  }

  Future<void> _createCustomIcons() async {
    try {
      // Create custom home icon for customer (green circle with home icon)
      _homeIcon = await _createCustomMarker(
        Icons.home,
        Colors.green,
        Colors.white,
      );

      // Create custom bike icon for rider (orange circle with bike icon)
      _bikeIcon = await _createCustomMarker(
        Icons.two_wheeler,
        Colors.orange,
        Colors.white,
      );

      print('✅ Custom icons created successfully');
    } catch (e) {
      print('❌ Error creating custom icons: $e');
      // Fallback to default markers
      _homeIcon = BitmapDescriptor.defaultMarkerWithHue(
        BitmapDescriptor.hueGreen,
      );
      _bikeIcon = BitmapDescriptor.defaultMarkerWithHue(
        BitmapDescriptor.hueOrange,
      );
    }
  }

  Future<BitmapDescriptor> _createCustomMarker(
    IconData iconData,
    Color backgroundColor,
    Color iconColor,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = 100.0;

    // Draw background circle
    final paint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2, paint);

    // Draw white border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 2,
      borderPaint,
    );

    // Draw icon
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    textPainter.text = TextSpan(
      text: String.fromCharCode(iconData.codePoint),
      style: TextStyle(
        fontSize: size * 0.5,
        fontFamily: iconData.fontFamily,
        color: iconColor,
        fontWeight: FontWeight.bold,
      ),
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset((size - textPainter.width) / 2, (size - textPainter.height) / 2),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);

    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  void _initializeTracking() {
    // Get REAL customer location using GPS
    _getRealCustomerLocation();

    // Start continuous location updates for customer (every 30 seconds)
    Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _getRealCustomerLocation();
      } else {
        timer.cancel();
      }
    });

    // Listen to rider location updates - REAL GPS LOCATION
    _locationSubscription = FirebaseFirestore.instance
        .collection('rider_locations')
        .doc('rider_123')
        .snapshots()
        .listen((snapshot) {
          if (snapshot.exists) {
            final data = snapshot.data() as Map<String, dynamic>;

            print('📡 Received location data: $data');
            print('🆔 Current order ID: ${widget.order.id}');
            print('🆔 Location order ID: ${data['orderId']}');

            // Accept any rider location update for now (production should filter by order ID)
            if (data['latitude'] != null && data['longitude'] != null) {
              print('✅ Valid location update - updating rider position');
              print(
                '🗺️ Rider location: ${data['latitude']}, ${data['longitude']}',
              );
              setState(() {
                _riderLocation = LatLng(data['latitude'], data['longitude']);
              });
              _updateMapMarkers();
              _updateCameraPosition();
              _calculateDistanceAndETA();
            } else {
              print(
                '⚠️ Location update for different order: ${data['orderId']} vs ${widget.order.id}',
              );
            }
          }
        });

    // Listen to order status updates
    _orderSubscription = FirebaseFirestore.instance
        .collection('medicine_orders')
        .doc(widget.order.id)
        .snapshots()
        .listen((snapshot) {
          if (snapshot.exists) {
            final data = snapshot.data() as Map<String, dynamic>;
            setState(() {
              _orderStatus = data['status'] ?? 'confirmed';
            });
          }
        });
  }

  void _updateMapMarkers() {
    _markers.clear();

    // Add customer marker with CUSTOM HOME icon
    if (_customerLocation != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('customer'),
          position: _customerLocation!,
          icon:
              _homeIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: const InfoWindow(
            title: '🏠 Delivery Location',
            snippet: 'Your medicines will be delivered here',
          ),
        ),
      );
    }

    // Add rider marker with CUSTOM BIKE icon
    if (_riderLocation != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('rider'),
          position: _riderLocation!,
          icon:
              _bikeIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
          infoWindow: const InfoWindow(
            title: '🏍️ Delivery Partner',
            snippet: 'Your rider is on the way',
          ),
        ),
      );
    }

    // Update polyline between rider and customer
    if (_riderLocation != null && _customerLocation != null) {
      _polylines.clear();
      _polylines.add(
        Polyline(
          polylineId: const PolylineId('route'),
          points: [_riderLocation!, _customerLocation!],
          color: const Color(0xFF6C63FF),
          width: 3,
          patterns: [PatternItem.dash(20), PatternItem.gap(10)],
        ),
      );
    }

    setState(() {});
  }

  Future<void> _getRealCustomerLocation() async {
    if (!mounted) return;

    setState(() {
      _isGettingCustomerLocation = true;
    });

    print('🏠 Getting REAL customer location for RELEASE VERSION...');

    try {
      // ENHANCED: Check if location services are enabled with retry
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('❌ Location services are disabled for customer');
        // Try to open location settings
        await Geolocator.openLocationSettings();
        // Wait and check again
        await Future.delayed(const Duration(seconds: 2));
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          _showLocationDialog(
            'Location services are disabled. Please enable location services to track your order.',
          );
          return;
        }
      }

      // ENHANCED: Check location permissions with multiple attempts
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        print('⚠️ Customer location permission denied, requesting...');
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('❌ Customer location permissions are denied');
          // Try one more time after a delay
          await Future.delayed(const Duration(seconds: 1));
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            _showLocationDialog(
              'Location permissions are denied. Please allow location access to track your order.',
            );
            return;
          }
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print('❌ Customer location permissions are permanently denied');
        await Geolocator.openAppSettings();
        _showLocationDialog(
          'Location permissions are permanently denied. Please enable them in settings.',
        );
        return;
      }

      // ENHANCED: Get REAL customer location with EXTENDED timeouts for release version
      Position position;

      // First attempt with high accuracy (LONGER timeout for release)
      try {
        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 20), // Increased from 10 to 20
        );
        print('✅ High accuracy location obtained (Release Version)');
      } catch (e) {
        print('⚠️ High accuracy failed, trying medium accuracy: $e');

        // Fallback to medium accuracy (LONGER timeout)
        try {
          position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium,
            timeLimit: const Duration(seconds: 30), // Increased from 15 to 30
          );
          print('✅ Medium accuracy location obtained (Release Version)');
        } catch (e2) {
          print('⚠️ Medium accuracy failed, trying low accuracy: $e2');

          // Final fallback to low accuracy (LONGEST timeout)
          try {
            position = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.low,
              timeLimit: const Duration(seconds: 45), // Increased from 20 to 45
            );
            print('✅ Low accuracy location obtained (Release Version)');
          } catch (e3) {
            print('⚠️ All GPS attempts failed, trying last position: $e3');
            // Try to get last known position
            position =
                await Geolocator.getLastKnownPosition() ??
                Position(
                  latitude: 28.6139,
                  longitude: 77.2090,
                  timestamp: DateTime.now(),
                  accuracy: 1000,
                  altitude: 0,
                  heading: 0,
                  speed: 0,
                  speedAccuracy: 0,
                  altitudeAccuracy: 0,
                  headingAccuracy: 0,
                );
            print('✅ Using last known or default location (Release Version)');
          }
        }
      }

      if (!mounted) return;

      setState(() {
        _customerLocation = LatLng(position.latitude, position.longitude);
        _isGettingCustomerLocation = false;
      });

      print(
        '✅ REAL Customer location obtained (RELEASE): ${position.latitude}, ${position.longitude}',
      );
      print('📍 Accuracy: ${position.accuracy} meters');
      print('⏰ Timestamp: ${position.timestamp}');

      // Update markers after getting customer location
      _updateMapMarkers();

      // Calculate distance if rider location is available
      if (_riderLocation != null) {
        _calculateDistanceAndETA();
      }
    } catch (e) {
      print('❌ Error getting customer location (RELEASE): $e');
      if (!mounted) return;

      setState(() {
        _isGettingCustomerLocation = false;
        // Set a default location (Delhi) so map can still work
        _customerLocation = const LatLng(28.6139, 77.2090);
      });

      // Update markers even with default location
      _updateMapMarkers();

      // Show dialog but don't block the map
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Using default location. Enable GPS for accurate tracking.',
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: () => _getRealCustomerLocation(),
          ),
        ),
      );

      // Update markers with default location
      _updateMapMarkers();
    }
  }

  void _showLocationDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A2E),
          title: const Text(
            'Location Required',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            message,
            style: TextStyle(color: Colors.white.withOpacity(0.8)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _getRealCustomerLocation();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
              ),
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _calculateDistanceAndETA() {
    if (_riderLocation != null && _customerLocation != null) {
      // Calculate distance using Geolocator
      double distanceInMeters = Geolocator.distanceBetween(
        _riderLocation!.latitude,
        _riderLocation!.longitude,
        _customerLocation!.latitude,
        _customerLocation!.longitude,
      );

      _distanceInKm = distanceInMeters / 1000;

      // Calculate ETA (assuming average speed of 30 km/h for delivery)
      double timeInHours = _distanceInKm! / 30;
      int timeInMinutes = (timeInHours * 60).round();

      if (timeInMinutes < 1) {
        _estimatedTime = "< 1 min";
      } else if (timeInMinutes < 60) {
        _estimatedTime = "$timeInMinutes min";
      } else {
        int hours = timeInMinutes ~/ 60;
        int minutes = timeInMinutes % 60;
        _estimatedTime = "${hours}h ${minutes}m";
      }

      print('📏 Distance: ${_distanceInKm!.toStringAsFixed(2)} km');
      print('⏱️ ETA: $_estimatedTime');
    }
  }

  void _updateCameraPosition() {
    if (_mapController != null && _riderLocation != null) {
      _mapController!.animateCamera(CameraUpdate.newLatLng(_riderLocation!));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      body: Column(
        children: [
          // Custom App Bar
          _buildCustomAppBar(),

          // Map View (TRIPLE MAXIMUM size - 3x bigger than Uber/Zomato)
          Expanded(
            flex: 100, // 3x increase from 16 to 48 for MASSIVE map display
            child: _buildMapView(),
          ),

          // Order Status Card
          _buildOrderStatusCard(),
        ],
      ),
    );
  }

  Widget _buildCustomAppBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A237E), Color(0xFF0A0E27)],
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.pop(context);
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Track Your Order',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Order #${widget.order.id.substring(0, 8)}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D4AA).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF00D4AA).withOpacity(0.3),
                    ),
                  ),
                  child: const Icon(
                    Icons.location_on,
                    color: Color(0xFF00D4AA),
                    size: 20,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMapView() {
    // Default location (Delhi) if customer location not available
    final defaultLocation = const LatLng(28.6139, 77.2090);
    final mapCenter = _customerLocation ?? defaultLocation;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: GoogleMap(
          initialCameraPosition: CameraPosition(
            target: mapCenter,
            zoom: _customerLocation != null ? 14 : 10,
          ),
          markers: _markers,
          polylines: _polylines,
          onMapCreated: (GoogleMapController controller) {
            _mapController = controller;
            print('✅ Map created successfully');
          },
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
        ),
      ),
    );
  }

  Widget _buildOrderStatusCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 5, 20, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.15),
            Colors.white.withOpacity(0.05),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status Header
          Row(
            children: [
              _buildStatusIcon(),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getStatusTitle(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _getStatusSubtitle(),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              _buildStatusChip(_orderStatus),
            ],
          ),

          const SizedBox(height: 12),

          // Progress Indicator
          _buildProgressIndicator(),

          const SizedBox(height: 12),

          // Live Location Status
          _buildLiveLocationStatus(),

          const SizedBox(height: 8),

          // Distance and ETA (Uber/Zomato style)
          if (_distanceInKm != null && _estimatedTime != null)
            _buildDistanceAndETA(),

          if (_distanceInKm != null && _estimatedTime != null)
            const SizedBox(height: 8),

          // Location Legend
          _buildLocationLegend(),

          const SizedBox(height: 12),

          // Order Details
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Column(
              children: [
                _buildDetailRow('Pharmacy', widget.order.pharmacyName),
                _buildDetailRow(
                  'Items',
                  '${widget.order.items.length} medicines',
                ),
                _buildDetailRow(
                  'Total Amount',
                  '₹${widget.order.total.toStringAsFixed(2)}',
                ),
                _buildDetailRow(
                  'Delivery Address',
                  widget.order.deliveryAddress,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Action Buttons
          if (_orderStatus != 'delivered')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      // TODO: Call rider functionality
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Calling feature coming soon!'),
                          backgroundColor: Color(0xFF6C63FF),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.white.withOpacity(0.3)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(
                      Icons.phone,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: const Text(
                      'Call Rider',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      // Center map on rider location
                      if (_riderLocation != null && _mapController != null) {
                        _mapController!.animateCamera(
                          CameraUpdate.newLatLngZoom(_riderLocation!, 16),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00D4AA),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(
                      Icons.my_location,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: const Text(
                      'Find Rider',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStatusIcon() {
    IconData icon;
    Color color;

    switch (_orderStatus) {
      case 'confirmed':
        icon = Icons.check_circle;
        color = const Color(0xFF6C63FF);
        break;
      case 'preparing':
        icon = Icons.restaurant;
        color = const Color(0xFFFF6B9D);
        break;
      case 'picked_up':
        icon = Icons.local_shipping;
        color = const Color(0xFFFF5722);
        break;
      case 'delivered':
        icon = Icons.done_all;
        color = const Color(0xFF00D4AA);
        break;
      default:
        icon = Icons.hourglass_empty;
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  String _getStatusTitle() {
    switch (_orderStatus) {
      case 'confirmed':
        return 'Order Confirmed';
      case 'preparing':
        return 'Preparing Your Order';
      case 'picked_up':
        return 'On the Way';
      case 'delivered':
        return 'Delivered Successfully';
      default:
        return 'Processing Order';
    }
  }

  String _getStatusSubtitle() {
    switch (_orderStatus) {
      case 'confirmed':
        return 'Your order has been confirmed and will be prepared soon';
      case 'preparing':
        return 'Pharmacy is preparing your medicines';
      case 'picked_up':
        return 'Rider has picked up your order and is heading your way';
      case 'delivered':
        return 'Your medicines have been delivered successfully';
      default:
        return 'Please wait while we process your order';
    }
  }

  Widget _buildProgressIndicator() {
    final statuses = ['confirmed', 'preparing', 'picked_up', 'delivered'];
    final currentIndex = statuses.indexOf(_orderStatus);

    return Row(
      children: List.generate(statuses.length, (index) {
        final isCompleted = index <= currentIndex;
        final isActive = index == currentIndex;

        return Expanded(
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted
                      ? const Color(0xFF00D4AA)
                      : Colors.white.withOpacity(0.3),
                  border: Border.all(
                    color: isActive
                        ? const Color(0xFF00D4AA)
                        : Colors.white.withOpacity(0.3),
                    width: 2,
                  ),
                ),
              ),
              if (index < statuses.length - 1)
                Expanded(
                  child: Container(
                    height: 2,
                    color: isCompleted
                        ? const Color(0xFF00D4AA)
                        : Colors.white.withOpacity(0.3),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'confirmed':
        color = const Color(0xFF6C63FF);
        break;
      case 'preparing':
        color = const Color(0xFFFF6B9D);
        break;
      case 'picked_up':
        color = const Color(0xFFFF5722);
        break;
      case 'delivered':
        color = const Color(0xFF00D4AA);
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 14,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveLocationStatus() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _riderLocation != null
            ? const Color(0xFF00D4AA).withOpacity(0.1)
            : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _riderLocation != null
              ? const Color(0xFF00D4AA).withOpacity(0.3)
              : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _riderLocation != null ? _pulseAnimation.value : 1.0,
                child: Icon(
                  _riderLocation != null
                      ? Icons.gps_fixed
                      : Icons.gps_not_fixed,
                  color: _riderLocation != null
                      ? const Color(0xFF00D4AA)
                      : Colors.orange,
                  size: 20,
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _isGettingCustomerLocation
                  ? 'Getting your location...'
                  : _customerLocation != null && _riderLocation != null
                  ? 'Live tracking active'
                  : _customerLocation != null
                  ? 'Waiting for rider location...'
                  : 'Getting locations...',
              style: TextStyle(
                color: _customerLocation != null && _riderLocation != null
                    ? const Color(0xFF00D4AA)
                    : Colors.orange,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (_riderLocation != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF00D4AA).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'LIVE',
                style: TextStyle(
                  color: Color(0xFF00D4AA),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLocationLegend() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Customer Location Legend
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '🏠 Your Location',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          // Rider Location Legend
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: Colors.orange,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                '🏍️ Rider Location',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDistanceAndETA() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF6C63FF).withOpacity(0.1),
            const Color(0xFF00D4AA).withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6C63FF).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Distance
          Column(
            children: [
              const Icon(Icons.straighten, color: Color(0xFF6C63FF), size: 24),
              const SizedBox(height: 8),
              Text(
                '${_distanceInKm!.toStringAsFixed(1)} km',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Distance',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          // Divider
          Container(height: 40, width: 1, color: Colors.white.withOpacity(0.3)),
          // ETA
          Column(
            children: [
              const Icon(Icons.access_time, color: Color(0xFF00D4AA), size: 24),
              const SizedBox(height: 8),
              Text(
                _estimatedTime!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'ETA',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
