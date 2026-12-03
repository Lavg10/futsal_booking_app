import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  const Booking({
    required this.id,
    required this.groundId,
    required this.ownerId,
    required this.userId,
    required this.date,
    required this.slotId,
    required this.start,
    required this.end,
    required this.price,
    required this.status,
    this.groundName = '',
    this.userName = '',
    this.userPhone = '',
    this.createdAt,
    this.reviewedAt,
  });

  static const statusPending = 'pending';
  static const statusConfirmed = 'confirmed';
  static const statusRejected = 'rejected';
  static const statusCancelled = 'cancelled';

  final String id;
  final String groundId;
  final String ownerId;
  final String userId;
  final String date;
  final String slotId;
  final String start;
  final String end;
  final double price;
  final String status;
  final String groundName;
  final String userName;
  final String userPhone;
  final DateTime? createdAt;
  final DateTime? reviewedAt;

  bool get isPending => status == statusPending;

  bool get isConfirmed => status == statusConfirmed;

  bool get isRejected => status == statusRejected;

  bool get isCancelled => status == statusCancelled;

  bool get isActive => isPending || isConfirmed;

  String get groundDate => '$groundId|$date';

  static String idFor({
    required String groundId,
    required String date,
    required String slotId,
  }) {
    return '${groundId}_${date}_$slotId';
  }

  factory Booking.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return Booking(
      id: doc.id,
      groundId: data['groundId'] as String? ?? '',
      ownerId: data['ownerId'] as String? ?? '',
      userId: data['userId'] as String? ?? '',
      date: data['date'] as String? ?? '',
      slotId: data['slotId'] as String? ?? '',
      start: data['start'] as String? ?? '',
      end: data['end'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      status: data['status'] as String? ?? statusPending,
      groundName: data['groundName'] as String? ?? '',
      userName: data['userName'] as String? ?? '',
      userPhone: data['userPhone'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'groundId': groundId,
    'ownerId': ownerId,
    'userId': userId,
    'date': date,
    'groundDate': groundDate,
    'slotId': slotId,
    'start': start,
    'end': end,
    'price': price,
    'status': status,
    'groundName': groundName,
    'userName': userName,
    'userPhone': userPhone,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
