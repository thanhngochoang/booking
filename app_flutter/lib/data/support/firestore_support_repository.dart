import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/backend/backend_config.dart';
import 'package:photobooking/data/support/support_repository.dart';
import 'package:photobooking/data/support/support_thread.dart';

class FirestoreSupportRepository implements SupportRepository {
  FirestoreSupportRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestoreOverride = firestore,
       _functionsOverride = functions;

  final FirebaseFirestore? _firestoreOverride;
  final FirebaseFunctions? _functionsOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  FirebaseFunctions get _functions =>
      _functionsOverride ??
      FirebaseFunctions.instanceFor(region: functionsRegion);

  @override
  String helpThreadIdFor(String uid) => 'help_$uid';

  @override
  Stream<SupportThread?> watchThread(String threadId) {
    return _firestore
        .collection('support_threads')
        .doc(threadId)
        .snapshots()
        .map((doc) => doc.exists ? supportThreadFromFirestore(doc) : null);
  }

  @override
  Stream<List<SupportMessage>> watchMessages(
    String threadId, {
    int limit = 30,
  }) {
    return _firestore
        .collection('support_threads')
        .doc(threadId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => supportMessageFromFirestore(d))
              .toList();
          return list.reversed.toList();
        });
  }

  @override
  Future<String> send({
    String? threadId,
    required String text,
    required String clientId,
  }) async {
    try {
      final res = await _functions
          .httpsCallable(
            'sendSupportMessage',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 15)),
          )
          .call<Map<String, dynamic>>({
            'threadId': threadId,
            'text': text,
            'clientId': clientId,
          });

      final data = res.data;
      final returnedThreadId = data['threadId'] as String?;
      return returnedThreadId ?? threadId ?? '';
    } on FirebaseFunctionsException catch (e) {
      final details = e.details;
      if (details is Map && details['code'] is String) {
        throw SupportError(details['code'] as String);
      }
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        throw const SupportError('network');
      }
      throw SupportError(e.message ?? e.code);
    }
  }
}

@visibleForTesting
SupportThread supportThreadFromFirestore(
  DocumentSnapshot<Map<String, dynamic>> doc,
) => supportThreadFromMap(doc.id, doc.data() ?? <String, dynamic>{});

@visibleForTesting
SupportThread supportThreadFromMap(String id, Map<String, dynamic> data) {
  final kindStr = data['kind'] as String?;
  final kind = switch (kindStr) {
    'dispute' => SupportThreadKind.dispute,
    _ => SupportThreadKind.help,
  };

  final roleStr = data['lastSenderRole'] as String?;
  final lastSenderRole = roleStr != null ? _parseRole(roleStr) : null;

  final rawParticipants = data['participants'];
  final participants = rawParticipants is List
      ? rawParticipants.map((e) => e.toString()).toList()
      : <String>[];

  return SupportThread(
    id: id,
    kind: kind,
    ownerId: data['ownerId'] as String?,
    disputeId: data['disputeId'] as String?,
    participants: participants,
    status: (data['status'] as String?) ?? 'open',
    awaitingStaff: (data['awaitingStaff'] as bool?) ?? false,
    lastMessageAt: _parseDateTime(data['lastMessageAt']),
    lastMessagePreview: data['lastMessagePreview'] as String?,
    lastSenderRole: lastSenderRole,
    createdAt: _parseDateTime(data['createdAt']),
    updatedAt: _parseDateTime(data['updatedAt']),
  );
}

@visibleForTesting
Map<String, dynamic> supportThreadToMap(SupportThread t) {
  return {
    'id': t.id,
    'kind': t.kind.name,
    'ownerId': t.ownerId,
    'disputeId': t.disputeId,
    'participants': t.participants,
    'status': t.status,
    'awaitingStaff': t.awaitingStaff,
    'lastMessageAt': t.lastMessageAt != null
        ? Timestamp.fromDate(t.lastMessageAt!)
        : null,
    'lastMessagePreview': t.lastMessagePreview,
    'lastSenderRole': t.lastSenderRole?.name,
    'createdAt': t.createdAt != null ? Timestamp.fromDate(t.createdAt!) : null,
    'updatedAt': t.updatedAt != null ? Timestamp.fromDate(t.updatedAt!) : null,
  };
}

@visibleForTesting
SupportMessage supportMessageFromFirestore(
  DocumentSnapshot<Map<String, dynamic>> doc,
) => supportMessageFromMap(doc.id, doc.data() ?? <String, dynamic>{});

@visibleForTesting
SupportMessage supportMessageFromMap(String id, Map<String, dynamic> data) {
  return SupportMessage(
    id: id,
    threadId: (data['threadId'] as String?) ?? '',
    senderId: data['senderId'] as String?,
    senderRole: _parseRole((data['senderRole'] as String?) ?? 'user'),
    senderName: (data['senderName'] as String?) ?? '',
    body: (data['body'] as String?) ?? '',
    createdAt: _parseDateTime(data['createdAt']) ?? DateTime.now(),
    sendState: MessageSendState.sent,
  );
}

@visibleForTesting
Map<String, dynamic> supportMessageToMap(SupportMessage m) {
  return {
    'id': m.id,
    'threadId': m.threadId,
    'senderId': m.senderId,
    'senderRole': m.senderRole.name,
    'senderName': m.senderName,
    'body': m.body,
    'createdAt': Timestamp.fromDate(m.createdAt),
  };
}

SupportSenderRole _parseRole(String role) => switch (role) {
  'customer' => SupportSenderRole.customer,
  'provider' => SupportSenderRole.provider,
  'staff' => SupportSenderRole.staff,
  'system' => SupportSenderRole.system,
  _ => SupportSenderRole.user,
};

DateTime? _parseDateTime(dynamic v) {
  if (v == null) return null;
  if (v is Timestamp) return v.toDate().toUtc();
  if (v is DateTime) return v.toUtc();
  if (v is String) return DateTime.tryParse(v)?.toUtc();
  return null;
}
