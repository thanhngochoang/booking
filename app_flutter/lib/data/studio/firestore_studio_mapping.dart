// lib/data/studio/firestore_studio_mapping.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/studio/studio_relation.dart';

DateTime? _date(Object? v) {
  if (v is Timestamp) return v.toDate().toUtc();
  if (v is DateTime) return v.toUtc();
  if (v is String) return DateTime.tryParse(v)?.toUtc();
  return null;
}

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

int? _int(Object? v) => v is num ? v.toInt() : null;

/// `studio_members/{id}` → [StudioRelation]; null for a document the app
/// cannot use (unknown status, missing party or dates).
StudioRelation? studioRelationFrom(String id, Map<String, dynamic> d) {
  final status = RelationStatus.fromCode(d['status']);
  final studioId = _str(d['studioId']);
  final memberId = _str(d['memberId']);
  final createdAt = _date(d['createdAt']);
  final expiresAt = _date(d['expiresAt']);
  if (status == null ||
      studioId == null ||
      memberId == null ||
      createdAt == null ||
      expiresAt == null) {
    return null;
  }
  return StudioRelation(
    id: id,
    studioId: studioId,
    memberId: memberId,
    status: status,
    initiatedBy: d['initiatedBy'] == 'member'
        ? RelationInitiator.member
        : RelationInitiator.studio,
    createdAt: createdAt,
    expiresAt: expiresAt,
    joinedAt: _date(d['joinedAt']),
    studioName: d['studioName'] is String ? d['studioName'] as String : '',
    studioAvatarUrl: _str(d['studioAvatarUrl']),
    memberName: d['memberName'] is String ? d['memberName'] as String : '',
    memberAvatarUrl: _str(d['memberAvatarUrl']),
  );
}

/// `studio_quota/{uid}` → actions left on the Vietnam day of [now] for one
/// side; a count kept for another day no longer applies (server `quotaLeft`).
StudioQuota studioQuotaFrom(
  Map<String, dynamic>? d, {
  required bool studio,
  required DateTime now,
}) {
  final max = studio ? kStudioDailyActions : kMemberDailyActions;
  if (d == null || d['dayKey'] != vnDateKey(now)) {
    return StudioQuota(left: max, max: max);
  }
  final used = _int(d[studio ? 'studioActions' : 'memberActions']) ?? 0;
  final left = max - used;
  return StudioQuota(left: left < 0 ? 0 : left, max: max);
}

InviteCandidate? inviteCandidateFrom(Map<String, dynamic> d) {
  final uid = _str(d['uid']);
  final state = InviteState.fromCode(d['state']);
  if (uid == null || state == null) return null;
  return InviteCandidate(
    uid: uid,
    name: d['name'] is String ? d['name'] as String : '',
    avatarUrl: _str(d['avatarUrl']),
    verified: d['verified'] == true,
    tomatoPct: _int(d['tomatoPct']),
    areaLabel: _str(d['areaLabel']),
    state: state,
    studioName: _str(d['studioName']),
    availableFrom: _date(d['availableFrom']),
  );
}

AssignmentOption? assignmentOptionFrom(Map<String, dynamic> d) {
  final uid = _str(d['uid']);
  final state = AssignState.values
      .where((s) => s.name == d['state'])
      .firstOrNull;
  if (uid == null || state == null) return null;
  return AssignmentOption(
    uid: uid,
    name: d['name'] is String ? d['name'] as String : '',
    avatarUrl: _str(d['avatarUrl']),
    tomatoPct: _int(d['tomatoPct']),
    reviewCount: _int(d['reviewCount']) ?? 0,
    state: state,
    busyStart: _str(d['busyStart']),
    busyEnd: _str(d['busyEnd']),
  );
}
