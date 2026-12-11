// lib/data/booking/firestore_booking_mapping.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/organizer/firestore_organizer_mapping.dart';

/// Firestore document → booking models. The models themselves carry no
/// Firestore type; this file (an adapter) turns `Timestamp` and `GeoPoint`
/// into `DateTime` and lat/lng. The wire mapping of the API is in
/// `lib/data/http/wire.dart`.

BookingEntry? bookingEntryFrom(Object? raw) {
  if (raw is! Map) return null;
  final eventId = raw['eventId'];
  final visitDay = raw['visitDay'];
  if (eventId is! String || visitDay is! String) return null;
  final waived = raw['waived'] is Map ? raw['waived'] as Map : const {};
  return BookingEntry(
    eventId: eventId,
    visitDay: visitDay,
    registrationId: raw['registrationId'] is String && (raw['registrationId'] as String).isNotEmpty
        ? raw['registrationId'] as String
        : null,
    items: entryLinesFrom(raw['items']),
    providerTicket: raw['providerTicket'] == true,
    waivedProvider: waived['provider'] == true,
    waivedGuests: waived['guests'] == true,
    waivedGuestCount: raw['waivedGuests'] is num ? (raw['waivedGuests'] as num).toInt() : 0,
    amount: raw['amount'] is num ? (raw['amount'] as num).toInt() : 0,
  );
}

/// Converts Firestore document snapshot to [Booking].
Booking? bookingFromFirestore(String id, Map<String, dynamic>? data) {
  if (data == null) return null;

  DateTime? toDateTime(Object? val) {
    if (val is Timestamp) return val.toDate().toUtc();
    if (val is DateTime) return val.toUtc();
    if (val is String) return DateTime.tryParse(val)?.toUtc();
    return null;
  }

  try {
    final serviceRaw = data['serviceSnapshot'] ?? data['service'];
    if (serviceRaw is! Map<String, dynamic>) return null;

    final placeRaw = data['place'] ?? data['location'];
    BookingPlace place;
    if (placeRaw is Map<String, dynamic>) {
      double? lat;
      double? lng;
      final point = placeRaw['point'];
      if (point is GeoPoint) {
        lat = point.latitude;
        lng = point.longitude;
      } else if (point is Map) {
        lat = (point['lat'] as num?)?.toDouble();
        lng = (point['lng'] as num?)?.toDouble();
      }
      place = BookingPlace(
        name: placeRaw['name'] as String? ?? '',
        lat: lat,
        lng: lng,
      );
    } else {
      place = const BookingPlace(name: '');
    }

    BookingCancel? cancel;
    final cancelRaw = data['cancel'];
    if (cancelRaw is Map<String, dynamic>) {
      final at = toDateTime(cancelRaw['at']);
      if (at != null) {
        cancel = BookingCancel(
          by: cancelRaw['by'] as String? ?? 'system',
          reason: cancelRaw['reason'] as String?,
          at: at,
          refundPercent: (cancelRaw['refundPercent'] as num?)?.toInt() ?? 0,
        );
      }
    }

    final status =
        bookingStatusFromCode(data['status'] as String?) ?? BookingStatus.draft;

    EscrowStatus? escrowStatus;
    final escrowStr = data['escrowStatus'] as String?;
    if (escrowStr != null) {
      escrowStatus = EscrowStatus.values.cast<EscrowStatus?>().firstWhere(
        (e) =>
            e?.name == escrowStr ||
            (e == EscrowStatus.partiallyRefunded &&
                escrowStr == 'partially_refunded'),
        orElse: () => null,
      );
    }

    final depositVal = data['deposit'];
    final deposit = depositVal is num
        ? depositVal.toInt()
        : depositVal is Map && depositVal['amount'] is num
        ? (depositVal['amount'] as num).toInt()
        : 0;

    final servicePrice = (serviceRaw['price'] as num?)?.toInt() ?? 0;
    final addons = _addonLinesFrom(data['addons']);
    final total = addons.fold(servicePrice, (total, l) => total + l.amount);
    final remaining = (data['remaining'] as num?)?.toInt() ?? (total - deposit);

    final createdAt = toDateTime(data['createdAt']) ?? DateTime.now().toUtc();
    final updatedAt = toDateTime(data['updatedAt']) ?? createdAt;

    ExtraRound? extraRound;
    final extraRaw = data['extraRound'];
    if (extraRaw is Map<String, dynamic>) {
      final at = toDateTime(extraRaw['at']);
      if (at != null) {
        final notesRaw = extraRaw['photoNotes'];
        final photoNotes = <PhotoNote>[];
        if (notesRaw is List) {
          for (final n in notesRaw) {
            if (n is Map && n['sampleIndex'] is num && n['note'] is String) {
              photoNotes.add(
                PhotoNote(
                  sampleIndex: (n['sampleIndex'] as num).toInt(),
                  note: n['note'] as String,
                ),
              );
            }
          }
        }
        extraRound = ExtraRound(
          status: extraRaw['status'] as String? ?? 'pending',
          at: at,
          note: extraRaw['note'] as String?,
          photoNotes: photoNotes,
        );
      }
    }

    return Booking(
      id: id,
      customerId: data['customerId'] as String? ?? '',
      photographerId: data['photographerId'] as String? ?? '',
      serviceId: data['serviceId'] as String? ?? '',
      serviceSnapshot: BookingServiceSnapshot(
        name: serviceRaw['name'] as String? ?? '',
        price: servicePrice,
        durationMinutes: (serviceRaw['durationMinutes'] as num?)?.toInt() ?? 60,
        priceKind: serviceRaw['priceKind'] == 'rule'
            ? PriceKind.rule
            : PriceKind.base,
        ruleName: serviceRaw['ruleName'] as String?,
      ),
      day: data['day'] as String? ?? data['date'] as String? ?? '',
      start: data['start'] as String? ?? '',
      end: data['end'] as String? ?? '',
      place: place,
      note: data['note'] as String?,
      addons: addons,
      shares: _sharesFrom(data['shares']),
      pickup: _placeFrom(data['pickup']),
      status: status,
      deposit: deposit,
      remaining: remaining,
      escrowStatus: escrowStatus,
      depositRefunded: (data['depositRefunded'] as num?)?.toInt(),
      depositProvider: data['depositProvider'] as String?,
      depositPaidAt: toDateTime(data['depositPaidAt']),
      depositRefundedAt: toDateTime(data['depositRefundedAt']),
      acceptDeadline: toDateTime(data['acceptDeadline']),
      cancel: cancel,
      shotAt: toDateTime(data['shotAt']),
      deliveredAt: toDateTime(data['deliveredAt']),
      approvedAt: toDateTime(data['approvedAt']),
      checkUntil: toDateTime(data['checkUntil']),
      autoApproveAt: toDateTime(data['autoApproveAt']),
      autoApproveNoticeAt: toDateTime(data['autoApproveNoticeAt']),
      samplesPurgeAfter: toDateTime(data['samplesPurgeAfter']),
      deliveryRound: (data['deliveryRound'] as num?)?.toInt() ?? 0,
      deliveryDays: _clampDeliveryDays(data['deliveryDays']),
      deliveryCancel: _deliveryCancelFrom(data['deliveryCancel'], toDateTime),
      revisionsIncluded: (data['revisionsIncluded'] as num?)?.toInt() ?? 1,
      revisionsUsed: (data['revisionsUsed'] as num?)?.toInt() ?? 0,
      revisionsGranted: (data['revisionsGranted'] as num?)?.toInt() ?? 0,
      extraRound: extraRound,
      samplesPurged: data['samplesPurged'] as bool? ?? false,
      completedAt: toDateTime(data['completedAt']),
      reviewedAt: toDateTime(data['reviewedAt']),
      chatId: data['chatId'] as String?,
      studio: studioBookingInfoFrom(data),
      spotId: data['spotId'] as String?,
      spotScheduleId: data['spotScheduleId'] as String?,
      slotOfferId: data['slotOfferId'] as String?,
      source: data['source'] as String?,
      jobId: data['jobId'] as String?,
      quoteId: data['quoteId'] as String?,
      disputeId: data['disputeId'] as String?,
      refundAccountNeeded: data['refundAccountNeeded'] == true,
      checkedInAt: toDateTime(data['checkedInAt']),
      shootQuestionAt: toDateTime(data['shootQuestionAt']),
      shootQuestionUntil: toDateTime(data['shootQuestionUntil']),
      shootDeniedAt: toDateTime(data['shootDeniedAt']),
      passCode4: data['passCode4'] is String && (data['passCode4'] as String).isNotEmpty
          ? data['passCode4'] as String
          : null,
      groupId: data['groupId'] is String && (data['groupId'] as String).isNotEmpty
          ? data['groupId'] as String
          : null,
      entry: bookingEntryFrom(data['entry']),
      checkout: bookingCheckoutFrom(data['checkout']),
      version: (data['version'] as num?)?.toInt() ?? 1,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  } catch (_) {
    return null;
  }
}

int _clampDeliveryDays(Object? raw) {
  if (raw is! num || raw is double && raw != raw.roundToDouble() || raw < 1) {
    return 7;
  }
  final v = raw.toInt();
  if (v < 1) return 7;
  if (v > 90) return 90;
  return v;
}

DeliveryCancel? _deliveryCancelFrom(
  Object? raw,
  DateTime? Function(Object?) toDateTime,
) {
  if (raw is! Map) return null;
  final at = toDateTime(raw['at']);
  final dueAt = toDateTime(raw['dueAt']);
  if (at == null || dueAt == null) return null;
  final refundedAmount = (raw['refundedAmount'] as num?)?.toInt() ?? 0;
  return DeliveryCancel(at: at, dueAt: dueAt, refundedAmount: refundedAmount);
}

List<BookingAddonLine> _addonLinesFrom(Object? raw) {
  if (raw is! List) return const [];
  final lines = <BookingAddonLine>[];
  for (final l in raw) {
    if (l is! Map) continue;
    final kind = AddonKind.fromCode(l['kind']);
    final unit = AddonUnit.fromCode(l['unit']);
    final addonId = l['addonId'];
    final name = l['name'];
    final unitPrice = l['unitPrice'];
    final qty = l['qty'];
    final amount = l['amount'];
    if (kind == null ||
        unit == null ||
        addonId is! String ||
        name is! String ||
        unitPrice is! num ||
        qty is! num ||
        amount is! num) {
      continue;
    }
    lines.add(
      BookingAddonLine(
        addonId: addonId,
        kind: kind,
        name: name,
        unit: unit,
        unitPrice: unitPrice.toInt(),
        qty: qty.toInt(),
        amount: amount.toInt(),
        partnerId: l['partnerId'] as String?,
        partnerName: l['partnerName'] as String?,
      ),
    );
  }
  return lines;
}

List<BookingPartyShare> _sharesFrom(Object? raw) {
  if (raw is! List) return const [];
  final shares = <BookingPartyShare>[];
  for (final s in raw) {
    if (s is! Map) continue;
    final partyId = s['partyId'];
    final role = s['role'];
    final amountVnd = s['amountVnd'];
    if (partyId is! String || role is! String || amountVnd is! num) continue;
    final status = s['status'];
    shares.add(
      BookingPartyShare(
        partyId: partyId,
        role: role,
        amountVnd: amountVnd.toInt(),
        status: status is String ? status : 'active',
      ),
    );
  }
  return shares;
}

BookingPlace? _placeFrom(Object? raw) {
  if (raw is! Map || raw['name'] is! String) return null;
  double? lat;
  double? lng;
  final point = raw['point'];
  if (point is GeoPoint) {
    lat = point.latitude;
    lng = point.longitude;
  } else if (point is Map) {
    lat = (point['lat'] as num?)?.toDouble();
    lng = (point['lng'] as num?)?.toDouble();
  }
  return BookingPlace(name: raw['name'] as String, lat: lat, lng: lng);
}

/// Converts Firestore document snapshot to [BookingContactSnapshot].
BookingContactSnapshot? bookingContactFromFirestore(
  Map<String, dynamic>? data,
) {
  if (data == null) return null;
  DateTime? toDateTime(Object? val) {
    if (val is Timestamp) return val.toDate().toUtc();
    if (val is DateTime) return val.toUtc();
    if (val is String) return DateTime.tryParse(val)?.toUtc();
    return null;
  }

  return BookingContactSnapshot(
    name: data['name'] as String? ?? '',
    phone: data['phone'] as String?,
    allowZalo: data['allowZalo'] as bool? ?? true,
    allowWhatsApp: data['allowWhatsApp'] as bool? ?? false,
    redactedAt: toDateTime(data['redactedAt']),
  );
}

/// Converts Firestore document snapshot to [BookingEventRecord].
BookingEventRecord? bookingEventRecordFromFirestore(
  String id,
  String bookingId,
  Map<String, dynamic>? data,
) {
  if (data == null) return null;

  DateTime? toDateTime(Object? val) {
    if (val is Timestamp) return val.toDate().toUtc();
    if (val is DateTime) return val.toUtc();
    if (val is String) return DateTime.tryParse(val)?.toUtc();
    return null;
  }

  final at = toDateTime(data['at']);
  if (at == null) return null;

  final status =
      bookingStatusFromCode(data['status'] as String?) ?? BookingStatus.draft;

  return BookingEventRecord(
    id: id,
    bookingId: bookingId,
    status: status,
    at: at,
    actorId: data['actorId'] as String?,
  );
}

/// Parses `bookings/{id}.checkout` or the `createPayment` answer; null for a
/// missing or malformed map (a broken mirror must never break the booking).
BookingCheckout? bookingCheckoutFrom(Object? raw) {
  if (raw is! Map) return null;
  final paymentId = raw['paymentId'];
  final method = PayMethod.fromCode(raw['method'] as String?);
  final amount = raw['amount'];
  final transferCode = raw['transferCode'];
  final attempt = raw['attempt'];
  final expiresRaw = raw['expiresAt'];
  final expiresAt = switch (expiresRaw) {
    Timestamp() => expiresRaw.toDate().toUtc(),
    DateTime() => expiresRaw.toUtc(),
    String() => DateTime.tryParse(expiresRaw)?.toUtc(),
    _ => null,
  };
  if (paymentId is! String || paymentId.isEmpty) return null;
  if (method == null || expiresAt == null) return null;
  if (amount is! num || transferCode is! String || attempt is! num) return null;
  String? text(String key) {
    final v = raw[key];
    return v is String && v.isNotEmpty ? v : null;
  }

  return BookingCheckout(
    paymentId: paymentId,
    method: method,
    amount: amount.toInt(),
    expiresAt: expiresAt,
    transferCode: transferCode,
    attempt: attempt.toInt(),
    qrPayload: text('qrPayload'),
    bankName: text('bankName'),
    accountMasked: text('accountMasked'),
    payUrl: text('payUrl'),
    bankAppsUrl: text('bankAppsUrl'),
  );
}

DateTime? _date(Object? v) {
  if (v is Timestamp) return v.toDate().toUtc();
  if (v is DateTime) return v.toUtc();
  if (v is String) return DateTime.tryParse(v)?.toUtc();
  return null;
}

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

Map<String, dynamic>? _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

/// The instant a booking starts: [day] `yyyy-MM-dd` at [start] `HH:mm`,
/// Vietnam wall clock; null when either is malformed.
DateTime? _startInstant(String day, String start) {
  final d = parseDayKey(day);
  final parts = start.split(':');
  if (d == null || parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return fromVnWallClock(DateTime.utc(d.year, d.month, d.day, h, m));
}

/// The studio fields of a `bookings/{id}` document (Firestore or a callable
/// answer with ISO dates); null unless `isStudio == true`. A missing
/// `assignDeadline` (never written by the server) reads as the booking's
/// start, the latest the deadline can be.
StudioBookingInfo? studioBookingInfoFrom(Map<String, dynamic> data) {
  if (data['isStudio'] != true) return null;
  final deadline =
      _date(data['assignDeadline']) ??
      _startInstant(_str(data['day']) ?? '', _str(data['start']) ?? '');
  if (deadline == null) return null;

  final assignments = <StudioAssignment>[];
  final rawAssignments = data['assignments'];
  if (rawAssignments is List) {
    for (final raw in rawAssignments) {
      final a = _map(raw);
      final id = _str(a?['assigneeId']);
      final at = _date(a?['at']);
      if (a == null || id == null || at == null) continue;
      assignments.add(
        StudioAssignment(
          assigneeId: id,
          assigneeKind: _str(a['assigneeKind']) ?? 'member',
          at: at,
          by: _str(a['by']) ?? '',
          reason: _str(a['reason']),
          late: a['late'] == true,
          offerExpiresAt: _date(a['offerExpiresAt']),
          acceptedAt: _date(a['acceptedAt']),
          declinedAt: _date(a['declinedAt']),
        ),
      );
    }
  }

  StudioChangeRequest? changeRequest;
  final cr = _map(data['changeRequest']);
  final crAt = _date(cr?['at']);
  final crRespondBy = _date(cr?['respondBy']);
  if (cr != null && crAt != null && crRespondBy != null) {
    changeRequest = StudioChangeRequest(
      at: crAt,
      note: _str(cr['note']),
      respondBy: crRespondBy,
      status: ChangeRequestStatus.values.firstWhere(
        (s) => s.name == cr['status'],
        orElse: () => ChangeRequestStatus.pending,
      ),
      declineReason: _str(cr['declineReason']),
      answeredAt: _date(cr['answeredAt']),
    );
  }

  StudioFault? fault;
  final rawFault = _map(data['studioFault']);
  final faultKind = StudioFaultKind.fromCode(rawFault?['kind']);
  final faultAt = _date(rawFault?['at']);
  if (faultKind != null && faultAt != null) {
    fault = StudioFault(kind: faultKind, at: faultAt);
  }

  final returned = _map(data['assignmentReturned']);
  final rawReminders = data['assignRemindersSent'];

  return StudioBookingInfo(
    assigneeId: _str(data['assigneeId']),
    assigneeKind: _str(data['assigneeKind']),
    assigneeAccepted: data['assigneeAccepted'] == true,
    assignStatus: data['assignStatus'] == 'assigned'
        ? StudioAssignStatus.assigned
        : StudioAssignStatus.unassigned,
    assignDeadline: deadline,
    assignOverdue: data['assignOverdue'] == true,
    assignedAt: _date(data['assignedAt']),
    assignments: assignments,
    remindersSent: [
      if (rawReminders is List)
        for (final r in rawReminders)
          if (r == 'h48' || r == 'h26') r as String,
    ],
    changeRequest: changeRequest,
    studioFault: fault,
    returnedAt: _date(returned?['at']),
    returnReason: _str(returned?['reason']),
  );
}
