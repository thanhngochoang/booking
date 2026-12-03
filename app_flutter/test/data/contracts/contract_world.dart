// test/data/contracts/contract_world.dart
import 'dart:convert';
import 'dart:io';

import 'package:photobooking/data/photographer/photographer_contact.dart';

/// The fixture world shared with booking-be (seeded there by
/// `npm run seed:contract`; snapshot, see README.md next to it). Path is
/// relative to app_flutter/.
const contractWorldPath = 'test/data/contracts/contract-world.json';

typedef WorldBooking = ({
  String id,
  String photographerId,
  String status,
  bool unlocked,
});

class ContactWorld {
  ContactWorld._(
    this.customer,
    this.otherCustomer,
    this.photographers,
    this.bookings,
  );

  static ContactWorld load() {
    final j = jsonDecode(
      File(contractWorldPath).readAsStringSync(),
    ) as Map<String, dynamic>;
    final photographers = {
      for (final MapEntry(:key, :value)
          in (j['photographers'] as Map<String, dynamic>).entries)
        key: (
          numbers: ContactNumbers.fromMap(
            (value as Map<String, dynamic>)['numbers'] as Map<String, dynamic>,
          )!,
          channels: ContactChannels.fromMap(value['channels'])!,
        ),
    };
    final bookings = [
      for (final b in (j['bookings'] as List).cast<Map<String, dynamic>>())
        (
          id: b['id'] as String,
          photographerId: b['photographerId'] as String,
          status: b['status'] as String,
          unlocked: b['unlocked'] as bool,
        ),
    ];
    return ContactWorld._(
      j['customer'] as String,
      j['otherCustomer'] as String,
      photographers,
      bookings,
    );
  }

  final String customer;
  final String otherCustomer;
  final Map<String, ({ContactNumbers numbers, ContactChannels channels})>
  photographers;
  final List<WorldBooking> bookings;
}

/// The delivery cluster of the contract world (`delivery` block of
/// contract-world.json, #55): Lan (`customer`) and An (`provider`) with their
/// delivered, approved, shot-late, disputed and reviewed bookings, two
/// reviews, an open and a resolved dispute and a help thread. The block is
/// seeded in booking-be by `seedContractWorld`; its rows are inserted once, so
/// the cases that change them (a delivery, an approval, a review, a dispute)
/// need the world seeded again before another run.
class DeliveryWorld {
  DeliveryWorld._(this._j);

  factory DeliveryWorld.load() => DeliveryWorld._(
    jsonDecode(File(contractWorldPath).readAsStringSync())
        as Map<String, dynamic>,
  );

  final Map<String, dynamic> _j;

  Map<String, dynamic> get _d => _j['delivery'] as Map<String, dynamic>;
  Map<String, dynamic> _booking(String key) =>
      (_d['bookings'] as Map<String, dynamic>)[key] as Map<String, dynamic>;

  String get customer => _j['customer'] as String;
  String get otherCustomer => _j['otherCustomer'] as String;
  String get provider => _d['photographerId'] as String;
  String get serviceId => _d['serviceId'] as String;
  int get price => _d['price'] as int;

  /// Staged by the case: the world seeds none.
  int get samples => _d['samples'] as int;

  /// `delivered`: round 1 submitted, link locked, not yet approved.
  String get delivered => _booking('delivered')['id'] as String;

  /// `approved`: the customer approved an hour ago; no dispute, no review.
  String get approved => _booking('approved')['id'] as String;

  /// `shot` ten days ago, nothing delivered yet.
  String get shotLate => _booking('shotLate')['id'] as String;

  /// `approved` with the open dispute [openDispute].
  String get disputed => _booking('disputed')['id'] as String;
  String get disputeResolved => _booking('disputeResolved')['id'] as String;

  /// Already reviewed ([reviews] holds its review).
  String get reviewed => _booking('reviewed')['id'] as String;

  /// The world's bookings in the delivery block, id to status code.
  Map<String, String> get statuses => {
    for (final b in (_d['bookings'] as Map<String, dynamic>).values)
      (b as Map<String, dynamic>)['id'] as String: b['status'] as String,
  };

  List<Map<String, dynamic>> get reviews =>
      (_d['reviews'] as List).cast<Map<String, dynamic>>();

  Map<String, dynamic> get openDispute =>
      (_d['disputes'] as Map<String, dynamic>)['open'] as Map<String, dynamic>;
  Map<String, dynamic> get resolvedDispute =>
      (_d['disputes'] as Map<String, dynamic>)['resolved']
          as Map<String, dynamic>;

  Map<String, dynamic> get _help =>
      ((_d['support'] as Map<String, dynamic>)['helpThread']
          as Map<String, dynamic>);

  /// The owner of the seeded help thread `help_<owner>`.
  String get helpOwner => _help['ownerId'] as String;

  /// The seeded help thread's messages, oldest first: id, body, from
  /// (`owner` | `staff`).
  List<({String id, String body, String from})> get helpMessages => [
    for (final m in (_help['messages'] as List).cast<Map<String, dynamic>>())
      (id: m['id'] as String, body: m['body'] as String, from: m['from'] as String),
  ];
}
