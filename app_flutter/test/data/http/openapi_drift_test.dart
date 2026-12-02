// test/data/http/openapi_drift_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/chat/chat_wire.dart';
import 'package:photobooking/data/contact/contact_link_repository.dart';
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/wire_post.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/notifications/notification_prefs.dart';
import 'package:photobooking/data/notifications/notification_wire.dart';
import 'package:photobooking/data/photographer/photographer_contact.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:yaml/yaml.dart';

/// The hand-written client against the booking-be contract (snapshot in
/// test/data/contracts/openapi.yaml): if the contract changes, this fails
/// until the app follows.
void main() {
  final doc = loadYaml(
    File('test/data/contracts/openapi.yaml').readAsStringSync(),
  ) as YamlMap;
  final paths = doc['paths'] as YamlMap;
  final schemas = (doc['components'] as YamlMap)['schemas'] as YamlMap;

  YamlMap resolve(Object? node) {
    var n = node! as YamlMap;
    while (n.containsKey(r'$ref')) {
      n = schemas[(n[r'$ref'] as String).split('/').last] as YamlMap;
    }
    return n;
  }

  test('every call the app makes exists in the contract', () {
    for (final (method, path) in apiOperations) {
      final item = paths[path] as YamlMap?;
      expect(item, isNotNull, reason: path);
      expect(item![method.toLowerCase()], isNotNull, reason: '$method $path');
    }
  });

  test('ApiPaths builds exactly those paths', () {
    String fill(String template) =>
        template.replaceAll(RegExp(r'\{\w+\}'), 'id1');
    expect(
      {
        ApiPaths.me,
        ApiPaths.user('id1'),
        ApiPaths.userRole('id1'),
        ApiPaths.userContact('id1'),
        ApiPaths.photographer('id1'),
        ApiPaths.contactChannels('id1'),
        ApiPaths.contactNumbers('id1'),
        ApiPaths.serviceArea('id1'),
        ApiPaths.contactSetup('id1'),
        ApiPaths.contactLinks,
        ApiPaths.device('id1'),
        ApiPaths.events,
        ApiPaths.files,
        ApiPaths.file('id1'),
        ApiPaths.fileComplete('id1'),
        ApiPaths.account,
        ApiPaths.deletionBlockers,
        ApiPaths.accountDeletion,
        ApiPaths.accountRestore,
        ApiPaths.dataExports,
        ApiPaths.latestDataExport,
        ApiPaths.dataExportDownload('id1'),
        ApiPaths.blockIndex,
        ApiPaths.blocks,
        ApiPaths.block('id1'),
        ApiPaths.reports,
        ApiPaths.myIntro,
        ApiPaths.photographerSkills('id1'),
        ApiPaths.mySkills,
        ApiPaths.photographerServices('id1'),
        ApiPaths.myServices,
        ApiPaths.myService('id1'),
        ApiPaths.myServiceOrder,
        ApiPaths.providerType,
        ApiPaths.studioAddress,
        ApiPaths.discoveryVisibility,
        ApiPaths.follow('id1'),
        ApiPaths.following,
        ApiPaths.followingIds,
        ApiPaths.followers('id1'),
        ApiPaths.savedPhotographer('id1'),
        ApiPaths.savedPhotographers,
        ApiPaths.socialCounts,
        ApiPaths.posts,
        ApiPaths.post('id1'),
        ApiPaths.postLike('id1'),
        ApiPaths.postSave('id1'),
        ApiPaths.photographerPosts('id1'),
        ApiPaths.userPosts('id1'),
        ApiPaths.userPostsCount('id1'),
        ApiPaths.albumPosts('id1'),
        ApiPaths.myEngagement,
        ApiPaths.savedPosts,
        ApiPaths.albums,
        ApiPaths.album('id1'),
        ApiPaths.albumsReorder,
        ApiPaths.albumsMovePosts,
        ApiPaths.albumReorderPosts('id1'),
        ApiPaths.photographerAlbums('id1'),
        ApiPaths.awards,
        ApiPaths.award('id1'),
        ApiPaths.myAwards,
        ApiPaths.photographerAwards('id1'),
        ApiPaths.badges,
        ApiPaths.userBadges('id1'),
        ApiPaths.myBadgeProgress,
        ApiPaths.hotSpots,
        ApiPaths.spotDirectory,
        ApiPaths.spot('id1'),
        ApiPaths.spotPosts('id1'),
        ApiPaths.exploreCatalog,
        ApiPaths.photographerSummaries,
        ApiPaths.freeThisWeek,
        ApiPaths.candidates,
        ApiPaths.chats,
        ApiPaths.chatInquiries,
        ApiPaths.chat('id1'),
        ApiPaths.chatMessages('id1'),
        ApiPaths.chatPins('id1'),
        ApiPaths.chatRead('id1'),
        ApiPaths.notifications,
        ApiPaths.unreadNotificationCount,
        ApiPaths.notificationsRead,
        ApiPaths.notificationsReadAll,
        ApiPaths.notificationTargetExists,
        ApiPaths.notificationPrefs,
      },
      {for (final (_, p) in apiOperations) fill(p)},
    );
  });

  test(
    'request bodies use only contract properties, and all required ones',
    () {
      void check(String name, Map<String, Object?> body) {
        final s = resolve(schemas[name]);
        final props = s['properties'] as YamlMap;
        final required =
            (s['required'] as YamlList?)?.cast<String>() ?? const <String>[];
        expect(
          props.keys.toSet().containsAll(body.keys),
          isTrue,
          reason: '$name: ${body.keys}',
        );
        for (final r in required) {
          expect(body.containsKey(r), isTrue, reason: '$name needs $r');
        }
        for (final MapEntry(:key, :value) in body.entries) {
          final ref = (props[key] as YamlMap)[r'$ref'] as String?;
          if (value is Map<String, Object?> && ref != null) {
            check(ref.split('/').last, value);
          }
        }
      }

      check(
        'EnsureProfileRequest',
        ensureProfileBody(
          const AuthUser(
            uid: 'u1',
            displayName: 'Lan',
            photoUrl: 'https://x.test/a.jpg',
          ),
        ),
      );
      check('UpdateUserRequest', updateUserBody('Lan'));
      check('SetRoleRequest', setRoleBody(UserRole.photographer));
      check(
        'CreatePostRequest',
        createPostBody(
          const PostDraft(
            id: 'd1',
            photographerId: 'p1',
            serviceId: 's1',
            specialtyId: 'portrait',
            styleId: 'film',
            locationName: 'Hồ Gươm',
            images: [PostImage(url: 'https://x', fileId: 'f1')],
            albumId: 'a1',
            spotId: 'sp1',
          ),
        ),
      );
      check(
        'SaveUserContactRequest',
        saveContactBody(
          phone: '+84903123456',
          allowZalo: true,
          allowWhatsApp: false,
        ),
      );
      check(
        'ContactSetupRequest',
        contactSetupBody(
          area: const ServiceArea(city: 'Hà Nội', radiusKm: 20),
          channels: const ContactChannels(call: true),
          numbers: const ContactNumbers(
            phone: '+84903123456',
            zaloPhone: '+84912345678',
            whatsappPhone: '+14155552671',
          ),
        ),
      );
      check(
        'ContactLinkRequest',
        callableData(const ContactSubject.booking('b1'), ContactChannel.zalo),
      );
      check(
        'RegisterDeviceRequest',
        registerDeviceBody(token: 't', platform: 'android'),
      );
      check('SendMessageRequest', sendMessageBody('text', 'k1', body: 'hi'));
      check('SendMessageRequest', sendMessageBody('image', 'k1', fileId: 'f1'));
      check(
        'SendMessageRequest',
        sendMessageBody('location', 'k1', point: (lat: 10.5, lng: 106.5)),
      );
      check(
        'NotificationPrefs',
        notificationPrefsToJson(NotificationPrefs.defaults),
      );
      check('CreateFileRequest', {
        'purpose': 'avatar',
        'contentType': 'image/jpeg',
        'size': 1000,
      });
    },
  );

  test(
    'response mappers accept a contract-shaped sample of every response schema',
    () {
      Object? sample(Object? node) {
        final s = resolve(node);
        final values = s['enum'] as YamlList?;
        if (values != null) return values.firstWhere((v) => v != null);
        return switch (s['type']) {
          'object' => {
            for (final key in (s['required'] as YamlList).cast<String>())
              key: sample((s['properties'] as YamlMap)[key]),
          },
          'boolean' => true,
          'integer' => 20,
          _ when s['format'] == 'date-time' => '2026-10-01T00:00:00Z',
          _ when (s['pattern'] as String?)?.contains('84') ?? false =>
            '+84903123456',
          _ => 'id1',
        };
      }

      expect(
        () => profileFromJson(sample(schemas['UserProfile'])),
        returnsNormally,
      );
      expect(
        () => userContactFromJson(sample(schemas['UserContact'])),
        returnsNormally,
      );
      expect(
        () => channelsFromJson(sample(schemas['ContactChannels'])),
        returnsNormally,
      );
      expect(
        () => numbersFromJson(sample(schemas['ContactNumbers'])),
        returnsNormally,
      );
      expect(
        () => areaFromJson(sample(schemas['ServiceArea'])),
        returnsNormally,
      );
      expect(
        () => parseLinkResponse(sample(schemas['ContactLinkResponse'])),
        returnsNormally,
      );
    },
  );

  test('snapshot contains the staff operations and error details', () {
    const staffOps = [
      'setStaffRole',
      'resetStaffMfa',
      'findUserForStaff',
      'decideStaffApproval',
      'cancelStaffApproval',
      'getStaffMe',
      'listStaffMembers',
      'listAuditLog',
      'listStaffApprovals',
    ];
    final operationIds = <String>{};
    for (final pathItem in paths.values) {
      if (pathItem is YamlMap) {
        for (final op in pathItem.values) {
          if (op is YamlMap && op.containsKey('operationId')) {
            operationIds.add(op['operationId'] as String);
          }
        }
      }
    }
    for (final op in staffOps) {
      expect(
        operationIds.contains(op),
        isTrue,
        reason: 'missing operation: $op',
      );
    }
    final errorSchema = schemas['Error'] as YamlMap;
    final errorProps = errorSchema['properties'] as YamlMap;
    expect(errorProps.containsKey('details'), isTrue);
  });

  test('snapshot contains the money operations the adapters use (#53)', () {
    const moneyOps = [
      'getPaymentInstructions',
      'confirmFakePayment',
      'listMyPayments',
      'getMyPaymentTotals',
      'pendingRefund',
      'lookupRefundAccount',
      'chooseRefundAccount',
      'getMyEarnings',
      'listMyEarningItems',
      'getMyPayoutAccount',
      'lookupPayoutAccountName',
      'requestPayoutOtp',
      'savePayoutAccount',
      'getMyVerification',
      'confirmPhoneVerified',
      'startVerificationFee',
      'checkVerificationFee',
      'startIdentityVerification',
      'completeIdentityVerification',
      'acceptVerificationRules',
      'submitVerification',
      'resubmitVerification',
      'lookupTaxCode',
      'submitBusinessVerification',
    ];
    final operationIds = <String>{
      for (final pathItem in paths.values)
        if (pathItem is YamlMap)
          for (final op in pathItem.values)
            if (op is YamlMap && op.containsKey('operationId'))
              op['operationId'] as String,
    };
    for (final op in moneyOps) {
      expect(
        operationIds.contains(op),
        isTrue,
        reason: 'missing operation: $op',
      );
    }
    String template(String built) =>
        built.replaceAll(RegExp(r'/(id1|PB1)(?=/|$)'), '/{x}');
    final known = {
      for (final p in paths.keys)
        (p as String).replaceAll(RegExp(r'\{\w+\}'), '{x}'),
    };
    for (final built in [
      ApiPaths.paymentInstructions('id1'),
      ApiPaths.paymentFakeConfirm('id1'),
      ApiPaths.myPayments,
      ApiPaths.myPaymentTotals,
      ApiPaths.pendingRefund,
      ApiPaths.refundAccountLookup('id1'),
      ApiPaths.refundAccount('id1'),
      ApiPaths.myEarnings,
      ApiPaths.myEarningItems,
      ApiPaths.myPayoutAccount,
      ApiPaths.payoutNameLookup,
      ApiPaths.payoutOtp,
      ApiPaths.myVerification,
      ApiPaths.taxCode('id1'),
      for (final step in [
        'phone/confirm',
        'fee',
        'fee/check',
        'identity',
        'identity/complete',
        'rules',
        'submit',
        'resubmit',
        'business',
      ])
        ApiPaths.verification(step),
    ]) {
      expect(known.contains(template(built)), isTrue, reason: built);
    }
  });

  test('snapshot contains the chat and notification operations (#58)', () {
    const ops = [
      'listChats',
      'openInquiry',
      'getChat',
      'listChatMessages',
      'sendMessage',
      'listChatPins',
      'markChatRead',
      'listNotifications',
      'getUnreadNotificationCount',
      'markNotificationsRead',
      'markAllNotificationsRead',
      'notificationTargetExists',
      'getNotificationPrefs',
      'saveNotificationPrefs',
    ];
    final operationIds = <String>{
      for (final pathItem in paths.values)
        if (pathItem is YamlMap)
          for (final op in pathItem.values)
            if (op is YamlMap && op.containsKey('operationId'))
              op['operationId'] as String,
    };
    for (final op in ops) {
      expect(operationIds.contains(op), isTrue, reason: 'missing $op');
    }
  });
}
