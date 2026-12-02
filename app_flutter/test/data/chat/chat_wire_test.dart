import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/chat/chat_wire.dart';
import 'package:photobooking/data/chat/firestore_chat_repository.dart';
import 'package:photobooking/data/http/api_client.dart';

void main() {
  final t0 = DateTime.utc(2026, 11, 2, 3, 4, 5);
  final t1 = DateTime.utc(2026, 11, 3, 4, 5, 6);

  Map<String, Object?> serverChat() => {
    'id': 'c1_p1',
    'kind': 'booking',
    'customerId': 'c1',
    'photographerId': 'p1',
    'assigneeId': 'a1',
    'bookingId': 'b1',
    'bookingStatus': 'confirmed',
    'jobId': 'j1',
    'startedBy': 'customer',
    'photographerRepliedAt': t0.toIso8601String(),
    'customerMessagesBeforeReply': 2,
    'lastMessageAt': t1.toIso8601String(),
    'lastMessagePreview': 'Xin chào',
    'lastSenderId': 'c1',
    'readOnlyAt': null,
    'blockedAt': null,
    'rescheduleUsed': true,
    'createdAt': t0.toIso8601String(),
    'updatedAt': t1.toIso8601String(),
  };

  test(
    'ChatThread from a server sample equals the Firestore mapping',
    () async {
      final db = FakeFirebaseFirestore();
      await db.doc('chats/c1_p1').set({
        'kind': 'booking',
        'customerId': 'c1',
        'photographerId': 'p1',
        'assigneeId': 'a1',
        'bookingId': 'b1',
        'bookingStatus': 'confirmed',
        'jobId': 'j1',
        'photographerRepliedAt': t0,
        'customerMessagesBeforeReply': 2,
        'lastMessageAt': t1,
        'lastMessagePreview': 'Xin chào',
        'lastSenderId': 'c1',
        'rescheduleUsed': true,
        'createdAt': t0,
        'updatedAt': t1,
      });
      final fromFirestore = chatThreadFromFirestore(
        await db.doc('chats/c1_p1').get(),
      );
      final fromJson = chatThreadFromJson(serverChat());

      // Firestore hands out local times, the wire UTC: same instants.
    for (final (a, b) in [
      (fromJson.photographerRepliedAt, fromFirestore.photographerRepliedAt),
      (fromJson.lastMessageAt, fromFirestore.lastMessageAt),
      (fromJson.createdAt, fromFirestore.createdAt),
      (fromJson.updatedAt, fromFirestore.updatedAt),
    ]) {
      expect(a, b!.toUtc());
    }
    expect(
      fromJson.copyWith(
        photographerRepliedAt: fromFirestore.photographerRepliedAt,
        lastMessageAt: fromFirestore.lastMessageAt,
        createdAt: fromFirestore.createdAt,
        updatedAt: fromFirestore.updatedAt,
      ),
      fromFirestore,
    );
      expect(fromJson.lastMessageAt!.isUtc, isTrue);
      expect(fromJson.readOnlyAt, isNull);
    },
  );

  test('an empty assigneeId and an unknown kind read like Firestore', () {
    final t = chatThreadFromJson({
      ...serverChat(),
      'assigneeId': '',
      'kind': 'event_group',
    });
    expect(t.assigneeId, isNull);
    expect(t.kind, ChatKind.inquiry);
  });

  test('ChatMessage: text, image with url, location, system', () {
    final text = chatMessageFromJson({
      'id': 'm1',
      'chatId': 'c1_p1',
      'senderId': 'c1',
      'type': 'text',
      'body': 'hi',
      'image': null,
      'point': null,
      'system': null,
      'createdAt': t0.toIso8601String(),
    });
    expect(text.type, MessageType.text);
    expect(text.body, 'hi');
    expect(text.createdAt, t0);
    expect(text.createdAt.isUtc, isTrue);
    expect(text.sendState, MessageSendState.sent);

    final image = chatMessageFromJson({
      'id': 'm2',
      'chatId': 'c1_p1',
      'senderId': 'c1',
      'type': 'image',
      'body': null,
      'image': {'fileId': 'f1', 'url': 'https://cdn.test/f1.jpg'},
      'point': null,
      'system': null,
      'createdAt': t0.toIso8601String(),
    });
    expect(image.type, MessageType.image);
    expect(image.imagePath, 'f1');
    expect(image.imageUrl, 'https://cdn.test/f1.jpg');

    final hidden = chatMessageFromJson({
      'id': 'm2',
      'chatId': 'c1_p1',
      'senderId': 'c1',
      'type': 'image',
      'body': null,
      'image': {'fileId': 'f1', 'url': null},
      'point': null,
      'system': null,
      'createdAt': t0.toIso8601String(),
    });
    expect(hidden.imageUrl, isNull);
    expect(hidden.imagePath, 'f1');

    final loc = chatMessageFromJson({
      'id': 'm3',
      'chatId': 'c1_p1',
      'senderId': 'c1',
      'type': 'location',
      'body': null,
      'image': null,
      'point': {'lat': 10.5, 'lng': 106.25},
      'system': null,
      'createdAt': t0.toIso8601String(),
    });
    expect(loc.point, (lat: 10.5, lng: 106.25));

    final sys = chatMessageFromJson({
      'id': 'm4',
      'chatId': 'c1_p1',
      'senderId': null,
      'type': 'system',
      'body': null,
      'image': null,
      'point': null,
      'system': {
        'kind': 'reschedule_proposal',
        'proposal': {
          'day': '2026-12-01',
          'start': '09:00',
          'end': '11:00',
          'byRole': 'photographer',
        },
        'answer': 'accepted',
        'answeredBy': 'c1',
        'answeredAt': t1.toIso8601String(),
      },
      'createdAt': t0.toIso8601String(),
    });
    expect(sys.senderId, isNull);
    expect(sys.type, MessageType.system);
    expect(sys.system!.kind, 'reschedule_proposal');
    expect(sys.system!.proposal!.byRole, 'photographer');
    expect(sys.system!.answeredAt, t1);
  });

  test('ChatListItem carries the unread count', () {
    final item = chatListItemFromJson({'chat': serverChat(), 'unreadCount': 3});
    expect(item.unreadCount, 3);
    expect(item.thread.id, 'c1_p1');
  });

  test('a malformed body is an ApiException(malformed)', () {
    expect(
      () => chatThreadFromJson({'id': 'x'}),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          ApiException.malformed,
        ),
      ),
    );
    expect(() => chatMessageFromJson('nope'), throwsA(isA<ApiException>()));
  });

  test('every ApiException code maps like the callable codes', () {
    const table = {
      'limit_exceeded': ChatErrorCode.limitExceeded,
      'not_eligible': ChatErrorCode.notEligible,
      'permission_denied': ChatErrorCode.permissionDenied,
      'unauthenticated': ChatErrorCode.permissionDenied,
      'not_found': ChatErrorCode.notFound,
      'conflict': ChatErrorCode.conflict,
      'day_taken': ChatErrorCode.dayTaken,
      'invalid_argument': ChatErrorCode.invalidArgument,
      'blocked': ChatErrorCode.blocked,
      'network': ChatErrorCode.network,
      'internal': ChatErrorCode.unknown,
      'malformed': ChatErrorCode.unknown,
    };
    for (final MapEntry(:key, :value) in table.entries) {
      expect(chatErrorCodeOf(key), value, reason: key);
    }
  });
}
