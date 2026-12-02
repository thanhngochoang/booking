import 'dart:io' show SocketException;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:photobooking/data/backend/backend_config.dart';
import 'package:photobooking/data/booking/booking_repository.dart'
    show BookingException;
import 'package:photobooking/data/payments/firestore_values.dart';
import 'package:photobooking/data/payments/payment_history.dart';
import 'package:photobooking/data/payments/payment_instructions.dart';
import 'package:photobooking/data/payments/payments_repository.dart';

bool _validId(String id) => id.isNotEmpty && !id.contains('/');

/// The stable code of a callable refusal: `details.code`, else the transport
/// code in snake_case (as `firestore_earnings_repository.dart`); `network`
/// when the server could not be reached.
String _codeOf(FirebaseFunctionsException error) {
  final details = error.details;
  if (details is Map && details['code'] is String) {
    return details['code'] as String;
  }
  return switch (error.code) {
    'unavailable' || 'deadline-exceeded' => 'network',
    'unauthenticated' || 'permission-denied' => 'permission_denied',
    'resource-exhausted' => 'limit_exceeded',
    'aborted' => 'conflict',
    final code => code.replaceAll('-', '_'),
  };
}

/// Payments on Firebase: the callables of V1 and S22.04, and the owner-only
/// S22.01 projection (`users/{uid}/payments`, `users/{uid}/private/paymentTotals`).
class FirebasePaymentsRepository implements PaymentsRepository {
  FirebasePaymentsRepository({
    FirebaseFunctions? functions,
    FirebaseFirestore? firestore,
  }) : _functionsOverride = functions,
       _firestoreOverride = firestore;

  final FirebaseFunctions? _functionsOverride;
  final FirebaseFirestore? _firestoreOverride;
  FirebaseFunctions get _functions =>
      _functionsOverride ??
      FirebaseFunctions.instanceFor(region: functionsRegion);
  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;

  /// Calls [name]; a refusal or a network failure leaves as a
  /// [BookingException] with its code only. Anything else (a bug) is rethrown
  /// with its stack trace.
  Future<T> _call<T>(String name, Map<String, Object> payload) async {
    try {
      final res = await _functions.httpsCallable(name).call<T>(payload);
      return res.data;
    } on FirebaseFunctionsException catch (e) {
      throw BookingException(_codeOf(e));
    } on SocketException {
      throw const BookingException('network');
    }
  }

  @override
  Future<String> confirmFake(
    String paymentId, {
    FakeTransferKind kind = FakeTransferKind.exact,
  }) async {
    final data = await _call<Map<String, dynamic>>('confirmFakePayment', {
      'paymentId': paymentId,
      'kind': kind.code,
    });
    final outcome = data['outcome'];
    if (outcome is String) return outcome;
    return 'needs_review';
  }

  @override
  Future<PaymentInstructions?> instructions(String paymentId) async {
    final data = await _call<Map<String, dynamic>>('getPaymentInstructions', {
      'paymentId': paymentId,
    });
    return paymentInstructionsFrom(data['instructions']);
  }

  @override
  Stream<List<PayerPaymentRow>> watchHistory(String uid, {required int limit}) {
    if (!_validId(uid)) return Stream.value(const <PayerPaymentRow>[]);
    return _db
        .collection('users')
        .doc(uid)
        .collection('payments')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => [
            for (final d in snap.docs)
              ?payerRowFrom(d.id, firestorePlainMap(d.data())),
          ],
        );
  }

  @override
  Stream<PaymentTotals> watchTotals(String uid) {
    if (!_validId(uid)) return Stream.value(const PaymentTotals());
    return _db
        .collection('users')
        .doc(uid)
        .collection('private')
        .doc('paymentTotals')
        .snapshots()
        .map((s) => paymentTotalsFrom(firestorePlainMap(s.data())));
  }

  @override
  Future<PendingRefund?> pendingRefund(RefundSubject subject) async =>
      pendingRefundFrom(await _call<Object?>('pendingRefund', subject.payload));

  @override
  Future<({String holderName, String bankName, String accountLast4})>
  lookupRefundAccount({
    required String refundId,
    required String bankCode,
    required String accountNumber,
  }) async {
    final d = await _call<Object?>('lookupRefundAccount', {
      'refundId': refundId,
      'bankCode': bankCode,
      'accountNumber': accountNumber,
    });
    if (d is! Map ||
        d['holderName'] is! String ||
        d['bankName'] is! String ||
        d['accountLast4'] is! String) {
      throw const BookingException('unknown');
    }
    return (
      holderName: d['holderName'] as String,
      bankName: d['bankName'] as String,
      accountLast4: d['accountLast4'] as String,
    );
  }

  @override
  Future<String> chooseRefundAccount({
    required String refundId,
    required RefundAccountChoice use,
    ({String bankCode, String accountLast4})? shown,
  }) async {
    final d = await _call<Object?>('chooseRefundAccount', {
      'refundId': refundId,
      'use': use.code,
      if (shown != null) ...{
        'bankCode': shown.bankCode,
        'accountLast4': shown.accountLast4,
      },
    });
    final status = d is Map ? d['status'] : null;
    if (status is! String) throw const BookingException('unknown');
    return status;
  }
}

