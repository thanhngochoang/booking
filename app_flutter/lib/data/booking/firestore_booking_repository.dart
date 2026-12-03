import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:photobooking/data/booking/firestore_booking_mapping.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/backend/backend_config.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';

class FirestoreBookingRepository implements BookingRepository {
  FirestoreBookingRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _customFunctions = functions;

  final FirebaseFirestore _db;
  final FirebaseFunctions? _customFunctions;

  FirebaseFunctions get _functions =>
      _customFunctions ??
      FirebaseFunctions.instanceFor(region: functionsRegion);

  CollectionReference<Map<String, dynamic>> get _bookingsCol =>
      _db.collection('bookings');

  @override
  Stream<Booking?> watchBooking(String id) {
    return _bookingsCol.doc(id).snapshots().map((snap) {
      final data = snap.data();
      if (data == null) return null;
      return bookingFromFirestore(snap.id, data);
    });
  }

  @override
  Future<Booking?> getBooking(String id) async {
    final snap = await _bookingsCol.doc(id).get();
    final data = snap.data();
    if (data == null) return null;
    return bookingFromFirestore(snap.id, data);
  }

  @override
  Stream<List<Booking>> watchCustomerBookings(String customerId) {
    return _bookingsCol
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map(
          (qs) => qs.docs
              .map((d) => bookingFromFirestore(d.id, d.data()))
              .whereType<Booking>()
              .where((b) => b.status != BookingStatus.draft)
              .toList(),
        );
  }

  @override
  Stream<List<Booking>> watchPhotographerBookings(String photographerId) {
    return _bookingsCol
        .where('photographerId', isEqualTo: photographerId)
        .snapshots()
        .map(
          (qs) => qs.docs
              .map((d) => bookingFromFirestore(d.id, d.data()))
              .whereType<Booking>()
              .where((b) => b.status != BookingStatus.draft)
              .toList(),
        );
  }

  @override
  Stream<List<Booking>> watchAssignedBookings(String uid) {
    // Equality filters only: the automatic indexes serve it. `assignStatus`
    // leaves out a collaborator's pending S27 offer (`assigneeId` set,
    // `assignStatus` unassigned until accepted; it lives in S27.06/S27.07),
    // and the rules can only allow the query with it.
    return _bookingsCol
        .where('assigneeId', isEqualTo: uid)
        .where('assignStatus', isEqualTo: 'assigned')
        .snapshots()
        .map(
          (qs) => qs.docs
              .map((d) => bookingFromFirestore(d.id, d.data()))
              .whereType<Booking>()
              .where((b) => b.status != BookingStatus.draft)
              .toList(),
        );
  }

  @override
  Stream<BookingContactSnapshot?> watchBookingContact(String bookingId) {
    return _bookingsCol
        .doc(bookingId)
        .collection('private')
        .doc('contact')
        .snapshots()
        .map((snap) => bookingContactFromFirestore(snap.data()));
  }

  @override
  Stream<List<BookingEventRecord>> watchEvents(String bookingId) {
    return _bookingsCol
        .doc(bookingId)
        .collection('events')
        .orderBy('at')
        .snapshots()
        .map(
          (qs) => qs.docs
              .map((d) => bookingEventRecordFromFirestore(d.id, bookingId, d.data()))
              .whereType<BookingEventRecord>()
              .toList(),
        );
  }

  @override
  Stream<BookingMilestones?> watchMilestones(String bookingId) {
    return _bookingsCol
        .doc(bookingId)
        .collection('milestones')
        .snapshots()
        .map(
          (qs) => BookingMilestones.fromDocs({
            for (final d in qs.docs) d.id: d.data(),
          }),
        );
  }

  Future<T> _call<T>(
    String name,
    Map<String, dynamic> data,
    T Function(dynamic) parse,
  ) async {
    try {
      final res = await _functions
          .httpsCallable(
            name,
            options: HttpsCallableOptions(timeout: const Duration(seconds: 15)),
          )
          .call<Object?>(data);
      return parse(res.data);
    } on FirebaseFunctionsException catch (e) {
      final details = e.details;
      final code = details is Map && details['code'] is String
          ? details['code'] as String
          : e.message ?? e.code;
      final field = details is Map && details['field'] is String
          ? details['field'] as String
          : null;
      throw BookingException(code, field: field);
    }
  }

  @override
  Future<Booking> createBooking({
    required String photographerId,
    required String serviceId,
    required String day,
    required String start,
    required BookingPlace place,
    String? note,
    int? expectedPrice,
    List<AddonPick> addons = const [],
    BookingPlace? pickup,
    int? expectedTotal,
    String? spotScheduleId,
    String? slotOfferId,
    BookingEntryRequest? entry,
  }) async {
    return _call(
      'createBooking',
      {
        'photographerId': photographerId,
        'serviceId': serviceId,
        'day': day,
        'start': start,
        'place': {
          'name': place.name,
          if (place.lat != null && place.lng != null)
            'point': {'lat': place.lat, 'lng': place.lng},
        },
        'note': ?note,
        'expectedPrice': ?expectedPrice,
        if (addons.isNotEmpty)
          'addons': [for (final a in addons) a.toPayload()],
        if (pickup != null)
          'pickup': {
            'name': pickup.name,
            if (pickup.lat != null && pickup.lng != null)
              'point': {'lat': pickup.lat, 'lng': pickup.lng},
          },
        'expectedTotal': ?expectedTotal,
        'spotScheduleId': ?spotScheduleId,
        'slotOfferId': ?slotOfferId,
        'entry': ?entry?.toCallable(),
      },
      (raw) {
        final map = (raw as Map).cast<String, dynamic>();
        final booking = bookingFromFirestore(map['id'] as String, map);
        if (booking == null) throw const BookingException('invalid_response');
        return booking;
      },
    );
  }

  @override
  Future<BookingCheckout> createPayment({
    required String bookingId,
    required PayMethod method,
  }) async {
    return _call(
      'createPayment',
      {'bookingId': bookingId, 'method': method.code},
      (raw) {
        final checkout = bookingCheckoutFrom(
          raw is Map ? raw['checkout'] : null,
        );
        if (checkout == null) throw const BookingException('invalid_response');
        return checkout;
      },
    );
  }

  @override
  Future<CheckPaymentResponse> checkPayment({required String bookingId}) async {
    return _call('checkPayment', {'bookingId': bookingId}, (raw) {
      final map = (raw as Map).cast<String, dynamic>();
      final bookingMap = map['booking'] != null
          ? (map['booking'] as Map).cast<String, dynamic>()
          : null;
      return CheckPaymentResponse(
        paid: map['paid'] as bool,
        booking: bookingMap != null
            ? bookingFromFirestore(bookingMap['id'] as String, bookingMap)
            : null,
      );
    });
  }

  @override
  Future<String> confirmFakePayment({
    required String paymentId,
    FakeTransferKind kind = FakeTransferKind.exact,
  }) async {
    return _call(
      'confirmFakePayment',
      {'paymentId': paymentId, 'kind': kind.code},
      (raw) => (raw as Map)['outcome'] as String,
    );
  }

  @override
  Future<Booking> transitionBooking({
    required String bookingId,
    required String action,
    String? reason,
    bool keepTickets = false,
  }) async {
    return _call(
      'transitionBooking',
      {
        'bookingId': bookingId,
        'action': action,
        'reason': ?reason,
        if (keepTickets) 'keepTickets': true,
      },
      (raw) {
        final map = (raw as Map).cast<String, dynamic>();
        final booking = bookingFromFirestore(map['id'] as String, map);
        if (booking == null) throw const BookingException('invalid_response');
        return booking;
      },
    );
  }

  @override
  Future<BookingStatus> answerShootHappened(
    String bookingId, {
    required bool happened,
  }) => _call(
    'answerShootHappened',
    {'bookingId': bookingId, 'happened': happened},
    (raw) {
      final status = bookingStatusFromCode(
        raw is Map ? raw['status'] as String? : null,
      );
      if (status == null) throw const BookingException('invalid_response');
      return status;
    },
  );

  @override
  Future<Booking> cancelLateDelivery({required String bookingId}) async {
    final res = await _call<Map<String, dynamic>>(
      'cancelLateDelivery',
      {'bookingId': bookingId},
      (raw) => raw is Map ? raw.cast<String, dynamic>() : const {},
    );
    final updated = await getBooking(bookingId);
    if (updated != null) return updated;
    if (res.containsKey('customerId')) {
      final parsed = bookingFromFirestore(bookingId, res);
      if (parsed != null) return parsed;
    }
    throw const BookingException('invalid_response');
  }

  Booking _bookingOf(dynamic raw) {
    final map = (raw as Map).cast<String, dynamic>();
    final booking = bookingFromFirestore(map['id'] as String, map);
    if (booking == null) throw const BookingException('invalid_response');
    return booking;
  }

  @override
  Future<Booking> assign(
    String bookingId,
    String assigneeId, {
    bool collaborator = false,
    int? agreedFee,
  }) => _call(
    'assignBooking',
    assignBookingPayload(
      bookingId,
      assigneeId,
      collaborator: collaborator,
      agreedFee: agreedFee,
    ),
    _bookingOf,
  );

  @override
  Future<Booking> requestChange(String bookingId, {String? note}) => _call(
    'requestAssigneeChange',
    {'bookingId': bookingId, 'note': ?note},
    _bookingOf,
  );

  @override
  Future<Booking> declineChange(String bookingId, String reason) => _call(
    'declineAssigneeChange',
    {'bookingId': bookingId, 'reason': reason},
    _bookingOf,
  );

  @override
  Future<Booking> returnAssignment(String bookingId, {String? reason}) =>
      _call(
        'returnAssignment',
        {'bookingId': bookingId, 'reason': ?reason},
        _bookingOf,
      );
}
