import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/core/constants/app_constants.dart';
import 'package:futsal_app/features/booking/data/booking_repository.dart';
import 'package:futsal_app/features/booking/domain/booking.dart';

Booking _booking({
  required String groundId,
  required String date,
  required String slotId,
  String start = '08:00',
  String end = '09:00',
}) {
  return Booking(
    id: Booking.idFor(groundId: groundId, date: date, slotId: slotId),
    groundId: groundId,
    ownerId: 'owner-1',
    userId: 'user-1',
    date: date,
    slotId: slotId,
    start: start,
    end: end,
    price: 1200,
    status: Booking.statusConfirmed,
  );
}

void main() {
  test(
    'creates a booking and rejects a second booking for the same slot',
    () async {
      final firestore = FakeFirebaseFirestore();
      final repository = BookingRepository(firestore);
      final booking = _booking(
        groundId: 'ground-1',
        date: '2026-12-02',
        slotId: 'slot-1',
      );

      await repository.createBooking(booking);

      final stored = await firestore
          .collection(AppConstants.bookingsCollection)
          .doc(booking.id)
          .get();
      expect(stored.exists, isTrue);
      expect(stored.data()?['groundDate'], 'ground-1|2026-12-02');
      expect(stored.data()?['userId'], 'user-1');
      expect(stored.data()?['status'], Booking.statusConfirmed);

      await expectLater(
        repository.createBooking(booking),
        throwsA(isA<SlotUnavailableException>()),
      );
    },
  );

  test('watches bookings for a ground and date in start order', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = BookingRepository(firestore);
    final query = BookingQuery(groundId: 'ground-1', date: '2026-12-02');

    await repository.createBooking(
      _booking(
        groundId: 'ground-1',
        date: '2026-12-02',
        slotId: 'slot-2',
        start: '18:00',
        end: '19:00',
      ),
    );
    await repository.createBooking(
      _booking(
        groundId: 'ground-1',
        date: '2026-12-02',
        slotId: 'slot-1',
        start: '08:00',
        end: '09:00',
      ),
    );
    await repository.createBooking(
      _booking(groundId: 'ground-2', date: '2026-12-02', slotId: 'slot-1'),
    );

    final bookings = await repository.watchBookings(query).first;

    expect(bookings.map((booking) => booking.slotId), ['slot-1', 'slot-2']);
  });
}
