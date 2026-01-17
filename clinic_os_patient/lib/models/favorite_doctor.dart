import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing a favorite doctor entry
class FavoriteDoctor {
  final String doctorId;
  final DateTime addedAt;
  final String?
  lastBookingId; // Optional reference to last booking for quick rebooking

  const FavoriteDoctor({
    required this.doctorId,
    required this.addedAt,
    this.lastBookingId,
  });

  /// Create from Firestore data
  factory FavoriteDoctor.fromFirestore(Map<String, dynamic> data) {
    return FavoriteDoctor(
      doctorId: data['doctorId'] as String,
      addedAt: (data['addedAt'] as Timestamp).toDate(),
      lastBookingId: data['lastBookingId'] as String?,
    );
  }

  /// Convert to Firestore data
  Map<String, dynamic> toFirestore() {
    return {
      'doctorId': doctorId,
      'addedAt': Timestamp.fromDate(addedAt),
      'lastBookingId': lastBookingId,
    };
  }

  /// Create copy with optional field updates
  FavoriteDoctor copyWith({
    String? doctorId,
    DateTime? addedAt,
    String? lastBookingId,
  }) {
    return FavoriteDoctor(
      doctorId: doctorId ?? this.doctorId,
      addedAt: addedAt ?? this.addedAt,
      lastBookingId: lastBookingId ?? this.lastBookingId,
    );
  }
}
