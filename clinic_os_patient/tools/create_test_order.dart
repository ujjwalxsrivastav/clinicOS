import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

Future<void> main() async {
  // Initialize Firebase
  await Firebase.initializeApp();
  
  print('🚀 Creating test order for tracking...');
  
  // Create a test order
  final testOrder = {
    'id': 'test_order_123',
    'userId': 'test_user',
    'pharmacyName': 'Kapoor Pharmacy',
    'pharmacyId': 'kapoor_pharmacy_cp',
    'items': [
      {
        'name': 'Paracetamol 500mg',
        'quantity': 2,
        'price': 25.0,
      },
      {
        'name': 'Cetirizine 10mg',
        'quantity': 1,
        'price': 15.0,
      }
    ],
    'total': 65.0,
    'deliveryAddress': 'Connaught Place, New Delhi, Delhi 110001',
    'deliveryFee': 25.0,
    'status': 'confirmed',
    'orderTime': FieldValue.serverTimestamp(),
    'estimatedDeliveryTime': DateTime.now().add(const Duration(minutes: 30)).millisecondsSinceEpoch,
  };
  
  try {
    // Add order to Firestore
    await FirebaseFirestore.instance
        .collection('medicine_orders')
        .doc('test_order_123')
        .set(testOrder);
    
    print('✅ Test order created successfully!');
    print('📱 Order ID: test_order_123');
    print('🏪 Pharmacy: Kapoor Pharmacy');
    print('💰 Total: ₹65.0');
    print('📍 Address: Connaught Place, New Delhi');
    
    // Also create initial rider location (mock)
    await FirebaseFirestore.instance
        .collection('rider_locations')
        .doc('rider_123')
        .set({
      'latitude': 28.6304,  // Near Connaught Place
      'longitude': 77.2177,
      'timestamp': FieldValue.serverTimestamp(),
      'orderId': 'test_order_123',
      'riderStatus': 'confirmed',
      'accuracy': 5.0,
    });
    
    print('📍 Initial rider location set near Connaught Place');
    print('\n🎯 Now you can test the tracking flow:');
    print('1. Go to Order History');
    print('2. Find the test order');
    print('3. Click "Track" button');
    print('4. Open Rider Dashboard and accept the order');
    print('5. Watch real-time location updates!');
    
  } catch (e) {
    print('❌ Error creating test order: $e');
  }
}
