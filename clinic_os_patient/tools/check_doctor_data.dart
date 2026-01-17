import 'package:cloud_firestore/cloud_firestore.dart';

/// Quick script to verify and fix doctor photo URLs in Firestore
void main() async {
  print('🔍 Checking doctor data in Firestore...');

  try {
    final firestore = FirebaseFirestore.instance;

    // Check Dr. Ujjwal
    final ujjwalDoc = await firestore.collection('doctors').doc('dr_ujjwal').get();
    if (ujjwalDoc.exists) {
      final data = ujjwalDoc.data()!;
      print('📋 Dr. Ujjwal data:');
      print('  Name: ${data['name']}');
      print('  PhotoURL: "${data['photoUrl']}"');
      print('  Specialty: ${data['specialty']}');

      // Update photo URL if empty or wrong
      if (data['photoUrl'] == null || data['photoUrl'].toString().isEmpty) {
        print('🔄 Updating Dr. Ujjwal photo URL...');
        await firestore.collection('doctors').doc('dr_ujjwal').update({
          'photoUrl': 'https://via.placeholder.com/200x200/0062FF/FFFFFF?text=Dr+U',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Updated Dr. Ujjwal photo URL');
      } else {
        print('✅ Dr. Ujjwal already has photo URL');
      }
    } else {
      print('❌ Dr. Ujjwal document not found');
    }

    // Check Dr. Walia
    final waliaDoc = await firestore.collection('doctors').doc('dr_walia').get();
    if (waliaDoc.exists) {
      final data = waliaDoc.data()!;
      print('📋 Dr. Walia data:');
      print('  Name: ${data['name']}');
      print('  PhotoURL: "${data['photoUrl']}"');

      if (data['photoUrl'] == null || data['photoUrl'].toString().isEmpty) {
        print('🔄 Updating Dr. Walia photo URL...');
        await firestore.collection('doctors').doc('dr_walia').update({
          'photoUrl': 'https://images.unsplash.com/photo-1594829880767-7c71156b2b24?w=200&h=200&fit=crop&crop=face',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Updated Dr. Walia photo URL');
      }
    }

  } catch (e) {
    print('❌ Error: $e');
  }
}
