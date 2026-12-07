import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/firestore_booking_mapping.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/instant/firestore_instant_mapping.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/instant/instant_wire.dart';

import '../events/openapi_schema_check.dart';

const _t = '2026-12-01T02:00:00.000Z';

DateTime _d(int minutes) =>
    DateTime.utc(2026, 12, 1, 2).add(Duration(minutes: minutes));
String _s(int minutes) => _d(minutes).toIso8601String();

/// A customer's full request as the server sends it (every required key).
Map<String, Object?> _wireRequest() => {
  'id': 'req1',
  'customerId': 'cus1',
  'customerName': 'Lan',
  'customerAvatarUrl': 'https://cdn.test/a.jpg',
  'status': 'assigned',
  'packageCode': 'p60',
  'durationMin': 60,
  'photos': 30,
  'genre': 'couple',
  'note': 'Áo dài',
  'meetPoint': {'lat': 10.7746, 'lng': 106.6924, 'name': 'Tao Đàn'},
  'areaLabel': 'Quận 1, TP.HCM',
  'amountVnd': 690000,
  'earningVnd': 690000,
  'platformFeeBp': 0,
  'arrivedCancelPhotographerPercent': 50,
  'payMethod': 'momo',
  'paid': true,
  'committed': true,
  'round': 2,
  'invitedTotal': 4,
  'roundsWithInvites': 2,
  'candidates': [
    {
      'photographerId': 'ph1',
      'name': 'An',
      'avatarUrl': null,
      'verified': true,
      'tomatoPct': 96,
      'reviewCount': 12,
      'completedCount': 30,
      'distanceKm': 1.5,
      'etaMinutes': 6,
      'photos': ['https://cdn.test/1.jpg'],
      'reasons': [
        {'code': 'genre', 'text': 'Chuyên chụp cặp đôi'},
        {'code': 'distance', 'text': 'Gần bạn'},
      ],
    },
  ],
  'offers': [
    {
      'photographerId': 'ph1',
      'name': 'An',
      'avatarUrl': null,
      'tomatoPct': 96,
      'reviewCount': 12,
      'etaMinutes': 6,
      'outcome': 'accepted',
      'expiresAt': _s(1),
    },
    {
      'photographerId': 'ph2',
      'name': 'Bình',
      'avatarUrl': 'https://cdn.test/b.jpg',
      'tomatoPct': 80,
      'reviewCount': 3,
      'etaMinutes': 9,
      'outcome': 'unavailable',
      'expiresAt': null,
    },
  ],
  'pendingInviteIds': ['ph3'],
  'roundEnded': false,
  'photographerId': 'ph1',
  'photographer': {
    'id': 'ph1',
    'name': 'An',
    'avatarUrl': null,
    'verified': true,
    'tomatoPct': 96,
    'reviewCount': 12,
    'completedCount': 30,
  },
  'chatId': 'chat1',
  'etaMinutes': 6,
  'assignedAt': _s(2),
  'freeCancelUntil': _s(7),
  'lateDeadlineAt': _s(20),
  'startedRouteAt': _s(3),
  'arrivedAt': _s(4),
  'startedAt': _s(5),
  'shootEndsAt': _s(65),
  'finishedAt': _s(66),
  'completedAt': _s(67),
  'cancelledAt': _s(8),
  'cancelledBy': 'photographer',
  'cancelRule': 'photographer_cancel',
  'refundPercent': 100,
  'feeVnd': 0,
  'searchDeadlineAt': _s(1),
  'paymentDeadlineAt': _s(9),
};

/// The same request as a Firestore document (instants as DateTime, `paidAt`
/// and `committedAt` instead of the flags).
Map<String, dynamic> _firestoreRequest() {
  final w = _wireRequest();
  DateTime? dt(String k) =>
      w[k] == null ? null : DateTime.parse(w[k]! as String);
  return {
    for (final e in w.entries)
      if (e.key != 'paid' && e.key != 'committed') e.key: e.value,
    'paidAt': _d(1),
    'committedAt': _d(1),
    for (final k in const [
      'assignedAt',
      'freeCancelUntil',
      'lateDeadlineAt',
      'startedRouteAt',
      'arrivedAt',
      'startedAt',
      'shootEndsAt',
      'finishedAt',
      'completedAt',
      'cancelledAt',
      'searchDeadlineAt',
      'paymentDeadlineAt',
    ])
      k: dt(k),
    'offers': [
      for (final o in (w['offers']! as List).cast<Map<String, Object?>>())
        {
          ...o,
          'expiresAt': o['expiresAt'] == null
              ? null
              : DateTime.parse(o['expiresAt']! as String),
        },
    ],
  };
}

void main() {
  final contract = OpenApiSchemaCheck();

  test('the wire request sample conforms to the contract', () {
    expect(contract.validate('InstantRequest', _wireRequest()), isEmpty);
  });

  test('a request maps to exactly what the Firestore mapper gives', () {
    final wire = instantRequestFromJson(_wireRequest());
    final fs = instantRequestFromFirestore('req1', _firestoreRequest());
    expect(wire, isNotNull);
    expect(wire, fs);
    // Spot checks, so equality is not vacuous.
    expect(wire!.status, InstantStatus.assigned);
    expect(wire.payMethod, PayMethod.momo);
    expect(wire.paid, isTrue);
    expect(wire.candidates.single.reasons, ['Chuyên chụp cặp đôi', 'Gần bạn']);
    expect(wire.offers.last.outcome, OfferOutcome.unavailable);
    expect(wire.cancelRule, InstantCancelRule.photographerCancel);
    expect(wire.paymentDeadlineAt, _d(9));
  });

  test('a photographer copy has null payMethod and paymentDeadlineAt', () {
    final json = {
      ..._wireRequest(),
      'payMethod': null,
      'paymentDeadlineAt': null,
      'candidates': const [],
      'offers': const [],
      'pendingInviteIds': const [],
    };
    expect(contract.validate('InstantRequest', json), isEmpty);
    final r = instantRequestFromJson(json)!;
    expect(r.payMethod, isNull);
    expect(r.paymentDeadlineAt, isNull);
    expect(r.candidates, isEmpty);
    expect(
      r,
      instantRequestFromFirestore('req1', {
        ..._firestoreRequest(),
        'payMethod': null,
        'paymentDeadlineAt': null,
        'candidates': const [],
        'offers': const [],
        'pendingInviteIds': const [],
      }),
    );
  });

  test('an unknown status or genre reads as absent, like Firestore', () {
    expect(
      instantRequestFromJson({..._wireRequest(), 'status': 'from_the_future'}),
      isNull,
    );
    expect(
      instantRequestFromJson({..._wireRequest(), 'genre': 'wedding'}),
      isNull,
    );
  });

  test('an offer maps like the Firestore mapper; an unknown outcome expires', () {
    final wire = {
      'id': 'o1',
      'requestId': 'req1',
      'round': 2,
      'offeredAt': _t,
      'expiresAt': _s(1),
      'outcome': 'pending',
      'packageCode': 'p60',
      'durationMin': 60,
      'photos': 30,
      'genre': 'portrait',
      'areaLabel': 'Quận 1',
      'distanceKm': 2.1,
      'etaMinutes': 8,
      'earningVnd': 552000,
      'note': 'Ghi chú',
      'invitedCount': 3,
    };
    expect(contract.validate('InstantOffer', wire), isEmpty);
    final fs = instantOfferFromFirestore('o1', {
      ...wire,
      'offeredAt': DateTime.parse(_t),
      'expiresAt': _d(1),
    });
    expect(instantOfferFromJson(wire), fs);
    expect(
      instantOfferFromJson({...wire, 'outcome': 'weird'})!.outcome,
      OfferOutcome.expired,
    );
    expect(instantOfferFromJson({...wire, 'genre': 'wedding'}), isNull);
  });

  test('the presence maps like the Firestore mapper and is strict', () {
    final row = {
      'online': true,
      'helpReady': true,
      'priceListVersion': 1,
      'cityId': 'hcm',
      'lat': 10.7,
      'lng': 106.7,
      'accuracyM': 20,
      'heartbeatAt': _t,
      'activeRequestId': 'req1',
      'pendingOffers': [
        {'offerId': 'o1', 'requestId': 'req1', 'expiresAt': _s(1)},
      ],
      'profile': {
        'name': 'An',
        'avatarUrl': null,
        'verified': true,
        'providerType': 'freelancer',
        'tomatoPct': 90,
        'score': 4.5,
        'reviewCount': 3,
        'completedCount': 2,
        'specialties': ['portrait'],
        'photos': <String>[],
      },
      'reliability': {
        'offers': 1,
        'accepted': 1,
        'declined': 0,
        'expired': 0,
        'cancelled': 0,
        'late': 0,
        'noShow': 0,
      },
      'updatedAt': _t,
    };
    expect(contract.validate('InstantPresenceState', {'presence': row}), isEmpty);
    final fs = liveShutterStateFromFirestore({
      'online': true,
      'helpReady': true,
      'priceListVersion': 1,
      'heartbeatAt': DateTime.parse(_t),
      'activeRequestId': 'req1',
    });
    expect(liveShutterStateFromJson({'presence': row}), fs);
    expect(liveShutterStateFromJson({'presence': null}), isNull);
    // Strict to the contract: no bare row, no bare null.
    for (final bad in <Object?>[row, null, 'x', {'presence': 3}]) {
      expect(
        () => liveShutterStateFromJson(bad),
        throwsA(isA<ApiException>()),
        reason: '$bad',
      );
    }
  });

  test('a track maps like the Firestore mapper (heading is not kept)', () {
    final wire = {
      'lat': 10.78,
      'lng': 106.7,
      'accuracyM': 12.5,
      'heading': null,
      'at': _t,
    };
    expect(contract.validate('InstantTrack', wire), isEmpty);
    expect(
      instantTrackFromJson(wire),
      instantTrackFromFirestore({...wire, 'at': DateTime.parse(_t)}),
    );
  });

  test('the config maps like the Firestore mapper', () {
    final wire = {
      'enabled': true,
      'priceListVersion': 1,
      'platformFeeBp': 0,
      'instantArrivedCancelPhotographerPercent': 50,
      'packages': [
        {'code': 'p30', 'durationMin': 30, 'photos': 15, 'priceVnd': 390000},
        {'code': 'p60', 'durationMin': 60, 'photos': 30, 'priceVnd': 690000},
      ],
      'cityNames': ['TP.HCM', 'Hà Nội'],
    };
    expect(contract.validate('InstantConfig', wire), isEmpty);
    final fs = instantConfigFromFirestore({
      'enabled': true,
      'priceListVersion': 1,
      'platformFeeBp': 0,
      'instantArrivedCancelPhotographerPercent': 50,
      'packages': wire['packages'],
      'cities': [
        for (final (i, n) in ['TP.HCM', 'Hà Nội'].indexed)
          {
            'id': 'c$i',
            'name': n,
            'south': 10.0 + i,
            'west': 100.0,
            'north': 11.0 + i,
            'east': 110.0,
            'surgeBp': 10000,
          },
      ],
      'areas': const [],
    });
    expect(instantConfigFromJson(wire), fs);
  });

  test('the contact maps like the Firestore mapper', () {
    final wire = {
      'name': 'Lan',
      'phone': '+84903123456',
      'allowZalo': true,
      'allowWhatsApp': false,
    };
    expect(contract.validate('InstantContact', wire), isEmpty);
    expect(bookingContactFromInstantJson(wire), bookingContactFromFirestore(wire));
  });

  test('the cancel quote and the invite result map', () {
    final quote = {
      'rule': 'arrived',
      'refundPercent': 50,
      'refundVnd': 345000,
      'feeVnd': 345000,
      'amountVnd': 690000,
      'status': 'cancelled_by_customer',
    };
    expect(contract.validate('InstantCancelQuote', quote), isEmpty);
    expect(
      instantCancelQuoteFromWire(quote),
      instantCancelQuoteFromJson(quote),
    );
    expect(
      instantInviteResultFromWire({
        'kind': 'invited',
        'invited': ['a'],
        'unavailable': ['b'],
      }),
      isA<InstantInvited>().having((r) => r.unavailable, 'unavailable', ['b']),
    );
    expect(
      instantInviteResultFromWire({'kind': 'price_changed', 'amountVnd': 5}),
      isA<InstantPriceChanged>(),
    );
    expect(
      () => instantInviteResultFromWire({'kind': 'x'}),
      throwsA(const InstantError('unknown')),
    );
  });
}
