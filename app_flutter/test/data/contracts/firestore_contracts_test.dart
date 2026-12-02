// test/data/contracts/firestore_contracts_test.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/account/firebase_account_repository.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/photographer/callable_provider_repository.dart';
import 'package:photobooking/data/photographer/photographer_contact_repository.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';
import 'package:photobooking/data/safety/firestore_safety_repository.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/data/user/user_repository.dart';

import 'account_repository_contract.dart';
import 'photographer_contact_contract.dart';
import 'provider_repository_contract.dart';
import 'safety_repository_contract.dart';
import 'user_contact_contract.dart';
import 'user_repository_contract.dart';

class _FakeResult<T> implements HttpsCallableResult<T> {
  _FakeResult(this.data);
  @override
  final T data;
}

class _FakeCallable extends Fake implements HttpsCallable {
  _FakeCallable(this.handler);
  final Future<dynamic> Function(dynamic parameters) handler;

  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    final result = await handler(parameters);
    return _FakeResult<T>(result as T);
  }
}

class _FakeFunctions extends Fake implements FirebaseFunctions {
  _FakeFunctions(this.handler);
  final Future<dynamic> Function(String name, dynamic parameters) handler;

  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) {
    return _FakeCallable((params) => handler(name, params));
  }
}

void main() {
  userRepositoryContract(
    'Firestore',
    () async =>
        (repo: FirestoreUserRepository(db: FakeFirebaseFirestore()), uid: 'u1'),
  );
  userContactRepositoryContract(
    'Firestore',
    () async => (
      repo: FirestoreUserContactRepository(db: FakeFirebaseFirestore()),
      uid: 'u1',
    ),
  );
  photographerContactRepositoryContract(
    'Firestore',
    () async => (
      repo: FirestorePhotographerContactRepository(db: FakeFirebaseFirestore()),
      uid: 'p1',
    ),
  );

  accountRepositoryContract('Firestore', ({
    bool deadlinePassedOnRestore = false,
    bool limitExceededOnExport = false,
    List<DeletionBlocker>? blockers,
  }) async {
    final db = FakeFirebaseFirestore();
    final uid = 'u1';

    final functions = _FakeFunctions((name, params) async {
      if (name == 'getAccountDeletionBlockers') {
        return <String, dynamic>{
          'blockers': [
            for (final b in blockers ?? <DeletionBlocker>[])
              <String, dynamic>{
                'kind': switch (b.kind) {
                  BlockerKind.openBooking => 'open_booking',
                  BlockerKind.heldPayment => 'held_payment',
                  _ => 'open_booking',
                },
                'count': b.count,
                'amount': b.amount,
              },
          ],
        };
      }
      if (name == 'requestAccountDeletion') {
        final until = DateTime.now().add(const Duration(days: 30));
        await db.collection('users').doc(uid).set({
          'accountStatus': 'deletion_pending',
          'restoreUntil': until.toIso8601String(),
        }, SetOptions(merge: true));
        return <String, dynamic>{'restoreUntil': until.toIso8601String()};
      }
      if (name == 'restoreAccount') {
        if (deadlinePassedOnRestore) {
          throw FirebaseFunctionsException(
            message: 'deadline_passed',
            code: 'failed-precondition',
            details: {'code': 'deadline_passed'},
          );
        }
        await db.collection('users').doc(uid).set({
          'accountStatus': 'active',
          'restoreUntil': null,
        }, SetOptions(merge: true));
        return <String, dynamic>{};
      }
      if (name == 'requestDataExport') {
        if (limitExceededOnExport) {
          throw FirebaseFunctionsException(
            message: 'limit_exceeded',
            code: 'resource-exhausted',
            details: {'code': 'limit_exceeded'},
          );
        }
        return <String, dynamic>{
          'path': 'exports/$uid/exp_1.json',
          'sizeBytes': 1024,
          'createdAt': DateTime.now().toIso8601String(),
          'expiresAt': DateTime.now()
              .add(const Duration(days: 7))
              .toIso8601String(),
        };
      }
      throw UnimplementedError(name);
    });

    final repo = FirebaseAccountRepository(
      db: db,
      functions: functions,
      urlResolver: FakeMediaUrlResolver(),
    );
    return (repo: repo, uid: uid);
  });

  providerRepositoryContract('Firestore', ({ProviderError? failWith}) async {
    final db = FakeFirebaseFirestore();
    final uid = 'p1';

    final functions = _FakeFunctions((name, params) async {
      final data = (params as Map?) ?? {};
      if (name == 'setProviderType') {
        if (failWith != null) {
          throw FirebaseFunctionsException(
            message: failWith.code,
            code: 'failed-precondition',
            details: {'code': failWith.code},
          );
        }
        return {'providerType': data['type']};
      }
      if (name == 'setStudioAddress') {
        await db
            .doc('photographers/$uid/private/studioAddress')
            .set(Map<String, dynamic>.from(data));
        return <String, dynamic>{};
      }
      throw UnimplementedError(name);
    });

    final repo = CallableProviderRepository(functions: functions, db: db);
    return (repo: repo, uid: uid);
  });

  safetyRepositoryContract('Firestore', ({SafetyError? nextError}) async {
    final db = FakeFirebaseFirestore();
    final uid = 'u1';

    final functions = _FakeFunctions((name, params) async {
      final data = (params as Map?) ?? {};
      if (nextError != null) {
        throw FirebaseFunctionsException(
          message: nextError.code,
          code: nextError.code == 'limit_exceeded'
              ? 'resource-exhausted'
              : 'unknown',
          details: {'code': nextError.code},
        );
      }
      if (name == 'blockUser') {
        final target = data['userId'] as String;
        final doc = await db
            .collection('users')
            .doc(uid)
            .collection('private')
            .doc('blocks')
            .get();
        final blocked = List<String>.from(
          (doc.data()?['blockedIds'] as List?) ?? [],
        );
        if (!blocked.contains(target)) blocked.add(target);
        await db
            .collection('users')
            .doc(uid)
            .collection('private')
            .doc('blocks')
            .set({'blockedIds': blocked}, SetOptions(merge: true));
        return <String, dynamic>{};
      }
      if (name == 'unblockUser') {
        final target = data['userId'] as String;
        final doc = await db
            .collection('users')
            .doc(uid)
            .collection('private')
            .doc('blocks')
            .get();
        final blocked = List<String>.from(
          (doc.data()?['blockedIds'] as List?) ?? [],
        );
        blocked.remove(target);
        await db
            .collection('users')
            .doc(uid)
            .collection('private')
            .doc('blocks')
            .set({'blockedIds': blocked}, SetOptions(merge: true));
        return <String, dynamic>{};
      }
      if (name == 'submitReport') {
        return <String, dynamic>{
          'reportId': 'rep_1',
          'duplicate': false,
          'blocked': data['block'] == true,
        };
      }
      throw UnimplementedError(name);
    });

    final repo = FirestoreSafetyRepository(
      uid: uid,
      firestore: db,
      functions: functions,
    );
    return (repo: repo, uid: uid);
  });
}
