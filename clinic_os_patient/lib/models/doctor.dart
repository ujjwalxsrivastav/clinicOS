import 'package:cloud_firestore/cloud_firestore.dart';

/// Doctor model representing a doctor in the system
class Doctor {
  final String id;
  final String name;
  final String city;
  final String specialty;
  final int fee;
  final List<String> workingDays;
  final String startTime;
  final String endTime;
  final int slotDurationMinutes;
  final String photoUrl;
  final double rating;
  final String bio;
  final DateTime createdAt;
  final DateTime updatedAt;

  Doctor({
    required this.id,
    required this.name,
    required this.city,
    required this.specialty,
    required this.fee,
    required this.workingDays,
    required this.startTime,
    required this.endTime,
    required this.slotDurationMinutes,
    required this.photoUrl,
    required this.rating,
    required this.bio,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create Doctor from Firestore document
  factory Doctor.fromFirestore(String id, Map<String, dynamic> data) {
    final photoUrl = data['photoUrl'] ?? '';
    print('🔍 Loading doctor $id with photoUrl: "$photoUrl"');

    return Doctor(
      id: id,
      name: data['name'] ?? '',
      city: data['city'] ?? '',
      specialty: data['specialty'] ?? '',
      fee: (data['fee'] ?? 0).toInt(),
      workingDays: List<String>.from(data['workingDays'] ?? []),
      startTime: data['startTime'] ?? '',
      endTime: data['endTime'] ?? '',
      slotDurationMinutes: (data['slotDurationMinutes'] ?? 30).toInt(),
      photoUrl: photoUrl,
      rating: (data['rating'] ?? 0.0).toDouble(),
      bio: data['bio'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert Doctor to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'city': city,
      'specialty': specialty,
      'fee': fee,
      'workingDays': workingDays,
      'startTime': startTime,
      'endTime': endTime,
      'slotDurationMinutes': slotDurationMinutes,
      'photoUrl': photoUrl,
      'rating': rating,
      'bio': bio,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Get formatted working hours string
  String get formattedWorkingHours {
    if (workingDays.isEmpty) return '';

    final days = workingDays.length > 3
        ? '${workingDays.first.substring(0, 3)}–${workingDays.last.substring(0, 3)}'
        : workingDays.map((day) => day.substring(0, 3)).join('–');

    return '$days • $startTime–$endTime';
  }

  /// Get formatted fee with currency
  String get formattedFee {
    return '₹$fee';
  }

  /// Get rating as stars
  String get ratingStars {
    final fullStars = rating.floor();
    final hasHalfStar = rating - fullStars >= 0.5;

    return '⭐' * fullStars + (hasHalfStar ? '⭐' : '');
  }

  /// Get initials for avatar fallback
  String get initials {
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  /// Copy with optional parameters
  Doctor copyWith({
    String? id,
    String? name,
    String? city,
    String? specialty,
    int? fee,
    List<String>? workingDays,
    String? startTime,
    String? endTime,
    int? slotDurationMinutes,
    String? photoUrl,
    double? rating,
    String? bio,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Doctor(
      id: id ?? this.id,
      name: name ?? this.name,
      city: city ?? this.city,
      specialty: specialty ?? this.specialty,
      fee: fee ?? this.fee,
      workingDays: workingDays ?? this.workingDays,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      slotDurationMinutes: slotDurationMinutes ?? this.slotDurationMinutes,
      photoUrl: photoUrl ?? this.photoUrl,
      rating: rating ?? this.rating,
      bio: bio ?? this.bio,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
