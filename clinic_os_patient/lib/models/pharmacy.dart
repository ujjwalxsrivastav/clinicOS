class Pharmacy {
  final String id;
  final String name;
  final String address;
  final String city;
  final double latitude;
  final double longitude;
  final String phone;
  final String email;
  final double rating;
  final int reviewCount;
  final String imageUrl;
  final bool isOpen;
  final String openTime;
  final String closeTime;
  final List<String> services;
  final double deliveryFee;
  final int deliveryTime; // in minutes
  final Map<String, Medicine> medicines;

  Pharmacy({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.phone,
    required this.email,
    required this.rating,
    required this.reviewCount,
    required this.imageUrl,
    required this.isOpen,
    required this.openTime,
    required this.closeTime,
    required this.services,
    required this.deliveryFee,
    required this.deliveryTime,
    required this.medicines,
  });

  factory Pharmacy.fromJson(Map<String, dynamic> json) {
    Map<String, Medicine> medicinesMap = {};
    if (json['medicines'] != null) {
      (json['medicines'] as Map<String, dynamic>).forEach((key, value) {
        medicinesMap[key] = Medicine.fromJson(value);
      });
    }

    return Pharmacy(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      phone: json['phone'] ?? '',
      email: json['email'] ?? '',
      rating: (json['rating'] ?? 0.0).toDouble(),
      reviewCount: json['reviewCount'] ?? 0,
      imageUrl: json['imageUrl'] ?? '',
      isOpen: json['isOpen'] ?? true,
      openTime: json['openTime'] ?? '09:00',
      closeTime: json['closeTime'] ?? '22:00',
      services: List<String>.from(json['services'] ?? []),
      deliveryFee: (json['deliveryFee'] ?? 0.0).toDouble(),
      deliveryTime: json['deliveryTime'] ?? 30,
      medicines: medicinesMap,
    );
  }

  Map<String, dynamic> toJson() {
    Map<String, dynamic> medicinesJson = {};
    medicines.forEach((key, value) {
      medicinesJson[key] = value.toJson();
    });

    return {
      'id': id,
      'name': name,
      'address': address,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone,
      'email': email,
      'rating': rating,
      'reviewCount': reviewCount,
      'imageUrl': imageUrl,
      'isOpen': isOpen,
      'openTime': openTime,
      'closeTime': closeTime,
      'services': services,
      'deliveryFee': deliveryFee,
      'deliveryTime': deliveryTime,
      'medicines': medicinesJson,
    };
  }
}

class Medicine {
  final String id;
  final String name;
  final String description;
  final String category;
  final double price;
  final String unit; // tablet, syrup, etc.
  final int quantity;
  final String imageUrl;
  final bool requiresPrescription;
  final String manufacturer;
  final String composition;
  final List<String> uses;
  final List<String> sideEffects;
  final String dosage;

  Medicine({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    required this.unit,
    required this.quantity,
    required this.imageUrl,
    required this.requiresPrescription,
    required this.manufacturer,
    required this.composition,
    required this.uses,
    required this.sideEffects,
    required this.dosage,
  });

  factory Medicine.fromJson(Map<String, dynamic> json) {
    return Medicine(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      category: json['category'] ?? '',
      price: (json['price'] ?? 0.0).toDouble(),
      unit: json['unit'] ?? 'tablet',
      quantity: json['quantity'] ?? 0,
      imageUrl: json['imageUrl'] ?? '',
      requiresPrescription: json['requiresPrescription'] ?? false,
      manufacturer: json['manufacturer'] ?? '',
      composition: json['composition'] ?? '',
      uses: List<String>.from(json['uses'] ?? []),
      sideEffects: List<String>.from(json['sideEffects'] ?? []),
      dosage: json['dosage'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'unit': unit,
      'quantity': quantity,
      'imageUrl': imageUrl,
      'requiresPrescription': requiresPrescription,
      'manufacturer': manufacturer,
      'composition': composition,
      'uses': uses,
      'sideEffects': sideEffects,
      'dosage': dosage,
    };
  }

  Medicine copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    double? price,
    String? unit,
    int? quantity,
    String? imageUrl,
    bool? requiresPrescription,
    String? manufacturer,
    String? composition,
    List<String>? uses,
    List<String>? sideEffects,
    String? dosage,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      price: price ?? this.price,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      imageUrl: imageUrl ?? this.imageUrl,
      requiresPrescription: requiresPrescription ?? this.requiresPrescription,
      manufacturer: manufacturer ?? this.manufacturer,
      composition: composition ?? this.composition,
      uses: uses ?? this.uses,
      sideEffects: sideEffects ?? this.sideEffects,
      dosage: dosage ?? this.dosage,
    );
  }
}

class MedicineOrder {
  final String id;
  final String userId;
  final String pharmacyId;
  final String pharmacyName;
  final List<OrderItem> items;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final String status; // pending, confirmed, preparing, out_for_delivery, delivered, cancelled
  final DateTime orderTime;
  final DateTime? deliveryTime;
  final String deliveryAddress;
  final String paymentMethod;
  final String paymentStatus; // pending, paid, failed
  final String? notes;
  final String? deliveryBoyId;
  final double? latitude;
  final double? longitude;

  MedicineOrder({
    required this.id,
    required this.userId,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.status,
    required this.orderTime,
    this.deliveryTime,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.paymentStatus,
    this.notes,
    this.deliveryBoyId,
    this.latitude,
    this.longitude,
  });

  factory MedicineOrder.fromJson(Map<String, dynamic> json) {
    return MedicineOrder(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      pharmacyId: json['pharmacyId'] ?? '',
      pharmacyName: json['pharmacyName'] ?? '',
      items: (json['items'] as List<dynamic>?)
          ?.map((item) => OrderItem.fromJson(item))
          .toList() ?? [],
      subtotal: (json['subtotal'] ?? 0.0).toDouble(),
      deliveryFee: (json['deliveryFee'] ?? 0.0).toDouble(),
      total: (json['total'] ?? 0.0).toDouble(),
      status: json['status'] ?? 'pending',
      orderTime: DateTime.parse(json['orderTime']),
      deliveryTime: json['deliveryTime'] != null 
          ? DateTime.parse(json['deliveryTime'])
          : null,
      deliveryAddress: json['deliveryAddress'] ?? '',
      paymentMethod: json['paymentMethod'] ?? '',
      paymentStatus: json['paymentStatus'] ?? 'pending',
      notes: json['notes'],
      deliveryBoyId: json['deliveryBoyId'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'pharmacyId': pharmacyId,
      'pharmacyName': pharmacyName,
      'items': items.map((item) => item.toJson()).toList(),
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'total': total,
      'status': status,
      'orderTime': orderTime.toIso8601String(),
      'deliveryTime': deliveryTime?.toIso8601String(),
      'deliveryAddress': deliveryAddress,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'notes': notes,
      'deliveryBoyId': deliveryBoyId,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}

class OrderItem {
  final String medicineId;
  final String medicineName;
  final double price;
  final int quantity;
  final String unit;
  final String imageUrl;

  OrderItem({
    required this.medicineId,
    required this.medicineName,
    required this.price,
    required this.quantity,
    required this.unit,
    required this.imageUrl,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      medicineId: json['medicineId'] ?? '',
      medicineName: json['medicineName'] ?? '',
      price: (json['price'] ?? 0.0).toDouble(),
      quantity: json['quantity'] ?? 0,
      unit: json['unit'] ?? 'tablet',
      imageUrl: json['imageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'medicineId': medicineId,
      'medicineName': medicineName,
      'price': price,
      'quantity': quantity,
      'unit': unit,
      'imageUrl': imageUrl,
    };
  }

  double get total => price * quantity;
}
