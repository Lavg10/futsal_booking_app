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
  String ownerId = 'owner-1',
  String userId = 'user-1',
  String status = Booking.statusPending,
}) {
  return Booking(
    id: Booking.idFor(groundId: groundId, date: date, slotId: slotId),
    groundId: groundId,
    ownerId: ownerId,
    userId: userId,
    date: date,
    slotId: slotId,
    start: start,
    end: end,
    price: 1200,
    status: status,
  );
}

void main() {
  test(
    'creates a pending request and rejects a second request for the same slot',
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
      expect(stored.data()?['status'], Booking.statusPending);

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

  test('approving a request marks it confirmed and holds the slot', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = BookingRepository(firestore);
    final booking = _booking(
      groundId: 'ground-1',
      date: '2026-12-02',
      slotId: 'slot-1',
    );

    await repository.createBooking(booking);
    await repository.approveBooking(booking.id);

    final stored = await firestore
        .collection(AppConstants.bookingsCollection)
        .doc(booking.id)
        .get();
    expect(stored.data()?['status'], Booking.statusConfirmed);
    expect(stored.data()?['reviewedAt'], isNotNull);

    await expectLater(
      repository.createBooking(booking),
      throwsA(isA<SlotUnavailableException>()),
    );
  });

  test('rejecting a request frees the slot for a new request', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = BookingRepository(firestore);
    final first = _booking(
      groundId: 'ground-1',
      date: '2026-12-02',
      slotId: 'slot-1',
    );

    await repository.createBooking(first);
    await repository.rejectBooking(first.id);

    final rejected = await firestore
        .collection(AppConstants.bookingsCollection)
        .doc(first.id)
        .get();
    expect(rejected.data()?['status'], Booking.statusRejected);

    await repository.createBooking(
      _booking(
        groundId: 'ground-1',
        date: '2026-12-02',
        slotId: 'slot-1',
        userId: 'user-2',
      ),
    );

    final rebooked = await firestore
        .collection(AppConstants.bookingsCollection)
        .doc(first.id)
        .get();
    expect(rebooked.data()?['status'], Booking.statusPending);
    expect(rebooked.data()?['userId'], 'user-2');
  });

  test('watches owner and user bookings', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = BookingRepository(firestore);

    await repository.createBooking(
      _booking(groundId: 'ground-1', date: '2026-12-02', slotId: 'slot-1'),
    );
    await repository.createBooking(
      _booking(
        groundId: 'ground-2',
        date: '2026-12-03',
        slotId: 'slot-1',
        ownerId: 'owner-2',
        userId: 'user-2',
      ),
    );

    final ownerBookings = await repository.watchOwnerBookings('owner-1').first;
    expect(ownerBookings.map((booking) => booking.groundId), ['ground-1']);

    final userBookings = await repository.watchUserBookings('user-2').first;
    expect(userBookings.map((booking) => booking.groundId), ['ground-2']);
  });
}
