import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../auth/providers/auth_providers.dart';
import '../domain/booking.dart';

class BookingActionException implements Exception {
  const BookingActionException(this.message);

  final String message;

  @override
  String toString() => message;
}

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

  Stream<List<Booking>> watchOwnerBookings(String ownerId) {
    return _bookings.where('ownerId', isEqualTo: ownerId).snapshots().map((
      snapshot,
    ) {
      final bookings = snapshot.docs.map(Booking.fromFirestore).toList();
      bookings.sort(_newestFirst);
      return bookings;
    });
  }

  Stream<List<Booking>> watchUserBookings(String userId) {
    return _bookings.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      final bookings = snapshot.docs.map(Booking.fromFirestore).toList();
      bookings.sort(_newestFirst);
      return bookings;
    });
  }

  Future<void> createBooking(Booking booking) async {
    final reference = _bookings.doc(booking.id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (snapshot.exists) {
        final status = snapshot.data()?['status'] as String?;
        final reusable =
            status == Booking.statusRejected ||
            status == Booking.statusCancelled;
        if (!reusable) {
          throw const SlotUnavailableException();
        }
      }
      transaction.set(reference, booking.toMap());
    });
  }

  Future<void> approveBooking(String bookingId) {
    return _reviewBooking(bookingId, Booking.statusConfirmed);
  }

  Future<void> rejectBooking(String bookingId) {
    return _reviewBooking(bookingId, Booking.statusRejected);
  }

  Future<void> cancelBooking({
    required String bookingId,
    required String actorId,
  }) async {
    final reference = _bookings.doc(bookingId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) {
        throw const BookingActionException('Booking was not found.');
      }
      final data = snapshot.data() ?? <String, dynamic>{};
      final status = data['status'] as String? ?? '';
      final userId = data['userId'] as String? ?? '';
      final ownerId = data['ownerId'] as String? ?? '';

      if (status == Booking.statusCancelled) return;
      if (status != Booking.statusPending && status != Booking.statusConfirmed) {
        throw const BookingActionException(
          'Only pending or confirmed bookings can be cancelled.',
        );
      }
      if (actorId != userId && actorId != ownerId) {
        throw const BookingActionException(
          'You do not have permission to cancel this booking.',
        );
      }
      if (actorId == userId && status != Booking.statusPending) {
        throw const BookingActionException(
          'You can only cancel a booking before it is confirmed.',
        );
      }

      transaction.update(reference, {
        'status': Booking.statusCancelled,
        'cancelledBy': actorId == userId ? 'user' : 'owner',
        'reviewedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> _reviewBooking(String bookingId, String status) {
    return _bookings.doc(bookingId).update({
      'status': status,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  static int _newestFirst(Booking a, Booking b) {
    final byCreated = (b.createdAt ?? DateTime(0)).compareTo(
      a.createdAt ?? DateTime(0),
    );
    if (byCreated != 0) return byCreated;
    final byDate = b.date.compareTo(a.date);
    if (byDate != 0) return byDate;
    return b.start.compareTo(a.start);
  }
}

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(FirebaseFirestore.instance);
});

final groundBookingsProvider =
    StreamProvider.family<List<Booking>, BookingQuery>((ref, query) {
      return ref.watch(bookingRepositoryProvider).watchBookings(query);
    });

final ownerBookingsProvider = StreamProvider<List<Booking>>((ref) {
  final ownerId = ref.watch(currentUserProvider)?.uid;
  if (ownerId == null) return Stream.value(const <Booking>[]);
  return ref.watch(bookingRepositoryProvider).watchOwnerBookings(ownerId);
});

final userBookingsProvider = StreamProvider<List<Booking>>((ref) {
  final userId = ref.watch(currentUserProvider)?.uid;
  if (userId == null) return Stream.value(const <Booking>[]);
  return ref.watch(bookingRepositoryProvider).watchUserBookings(userId);
});
