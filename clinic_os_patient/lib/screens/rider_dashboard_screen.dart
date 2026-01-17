import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'dart:ui' as ui;
import '../models/pharmacy.dart';

class RiderDashboardScreen extends StatefulWidget {
  const RiderDashboardScreen({super.key});

  @override
  State<RiderDashboardScreen> createState() => _RiderDashboardScreenState();
}

class _RiderDashboardScreenState extends State<RiderDashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  
  // Rider state
  List<MedicineOrder> _availableOrders = [];
  MedicineOrder? _currentOrder;
  bool _isLoading = true;
  bool _isOnline = false;
  Position? _currentPosition;
  
  // Map related
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  LatLng? _riderLocation;
  LatLng? _customerLocation;
  BitmapDescriptor? _riderIcon;
  BitmapDescriptor? _customerIcon;
  
  // Real-time tracking
  Timer? _locationUpdateTimer;
  StreamSubscription<DocumentSnapshot>? _orderSubscription;
  
  // UI state
  bool _showMap = false;
  final String _riderStatus = 'offline';
  double? _distanceToCustomer;
  String? _estimatedTime;
  
  @override
  void initState() {
    super.initState();
    _loadAvailableOrders();
    _requestLocationPermissionAndGetLocation();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));
    
    _initializeRider();
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _initializeRider() async {
    await _getCurrentLocation();
    await _loadAvailableOrders();
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }

      _currentPosition = await Geolocator.getCurrentPosition();
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  Future<void> _loadAvailableOrders() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('medicine_orders')
          .where('status', isEqualTo: 'confirmed')
          .get();

      final orders = querySnapshot.docs
          .map((doc) => MedicineOrder.fromJson(doc.data()))
          .toList();

      setState(() {
        _availableOrders = orders;
      });
    } catch (e) {
      print('Error loading orders: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topRight,
            radius: 1.5,
            colors: [
              Color(0xFF1A237E),
              Color(0xFF0A0E27),
              Color(0xFF000051),
            ],
            stops: [0.0, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Rider Header
              _buildRiderHeader(),
              
              // Online/Offline Toggle
              _buildOnlineToggle(),
              
              // Main Content
              Expanded(
                child: _isLoading
                    ? _buildLoadingState()
                    : _currentOrder != null
                        ? _buildCurrentOrderView()
                        : _buildAvailableOrdersList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRiderHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF00D4AA)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.delivery_dining,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rider Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Ready to deliver medicines',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.pushReplacementNamed(context, '/login');
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.logout,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnlineToggle() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.15),
            Colors.white.withOpacity(0.05),
          ],
        ),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _isOnline 
                  ? const Color(0xFF00D4AA).withOpacity(0.2)
                  : Colors.grey.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _isOnline ? Icons.radio_button_checked : Icons.radio_button_off,
              color: _isOnline ? const Color(0xFF00D4AA) : Colors.grey,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isOnline ? 'You are Online' : 'You are Offline',
                  style: TextStyle(
                    color: _isOnline ? const Color(0xFF00D4AA) : Colors.grey,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _isOnline 
                      ? 'Ready to accept orders'
                      : 'Go online to receive orders',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      _currentPosition != null ? Icons.gps_fixed : Icons.gps_not_fixed,
                      size: 12,
                      color: _currentPosition != null 
                          ? const Color(0xFF00D4AA) 
                          : Colors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _currentPosition != null 
                          ? 'GPS Ready' 
                          : 'GPS Required',
                      style: TextStyle(
                        color: _currentPosition != null 
                            ? const Color(0xFF00D4AA) 
                            : Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Switch(
            value: _isOnline,
            onChanged: (value) {
              HapticFeedback.lightImpact();
              setState(() {
                _isOnline = value;
              });
              if (value) {
                _startLocationTracking();
              }
            },
            activeThumbColor: const Color(0xFF00D4AA),
            activeTrackColor: const Color(0xFF00D4AA).withOpacity(0.3),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(
        color: Color(0xFF6C63FF),
      ),
    );
  }

  Widget _buildAvailableOrdersList() {
    if (!_isOnline) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off,
                size: 64,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Go Online to Accept Orders',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Turn on the online toggle to start receiving delivery requests',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    if (_availableOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF6C63FF).withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inbox,
                size: 64,
                color: Color(0xFF6C63FF),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No Orders Available',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Waiting for new delivery requests...',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _availableOrders.length,
      itemBuilder: (context, index) {
        final order = _availableOrders[index];
        return _buildOrderCard(order);
      },
    );
  }

  Widget _buildOrderCard(MedicineOrder order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.15),
            Colors.white.withOpacity(0.05),
          ],
        ),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF00D4AA).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_pharmacy,
                  color: Color(0xFF00D4AA),
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.pharmacyName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${order.items.length} items • ₹${order.total.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          Row(
            children: [
              const Icon(
                Icons.location_on,
                color: Color(0xFF6C63FF),
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.deliveryAddress,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    // TODO: Show order details
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: Colors.white.withOpacity(0.3),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'View Details',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _acceptOrder(order),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00D4AA),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Accept Order',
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

  Widget _buildCurrentOrderView() {
    if (_currentOrder == null) return Container();
    
    if (_showMap) {
      return Column(
        children: [
          // Map View (MAXIMUM size like Uber/Zomato)
          Expanded(
            flex: 12,
            child: _buildRiderMapView(),
          ),
          // Compact delivery info
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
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
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D4AA),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.navigation,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Delivering to Customer',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _currentOrder!.deliveryAddress,
                            style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (_distanceToCustomer != null && _estimatedTime != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6C63FF).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${_distanceToCustomer!.toStringAsFixed(1)} km • $_estimatedTime',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF6C63FF),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _updateOrderStatus('delivered'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00D4AA),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle, color: Colors.white, size: 18),
                        label: Text(
                          'Mark Delivered',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        setState(() {
                          _showMap = false;
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.1),
                        padding: const EdgeInsets.all(12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Icon(Icons.close, color: Colors.white, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }
    
    // Order Details View
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Current Order Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF00D4AA).withOpacity(0.2),
                    const Color(0xFF6C63FF).withOpacity(0.2),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFF00D4AA).withOpacity(0.3),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00D4AA),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.local_shipping,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Active Delivery',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _currentOrder!.pharmacyName,
                              style: GoogleFonts.inter(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6C63FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'LIVE',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Color(0xFF6C63FF),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _currentOrder!.deliveryAddress,
                          style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Navigation and Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      setState(() {
                        _showMap = true;
                      });
                      _initializeRiderMap();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.navigation, color: Colors.white, size: 20),
                    label: Text(
                      'Navigate to Customer',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _updateOrderStatus('delivered'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00D4AA),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle, color: Colors.white),
                    label: Text(
                      'Mark Delivered',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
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
  }

  Future<void> _acceptOrder(MedicineOrder order) async {
    HapticFeedback.mediumImpact();
    
    try {
      // Update order status to 'preparing'
      await FirebaseFirestore.instance
          .collection('medicine_orders')
          .doc(order.id)
          .update({
        'status': 'preparing',
        'riderId': 'rider_123', // In real app, use actual rider ID
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _currentOrder = order;
        _availableOrders.remove(order);
      });

      _startLocationTracking();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order accepted successfully!'),
          backgroundColor: Color(0xFF00D4AA),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to accept order. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updateOrderStatus(String status) async {
    if (_currentOrder == null) return;
    
    HapticFeedback.mediumImpact();
    
    try {
      await FirebaseFirestore.instance
          .collection('medicine_orders')
          .doc(_currentOrder!.id)
          .update({
        'status': status,
        '${status}At': FieldValue.serverTimestamp(),
      });

      if (status == 'delivered') {
        setState(() {
          _currentOrder = null;
        });
        _loadAvailableOrders();
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order marked as ${status.replaceAll('_', ' ')}!'),
          backgroundColor: const Color(0xFF00D4AA),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update order status.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _startLocationTracking() async {
    if (_currentPosition == null) {
      print('❌ No current position available, requesting location...');
      await _requestLocationPermissionAndGetLocation();
      if (_currentPosition == null) {
        print('❌ Still no location available, cannot start tracking');
        return;
      }
    }
    
    print('🚴 Starting location tracking for order: ${_currentOrder?.id}');
    
    // Update rider location in real-time every 3 seconds for better tracking
    Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (_currentOrder == null || !_isOnline) {
        print('❌ Stopping location tracking - No current order or offline');
        timer.cancel();
        return;
      }
      
      try {
        // Get fresh location every time for accurate tracking
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          forceAndroidLocationManager: false,
          timeLimit: const Duration(seconds: 10),
        );
        
        // Update current position
        _currentPosition = position;
        
        print('📍 Updating REAL location: ${position.latitude}, ${position.longitude}');
        print('📍 Location accuracy: ${position.accuracy} meters');
        
        await FirebaseFirestore.instance
            .collection('rider_locations')
            .doc('rider_123')
            .set({
          'latitude': position.latitude,
          'longitude': position.longitude,
          'timestamp': FieldValue.serverTimestamp(),
          'orderId': _currentOrder!.id,
          'riderStatus': _currentOrder!.status,
          'accuracy': position.accuracy,
        });
        
        print('✅ Location updated successfully');
        
      } catch (e) {
        print('❌ Error updating location: $e');
      }
    });
  }

  Future<void> _requestLocationPermissionAndGetLocation() async {
    print('🔐 Requesting location permissions...');
    
    // Check if location services are enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      print('❌ Location services are disabled');
      _showLocationDialog('Location services are disabled. Please enable location services.');
      return;
    }

    // Check location permissions
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      print('⚠️ Location permission denied, requesting...');
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        print('❌ Location permissions are denied');
        _showLocationDialog('Location permissions are denied. Please allow location access.');
        return;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      print('❌ Location permissions are permanently denied');
      _showLocationDialog('Location permissions are permanently denied. Please enable them in settings.');
      return;
    }

    // Get current location
    try {
      print('📍 Getting current location...');
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      setState(() {
        _currentPosition = position;
      });
      
      print('✅ Location obtained: ${position.latitude}, ${position.longitude}');
      print('📍 Accuracy: ${position.accuracy} meters');
      
    } catch (e) {
      print('❌ Error getting location: $e');
      _showLocationDialog('Failed to get current location. Please try again.');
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
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _requestLocationPermissionAndGetLocation();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
              ),
              child: const Text(
                'Retry',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  // RIDER MAP METHODS - Uber/Zomato Style Navigation
  
  Widget _buildRiderMapView() {
    // Default location (Delhi) if customer location not available
    final defaultLocation = const LatLng(28.6139, 77.2090);
    final mapCenter = _customerLocation ?? defaultLocation;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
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
            print('✅ Rider map created successfully');
          },
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
        ),
      ),
    );
  }

  Future<void> _initializeRiderMap() async {
    print('🗺️ Initializing rider map...');
    
    // Create custom icons
    await _createCustomIcons();
    
    // Get rider's current location
    await _getRiderLocation();
    
    // Set customer location from order
    if (_currentOrder != null) {
      // Parse customer location from order (you might need to adjust this based on your data structure)
      _customerLocation = const LatLng(28.6139, 77.2090); // Default for now
    }
    
    // Update markers
    _updateRiderMapMarkers();
    
    // Start real-time location tracking
    _startRiderLocationTracking();
  }

  Future<void> _createCustomIcons() async {
    try {
      // Create custom rider icon (orange bike)
      _riderIcon = await _createCustomMarker(
        Icons.two_wheeler,
        Colors.orange,
        Colors.white,
      );

      // Create custom customer icon (green home)
      _customerIcon = await _createCustomMarker(
        Icons.home,
        Colors.green,
        Colors.white,
      );
      
      print('✅ Custom icons created successfully');
    } catch (e) {
      print('❌ Error creating custom icons: $e');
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
    
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2,
      paint,
    );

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
      Offset(
        (size - textPainter.width) / 2,
        (size - textPainter.height) / 2,
      ),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Future<void> _getRiderLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
      
      setState(() {
        _riderLocation = LatLng(position.latitude, position.longitude);
      });
      
      print('✅ Rider location obtained: ${position.latitude}, ${position.longitude}');
    } catch (e) {
      print('❌ Error getting rider location: $e');
      // Use default location
      setState(() {
        _riderLocation = const LatLng(28.6139, 77.2090);
      });
    }
  }

  void _updateRiderMapMarkers() {
    _markers.clear();
    
    // Add rider marker with CUSTOM BIKE icon
    if (_riderLocation != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('rider'),
          position: _riderLocation!,
          icon: _riderIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
          infoWindow: const InfoWindow(
            title: '🏍️ You (Rider)',
            snippet: 'Your current location',
          ),
        ),
      );
    }
    
    // Add customer marker with CUSTOM HOME icon
    if (_customerLocation != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('customer'),
          position: _customerLocation!,
          icon: _customerIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: const InfoWindow(
            title: '🏠 Customer Location',
            snippet: 'Delivery destination',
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
      
      // Calculate distance and ETA
      _calculateDistanceAndETA();
    }
    
    if (mounted) {
      setState(() {});
    }
  }

  void _calculateDistanceAndETA() {
    if (_riderLocation != null && _customerLocation != null) {
      // Calculate distance using Geolocator
      _distanceToCustomer = Geolocator.distanceBetween(
        _riderLocation!.latitude,
        _riderLocation!.longitude,
        _customerLocation!.latitude,
        _customerLocation!.longitude,
      ) / 1000; // Convert to kilometers
      
      // Calculate ETA based on 30 km/h average speed
      double timeInHours = _distanceToCustomer! / 30;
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
      
      print('📏 Distance: ${_distanceToCustomer!.toStringAsFixed(1)} km, ETA: $_estimatedTime');
    }
  }

  void _startRiderLocationTracking() {
    // Update rider location every 5 seconds for smooth tracking
    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (!mounted || !_showMap || _currentOrder == null) {
        timer.cancel();
        return;
      }
      
      try {
        // ENHANCED: Multi-tier GPS for RELEASE VERSION with extended timeouts
        Position position;
        
        // First attempt with high accuracy (LONGER timeout for release)
        try {
          position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
            timeLimit: const Duration(seconds: 15), // Increased from 8 to 15
          );
          print('✅ Rider high accuracy location obtained (Release)');
        } catch (e) {
          print('⚠️ Rider high accuracy failed, trying medium: $e');
          
          // Fallback to medium accuracy
          try {
            position = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.medium,
              timeLimit: const Duration(seconds: 25), // Extended timeout
            );
            print('✅ Rider medium accuracy location obtained (Release)');
          } catch (e2) {
            print('⚠️ Rider medium accuracy failed, trying low: $e2');
            
            // Final fallback to low accuracy
            try {
              position = await Geolocator.getCurrentPosition(
                desiredAccuracy: LocationAccuracy.low,
                timeLimit: const Duration(seconds: 35), // Extended timeout
              );
              print('✅ Rider low accuracy location obtained (Release)');
            } catch (e3) {
              print('⚠️ All GPS attempts failed, using last known position: $e3');
              // Try to get last known position
              position = await Geolocator.getLastKnownPosition() ?? 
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
              print('✅ Using rider last known/default location (Release)');
            }
          }
        }
        
        if (!mounted) return;
        
        setState(() {
          _riderLocation = LatLng(position.latitude, position.longitude);
        });
        
        _updateRiderMapMarkers();
        
        print('✅ Rider location updated (RELEASE): ${position.latitude}, ${position.longitude}');
        print('📍 Rider accuracy: ${position.accuracy} meters');
        
        // Update Firebase with rider location (with error handling)
        try {
          await FirebaseFirestore.instance
              .collection('rider_locations')
              .doc('rider_123')
              .set({
            'latitude': position.latitude,
            'longitude': position.longitude,
            'timestamp': FieldValue.serverTimestamp(),
            'orderId': _currentOrder!.id,
            'riderStatus': 'delivering',
            'accuracy': position.accuracy,
            'lastUpdated': DateTime.now().toIso8601String(),
            'releaseVersion': true, // Mark as release version update
          });
          print('✅ Firebase rider location updated successfully (Release)');
        } catch (firebaseError) {
          print('❌ Firebase update failed: $firebaseError');
          // Continue anyway, don't block location updates
        }
        
      } catch (e) {
        print('❌ Error updating rider location (RELEASE): $e');
        // Don't block the timer, continue with next update
      }
    });
  }

}
