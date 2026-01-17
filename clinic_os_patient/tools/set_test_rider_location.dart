import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

Future<void> main() async {
  // Initialize Firebase
  await Firebase.initializeApp();
  
  print('📍 Setting test rider location...');
  
  try {
    // Set rider location to a test location (near Delhi)
    await FirebaseFirestore.instance
        .collection('rider_locations')
        .doc('rider_123')
        .set({
      'latitude': 28.6304,  // Near Connaught Place, Delhi
      'longitude': 77.2177,
      'timestamp': FieldValue.serverTimestamp(),
      'orderId': null, // Allow any order for testing
      'riderStatus': 'confirmed',
      'accuracy': 5.0,
    });
    
    print('✅ Test rider location set successfully!');
    print('📍 Location: 28.6304, 77.2177 (Near Connaught Place)');
    print('🆔 Order ID: null (works for any order)');
    print('\n🎯 Now test the tracking:');
    print('1. Go to Order History');
    print('2. Click "Track" on any order');
    print('3. You should see rider location on map');
    
  } catch (e) {
    print('❌ Error setting rider location: $e');
  }
}
