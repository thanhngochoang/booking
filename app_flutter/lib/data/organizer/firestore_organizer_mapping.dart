// lib/data/organizer/firestore_organizer_mapping.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:photobooking/core/vn_time.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/organizer/organizer.dart';

DateTime? _date(Object? v) {
  if (v is Timestamp) return v.toDate().toUtc();
  if (v is DateTime) return v.toUtc();
  if (v is String) return DateTime.tryParse(v)?.toUtc();
  return null;
}

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

int? _intOrNull(Object? v) => v is num ? v.toInt() : null;

List<String> _strings(Object? v) =>
    v is List ? v.whereType<String>().toList() : const [];

Map<String, dynamic> _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : const {};

final _epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

// ---- organizers/{uid} -------------------------------------------------------

/// `organizers/{uid}`; null when missing. An unknown status is suspended.
Organizer? organizerFromFirestore(String id, Map<String, dynamic>? d) {
  if (d == null) return null;
  final createdAt = _date(d['createdAt']) ?? _epoch;
  return Organizer(
    id: id,
    name: d['name'] is String ? d['name'] as String : '',
    bio: d['bio'] is String ? d['bio'] as String : '',
    avatarUrl: _str(d['avatarUrl']),
    status: d['status'] == 'active'
        ? OrganizerStatus.active
        : OrganizerStatus.suspended,
    phoneVerified: d['phoneVerified'] == true,
    businessVerified: d['businessVerified'] == true,
    payoutAccountOk: d['payoutAccountOk'] == true,
    managedSpotIds: _strings(d['managedSpotIds']),
    createdAt: createdAt,
    updatedAt: _date(d['updatedAt']) ?? createdAt,
  );
}

// ---- spots/{id}.access and openHours ---------------------------------------

OpenHours? openHoursFromFirestore(Object? v) {
  final m = _map(v);
  final start = _str(m['start']);
  final end = _str(m['end']);
  return start == null || end == null
      ? null
      : OpenHours(start: start, end: end);
}

/// `spots/{id}.access`; a malformed block reads as null (as on the server).
SpotAccess? spotAccessFromFirestore(Object? v) {
  if (v is! Map) return null;
  final type = switch (v['type']) {
    'open' => SpotAccessType.open,
    'ticket' => SpotAccessType.ticket,
    _ => null,
  };
  final source = switch (v['source']) {
    'staff' => SpotAccessSource.staff,
    'organizer' => SpotAccessSource.organizer,
    _ => null,
  };
  final updatedAt = _date(v['updatedAt']);
  if (type == null || source == null || updatedAt == null) return null;
  final fees = <AccessFee>[];
  final raw = v['fees'];
  if (raw is List) {
    for (final f in raw) {
      if (f is Map && f['label'] is String && f['amountVnd'] is num) {
        fees.add(
          AccessFee(
            label: f['label'] as String,
            amountVnd: (f['amountVnd'] as num).toInt(),
          ),
        );
      }
    }
  }
  return SpotAccess(
    type: type,
    fees: fees,
    note: v['note'] is String ? v['note'] as String : '',
    updatedAt: updatedAt,
    source: source,
  );
}

// ---- spots/{spotId}/residents/{providerId} ---------------------------------

Resident? residentFromFirestore(String providerId, Map<String, dynamic>? d) {
  if (d == null) return null;
  return Resident(
    providerId: providerId,
    waivesProvider: d['waivesProvider'] == true,
    waivesGuests: d['waivesGuests'] == true,
    maxGuests: _intOrNull(d['maxGuests']),
    validUntil: _str(d['validUntil']),
    addedAt: _date(d['addedAt']),
    addedBy: _str(d['addedBy']),
  );
}

// ---- organizers/{uid}/gate_staff/{staffUid} --------------------------------

GateStaff? gateStaffFromFirestore(
  String organizerId,
  String staffUid,
  Map<String, dynamic>? d,
) {
  if (d == null) return null;
  final status = switch (d['status']) {
    'invited' => GateStaffStatus.invited,
    'active' => GateStaffStatus.active,
    _ => GateStaffStatus.removed,
  };
  final scans = _map(d['scansToday']);
  return GateStaff(
    organizerId: _str(d['organizerId']) ?? organizerId,
    staffUid: _str(d['staffUid']) ?? staffUid,
    status: status,
    invitedAt: _date(d['invitedAt']) ?? _epoch,
    respondedAt: _date(d['respondedAt']),
    scansDay: _str(scans['day']),
    scansCount: _intOrNull(scans['count']) ?? 0,
  );
}

// ---- spot_claims/{id} -------------------------------------------------------

SpotClaim? spotClaimFromFirestore(String id, Map<String, dynamic>? d) {
  if (d == null) return null;
  final status = switch (d['status']) {
    'pending' => SpotClaimStatus.pending,
    'approved' => SpotClaimStatus.approved,
    _ => SpotClaimStatus.rejected,
  };
  final p = d['proposal'];
  return SpotClaim(
    id: id,
    spotId: _str(d['spotId']),
    proposal: p is Map
        ? SpotProposal(
            name: p['name'] is String ? p['name'] as String : '',
            address: p['address'] is String ? p['address'] as String : '',
          )
        : null,
    organizerId: _str(d['organizerId']) ?? '',
    status: status,
    proofPaths: _strings(d['proofPaths']),
    note: d['note'] is String ? d['note'] as String : '',
    reason: _str(d['reason']),
    createdAt: _date(d['createdAt']) ?? _epoch,
    reviewedAt: _date(d['reviewedAt']),
  );
}

// ---- entry events (events/{id} with type entry) ----------------------------

List<EntryLine> entryLinesFrom(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final i in raw)
      if (i is Map &&
          i['ticketTypeId'] is String &&
          i['price'] is num &&
          i['qty'] is num)
        EntryLine(
          ticketTypeId: i['ticketTypeId'] as String,
          name: i['name'] is String ? i['name'] as String : '',
          price: (i['price'] as num).toInt(),
          qty: (i['qty'] as num).toInt(),
        ),
  ];
}

/// `events/{id}` of type `entry`; null for any other event or a malformed one.
EntryEvent? entryEventFromFirestore(String id, Map<String, dynamic>? d) {
  if (d == null || d['type'] != 'entry') return null;
  final spotId = _str(d['spotId']);
  final startAt = _date(d['startAt']);
  final endAt = _date(d['endAt']);
  final hours = openHoursFromFirestore(d['openHours']);
  if (spotId == null || startAt == null || endAt == null || hours == null) {
    return null;
  }
  final host = _map(d['host']);
  final types = <EntryTicketType>[];
  final raw = d['ticketTypes'];
  if (raw is List) {
    for (final t in raw) {
      if (t is Map && t['id'] is String && t['price'] is num) {
        types.add(
          EntryTicketType(
            id: t['id'] as String,
            name: t['name'] is String ? t['name'] as String : '',
            price: (t['price'] as num).toInt(),
            hidden: t['hidden'] == true,
          ),
        );
      }
    }
  }
  return EntryEvent(
    id: id,
    title: d['title'] is String ? d['title'] as String : '',
    spotId: spotId,
    organizerId: _str(host['id']) ?? '',
    organizerName: _str(host['name']) ?? '',
    status: EventStatus.fromCode(_str(d['status'])),
    // `entryRangeDays`: start 00:00 VN of the first day, end 00:00 VN of the
    // day after the last one.
    startDay: vnDateKey(startAt),
    endDay: vnDateKey(endAt.subtract(const Duration(milliseconds: 1))),
    closedWeekdays: d['closedWeekdays'] is List
        ? (d['closedWeekdays'] as List)
              .whereType<num>()
              .map((n) => n.toInt())
              .toList()
        : const [],
    closedDays: _strings(d['closedDays']),
    openHours: hours,
    ticketTypes: types,
    dailyCapacity: _intOrNull(d['dailyCapacity']),
    refundCutoffHours: _intOrNull(d['refundCutoffHours']) ?? 48,
  );
}

EntryDay? entryDayFromFirestore(Map<String, dynamic>? d) {
  if (d == null) return null;
  final eventId = _str(d['eventId']);
  final day = _str(d['day']);
  if (eventId == null || day == null) return null;
  return EntryDay(
    eventId: eventId,
    day: day,
    sold: _intOrNull(d['sold']) ?? 0,
    held: _intOrNull(d['held']) ?? 0,
    checkedIn: _intOrNull(d['checkedIn']) ?? 0,
    closed: d['closed'] == true,
  );
}
