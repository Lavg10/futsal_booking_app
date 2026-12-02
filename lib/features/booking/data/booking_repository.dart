import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/booking.dart';

class SlotUnavailableException implements Exception {
  const SlotUnavailableException();

  String get message => 'This slot has already been booked.';

  @override
  String toString() => message;
}

class BookingQuery {
  const BookingQuery({required this.groundId, required this.date});

  final String groundId;
  final String date;

  String get key => '$groundId|$date';

  @override
  bool operator ==(Object other) {
    return other is BookingQuery &&
        other.groundId == groundId &&
        other.date == date;
  }

  @override
  int get hashCode => Object.hash(groundId, date);
}

class BookingRepository {
  const BookingRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _firestore.collection(AppConstants.bookingsCollection);

  Stream<List<Booking>> watchBookings(BookingQuery query) {
    return _bookings.where('groundDate', isEqualTo: query.key).snapshots().map((
      snapshot,
    ) {
      final bookings = snapshot.docs.map(Booking.fromFirestore).toList();
      bookings.sort((a, b) => a.start.compareTo(b.start));
      return bookings;
    });
  }

  Future<void> createBooking(Booking booking) async {
    final reference = _bookings.doc(booking.id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (snapshot.exists) {
        throw const SlotUnavailableException();
      }
      transaction.set(reference, booking.toMap());
    });
  }
}

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(FirebaseFirestore.instance);
});

final groundBookingsProvider =
    StreamProvider.family<List<Booking>, BookingQuery>((ref, query) {
      return ref.watch(bookingRepositoryProvider).watchBookings(query);
    });
