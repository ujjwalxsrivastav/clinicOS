import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pharmacy.dart';

class PharmacySeedingService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<void> seedPharmacies() async {
    try {
      // Check if pharmacies already exist
      final existingPharmacies = await _firestore.collection('pharmacies').limit(1).get();
      if (existingPharmacies.docs.isNotEmpty) {
        print('Pharmacies already seeded');
        return;
      }

      print('Seeding pharmacies...');

      // Create medicine data
      final Map<String, Medicine> commonMedicines = _createCommonMedicines();

      // Create pharmacy data
      final List<Pharmacy> pharmacies = [
        // Delhi Pharmacies
        Pharmacy(
          id: 'kapoor_pharmacy_delhi',
          name: 'Kapoor Pharmacy',
          address: 'Shop No. 15, Connaught Place, New Delhi',
          city: 'Delhi',
          latitude: 28.6315,
          longitude: 77.2167,
          phone: '+91 9876543210',
          email: 'kapoor.pharmacy@gmail.com',
          rating: 4.5,
          reviewCount: 234,
          imageUrl: 'https://via.placeholder.com/400x300/6C63FF/FFFFFF?text=Kapoor+Pharmacy',
          isOpen: true,
          openTime: '08:00',
          closeTime: '23:00',
          services: ['Home Delivery', '24/7 Available', 'Prescription Upload', 'Emergency Service'],
          deliveryFee: 25.0,
          deliveryTime: 25,
          medicines: commonMedicines,
        ),

        Pharmacy(
          id: 'ujjwal_pharmacy_delhi',
          name: 'Ujjwal Pharmacy',
          address: 'A-15, Lajpat Nagar II, New Delhi',
          city: 'Delhi',
          latitude: 28.5665,
          longitude: 77.2431,
          phone: '+91 9876543211',
          email: 'ujjwal.pharmacy@gmail.com',
          rating: 4.3,
          reviewCount: 189,
          imageUrl: 'https://via.placeholder.com/400x300/00D4AA/FFFFFF?text=Ujjwal+Pharmacy',
          isOpen: true,
          openTime: '09:00',
          closeTime: '22:00',
          services: ['Home Delivery', 'Prescription Upload', 'Health Checkup'],
          deliveryFee: 20.0,
          deliveryTime: 30,
          medicines: commonMedicines,
        ),

        // Dehradun Pharmacies
        Pharmacy(
          id: 'walia_pharmacy_dehradun',
          name: 'Walia Pharmacy',
          address: 'Rajpur Road, Near Clock Tower, Dehradun',
          city: 'Dehradun',
          latitude: 30.3165,
          longitude: 78.0322,
          phone: '+91 9876543212',
          email: 'walia.pharmacy@gmail.com',
          rating: 4.7,
          reviewCount: 156,
          imageUrl: 'https://via.placeholder.com/400x300/FF6B9D/FFFFFF?text=Walia+Pharmacy',
          isOpen: true,
          openTime: '08:30',
          closeTime: '21:30',
          services: ['Home Delivery', 'Prescription Upload', 'Medicine Consultation'],
          deliveryFee: 15.0,
          deliveryTime: 20,
          medicines: commonMedicines,
        ),

        Pharmacy(
          id: 'pandey_pharmacy_dehradun',
          name: 'Pandey Pharmacy',
          address: 'Gandhi Road, Paltan Bazaar, Dehradun',
          city: 'Dehradun',
          latitude: 30.3253,
          longitude: 78.0348,
          phone: '+91 9876543213',
          email: 'pandey.pharmacy@gmail.com',
          rating: 4.4,
          reviewCount: 203,
          imageUrl: 'https://via.placeholder.com/400x300/FF5722/FFFFFF?text=Pandey+Pharmacy',
          isOpen: true,
          openTime: '09:00',
          closeTime: '22:30',
          services: ['Home Delivery', '24/7 Available', 'Emergency Service'],
          deliveryFee: 18.0,
          deliveryTime: 25,
          medicines: commonMedicines,
        ),

        Pharmacy(
          id: 'krish_pharmacy_dehradun',
          name: 'Krish Pharmacy',
          address: 'Haridwar Road, Near ISBT, Dehradun',
          city: 'Dehradun',
          latitude: 30.3074,
          longitude: 78.0322,
          phone: '+91 9876543214',
          email: 'krish.pharmacy@gmail.com',
          rating: 4.6,
          reviewCount: 178,
          imageUrl: 'https://via.placeholder.com/400x300/14B8A6/FFFFFF?text=Krish+Pharmacy',
          isOpen: true,
          openTime: '08:00',
          closeTime: '23:30',
          services: ['Home Delivery', 'Prescription Upload', 'Health Products', 'Medicine Consultation'],
          deliveryFee: 22.0,
          deliveryTime: 28,
          medicines: commonMedicines,
        ),
      ];

      // Upload to Firestore
      final batch = _firestore.batch();
      
      for (final pharmacy in pharmacies) {
        final docRef = _firestore.collection('pharmacies').doc(pharmacy.id);
        batch.set(docRef, pharmacy.toJson());
      }

      await batch.commit();
      print('Successfully seeded ${pharmacies.length} pharmacies');

    } catch (e) {
      print('Error seeding pharmacies: $e');
      rethrow;
    }
  }

  static Map<String, Medicine> _createCommonMedicines() {
    final List<Medicine> medicines = [
      Medicine(
        id: 'paracetamol_500mg',
        name: 'Paracetamol 500mg',
        description: 'Pain reliever and fever reducer',
        category: 'Pain Relief',
        price: 25.0,
        unit: 'tablet',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/FF6B9D/FFFFFF?text=Paracetamol',
        requiresPrescription: false,
        manufacturer: 'Cipla Ltd',
        composition: 'Paracetamol 500mg',
        uses: ['Fever', 'Headache', 'Body pain', 'Toothache'],
        sideEffects: ['Nausea', 'Stomach upset (rare)'],
        dosage: '1-2 tablets every 4-6 hours',
      ),

      Medicine(
        id: 'ibuprofen_400mg',
        name: 'Ibuprofen 400mg',
        description: 'Anti-inflammatory pain reliever',
        category: 'Pain Relief',
        price: 35.0,
        unit: 'tablet',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/6C63FF/FFFFFF?text=Ibuprofen',
        requiresPrescription: false,
        manufacturer: 'Sun Pharma',
        composition: 'Ibuprofen 400mg',
        uses: ['Inflammation', 'Muscle pain', 'Joint pain', 'Fever'],
        sideEffects: ['Stomach irritation', 'Nausea', 'Dizziness'],
        dosage: '1 tablet every 6-8 hours',
      ),

      Medicine(
        id: 'cetirizine_10mg',
        name: 'Cetirizine 10mg',
        description: 'Antihistamine for allergies',
        category: 'Allergy',
        price: 18.0,
        unit: 'tablet',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/00D4AA/FFFFFF?text=Cetirizine',
        requiresPrescription: false,
        manufacturer: 'Dr. Reddy\'s',
        composition: 'Cetirizine Hydrochloride 10mg',
        uses: ['Allergic rhinitis', 'Skin allergies', 'Itching', 'Hives'],
        sideEffects: ['Drowsiness', 'Dry mouth', 'Fatigue'],
        dosage: '1 tablet once daily',
      ),

      Medicine(
        id: 'levocetirizine_5mg',
        name: 'Levocetirizine 5mg',
        description: 'Advanced antihistamine',
        category: 'Allergy',
        price: 28.0,
        unit: 'tablet',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/14B8A6/FFFFFF?text=Levocetirizine',
        requiresPrescription: false,
        manufacturer: 'Glenmark',
        composition: 'Levocetirizine Dihydrochloride 5mg',
        uses: ['Seasonal allergies', 'Chronic urticaria', 'Allergic conjunctivitis'],
        sideEffects: ['Mild drowsiness', 'Headache', 'Dry mouth'],
        dosage: '1 tablet once daily in evening',
      ),

      Medicine(
        id: 'pantoprazole_40mg',
        name: 'Pantoprazole 40mg',
        description: 'Proton pump inhibitor for acidity',
        category: 'Gastric',
        price: 45.0,
        unit: 'tablet',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/FF5722/FFFFFF?text=Pantoprazole',
        requiresPrescription: true,
        manufacturer: 'Lupin Ltd',
        composition: 'Pantoprazole Sodium 40mg',
        uses: ['GERD', 'Peptic ulcer', 'Acid reflux', 'Heartburn'],
        sideEffects: ['Headache', 'Diarrhea', 'Nausea'],
        dosage: '1 tablet once daily before breakfast',
      ),

      Medicine(
        id: 'omeprazole_20mg',
        name: 'Omeprazole 20mg',
        description: 'Acid reducer for stomach problems',
        category: 'Gastric',
        price: 38.0,
        unit: 'capsule',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/9C27B0/FFFFFF?text=Omeprazole',
        requiresPrescription: true,
        manufacturer: 'Cadila Healthcare',
        composition: 'Omeprazole 20mg',
        uses: ['Gastric ulcer', 'Duodenal ulcer', 'GERD', 'Zollinger-Ellison syndrome'],
        sideEffects: ['Headache', 'Abdominal pain', 'Nausea', 'Diarrhea'],
        dosage: '1 capsule once daily before meal',
      ),

      Medicine(
        id: 'domperidone_10mg',
        name: 'Domperidone 10mg',
        description: 'Anti-nausea and digestive aid',
        category: 'Gastric',
        price: 22.0,
        unit: 'tablet',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/2196F3/FFFFFF?text=Domperidone',
        requiresPrescription: false,
        manufacturer: 'Torrent Pharma',
        composition: 'Domperidone 10mg',
        uses: ['Nausea', 'Vomiting', 'Indigestion', 'Gastric motility'],
        sideEffects: ['Dry mouth', 'Headache', 'Abdominal cramps'],
        dosage: '1 tablet 3 times daily before meals',
      ),

      Medicine(
        id: 'dextromethorphan_syrup',
        name: 'Dextromethorphan Syrup',
        description: 'Cough suppressant syrup',
        category: 'Cough & Cold',
        price: 65.0,
        unit: 'bottle',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/4CAF50/FFFFFF?text=Cough+Syrup',
        requiresPrescription: false,
        manufacturer: 'Himalaya Drug Company',
        composition: 'Dextromethorphan Hydrobromide 15mg/5ml',
        uses: ['Dry cough', 'Throat irritation', 'Cough due to cold'],
        sideEffects: ['Drowsiness', 'Dizziness', 'Nausea'],
        dosage: '5-10ml every 4-6 hours',
      ),

      Medicine(
        id: 'ors_powder',
        name: 'ORS Powder',
        description: 'Oral rehydration solution',
        category: 'Electrolyte',
        price: 12.0,
        unit: 'sachet',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/FFC107/FFFFFF?text=ORS+Powder',
        requiresPrescription: false,
        manufacturer: 'FDC Limited',
        composition: 'Sodium Chloride, Potassium Chloride, Glucose, Sodium Citrate',
        uses: ['Dehydration', 'Diarrhea', 'Vomiting', 'Electrolyte imbalance'],
        sideEffects: ['None (when used as directed)'],
        dosage: '1 sachet dissolved in 200ml water',
      ),

      Medicine(
        id: 'digene_tablet',
        name: 'Digene Tablet',
        description: 'Antacid for quick acidity relief',
        category: 'Gastric',
        price: 15.0,
        unit: 'tablet',
        quantity: 20,
        imageUrl: 'https://via.placeholder.com/200x150/E91E63/FFFFFF?text=Digene',
        requiresPrescription: false,
        manufacturer: 'Abbott Healthcare',
        composition: 'Aluminium Hydroxide, Magnesium Hydroxide, Simethicone',
        uses: ['Acidity', 'Heartburn', 'Gas', 'Indigestion'],
        sideEffects: ['Constipation (rare)', 'Diarrhea (rare)'],
        dosage: '1-2 tablets after meals or as needed',
      ),
    ];

    // Convert to map with medicine ID as key
    Map<String, Medicine> medicineMap = {};
    for (final medicine in medicines) {
      medicineMap[medicine.id] = medicine;
    }

    return medicineMap;
  }

  static Future<void> updateMedicineQuantity(String pharmacyId, String medicineId, int newQuantity) async {
    try {
      await _firestore
          .collection('pharmacies')
          .doc(pharmacyId)
          .update({
        'medicines.$medicineId.quantity': newQuantity,
      });
    } catch (e) {
      print('Error updating medicine quantity: $e');
      rethrow;
    }
  }

  static Future<List<Pharmacy>> getPharmaciesByCity(String city) async {
    try {
      final querySnapshot = await _firestore
          .collection('pharmacies')
          .where('city', isEqualTo: city)
          .get();

      return querySnapshot.docs
          .map((doc) => Pharmacy.fromJson(doc.data()))
          .toList();
    } catch (e) {
      print('Error fetching pharmacies: $e');
      return [];
    }
  }

  static Future<List<Pharmacy>> getAllPharmacies() async {
    try {
      final querySnapshot = await _firestore.collection('pharmacies').get();
      return querySnapshot.docs
          .map((doc) => Pharmacy.fromJson(doc.data()))
          .toList();
    } catch (e) {
      print('Error fetching all pharmacies: $e');
      return [];
    }
  }
}
