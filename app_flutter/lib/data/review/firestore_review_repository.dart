import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/review/review_repository.dart';

class FirestoreReviewRepository implements ReviewRepository {
  FirestoreReviewRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _customFunctions = functions;

  final FirebaseFirestore _firestore;
  final FirebaseFunctions? _customFunctions;

  FirebaseFunctions get _functions =>
      _customFunctions ??
      FirebaseFunctions.instanceFor(region: 'asia-southeast1');

  @visibleForTesting
  static ReviewErrorCode mapFunctionsError(dynamic e) {
    if (e is FirebaseFunctionsException) {
      final detailsCode =
          e.details is Map ? (e.details as Map)['code'] as String? : null;
      for (final candidate in [detailsCode, e.code, e.message]) {
        if (candidate == null) continue;
        final mapped = switch (candidate) {
          'conflict' ||
          'aborted' ||
          'already-exists' =>
            ReviewErrorCode.conflict,
          'not_eligible' ||
          'failed-precondition' =>
            ReviewErrorCode.notEligible,
          'permission_denied' ||
          'permission-denied' ||
          'unauthenticated' =>
            ReviewErrorCode.permissionDenied,
          'not_found' || 'not-found' => ReviewErrorCode.notFound,
          'invalid_argument' ||
          'invalid-argument' =>
            ReviewErrorCode.invalidArgument,
          'unavailable' || 'deadline-exceeded' => ReviewErrorCode.network,
          _ => null,
        };
        if (mapped != null) return mapped;
      }
    }
    return ReviewErrorCode.unknown;
  }

  @override
  Stream<Review?> watchReview(String bookingId) {
    return _firestore
        .collection('reviews')
        .doc(bookingId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return reviewFromFirestore(doc);
    });
  }

  @override
  Future<ReviewPage> forPhotographer(
    String photographerId, {
    String? after,
    int limit = 10,
  }) async {
    Query<Map<String, dynamic>> query = _firestore
        .collection('reviews')
        .where('photographerId', isEqualTo: photographerId)
        .orderBy('createdAt', descending: true);

    // The cursor is opaque to callers: the id of the last review of the page.
    if (after is String) {
      final last = await _firestore.collection('reviews').doc(after).get();
      if (last.exists) query = query.startAfterDocument(last);
    }

    final snap = await query.limit(limit + 1).get();
    final docs = snap.docs;
    final hasMore = docs.length > limit;
    final pageDocs = hasMore ? docs.sublist(0, limit) : docs;
    final items = pageDocs.map((d) => reviewFromFirestore(d)).toList();
    final next = hasMore ? pageDocs.last.id : null;

    return ReviewPage(
      items: items,
      next: next,
      hasMore: hasMore,
    );
  }

  @override
  Future<String?> submit({
    required String bookingId,
    required Verdict verdict,
    required int hits,
    required List<ReviewReason> reasons,
    required String text,
    String? postId,
    List<ReviewPhoto> photos = const [],
    StudioReviewDraft? studio,
  }) async {
    try {
      final res = await _functions
          .httpsCallable('submitReview')
          .call<Map<String, dynamic>>({
        'bookingId': bookingId,
        'verdict': verdict.code,
        'hits': hits,
        'reasons': reasons.map((r) => r.code).toList(),
        'text': text,
        'postId': postId,
        'photos': photos.map((p) => p.toMap()).toList(),
        if (studio != null) 'studio': studio.toMap(),
      });
      return res.data['postId'] as String?;
    } catch (e) {
      throw ReviewException(mapFunctionsError(e), e.toString());
    }
  }
}

/// The legacy star rating a doc without `verdict` had maps to a verdict
/// (display only): 4 and 5 stars read as one tomato, anything lower (or no
/// rating) as one brick.
const int _legacyTomatoMinStars = 4;

@visibleForTesting
Review reviewFromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
  final data = doc.data() ?? {};
  DateTime toDate(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
    return DateTime.now();
  }

  // Same rules as the server reader (functions `reviewFromFirestore`).
  final known = Verdict.fromCode(data['verdict']);
  // A star doc left in an emulator export: read it, never count it. No
  // rating (or a non-number) reads as a brick, like the server.
  final rating = data['rating'];
  final verdict = known ??
      (rating is num && rating >= _legacyTomatoMinStars
          ? Verdict.tomato
          : Verdict.brick);
  final rawHits = data['hits'];
  // Out of range, fractional or not a number: one hit (no clamping).
  final hits = known != null &&
          rawHits is num &&
          rawHits == rawHits.truncateToDouble() &&
          rawHits >= 1 &&
          rawHits <= kReviewHitsMax
      ? rawHits.toInt()
      : 1;
  final rawIntensity = data['intensity'];
  final intensity = known != null && rawIntensity is num &&
          rawIntensity.isFinite
      ? rawIntensity.toDouble()
      : intensityOf(hits);
  // Reasons only on a brick, known codes once each; a studio review has
  // its own list.
  final studio = data['subjectType'] == 'studio';
  final reasons = <ReviewReason>[];
  final studioReasons = <StudioReviewReason>[];
  if (known == Verdict.brick && data['reasons'] is List) {
    for (final c in data['reasons'] as List) {
      if (studio) {
        final reason = StudioReviewReason.fromCode(c);
        if (reason != null && !studioReasons.contains(reason)) {
          studioReasons.add(reason);
        }
      } else {
        final reason = ReviewReason.fromCode(c);
        if (reason != null && !reasons.contains(reason)) reasons.add(reason);
      }
    }
  }
  String? name(Object? v) => v is String && v.isNotEmpty ? v : null;
  final photographerId = data['photographerId'] as String? ?? '';
  final rawBookingId = data['bookingId'];
  return Review(
    bookingId: rawBookingId is String && rawBookingId.isNotEmpty
        ? rawBookingId
        : doc.id,
    subjectType: studio ? 'studio' : 'photographer',
    subjectId: data['subjectId'] as String? ?? photographerId,
    customerId: data['customerId'] as String? ?? '',
    photographerId: photographerId,
    serviceId: data['serviceId'] as String? ?? '',
    serviceName: data['serviceName'] as String?,
    bookingDay: data['bookingDay'] as String?,
    verdict: verdict,
    hits: hits,
    intensity: intensity,
    reasons: reasons,
    studioReasons: studioReasons,
    text: data['text'] as String? ?? '',
    photoPostId: data['photoPostId'] as String?,
    createdAt: toDate(data['createdAt']),
    viaStudioId: name(data['viaStudioId']),
    viaStudioName: name(data['viaStudioName']),
    assigneeId: name(data['assigneeId']),
    assigneeName: name(data['assigneeName']),
  );
}
