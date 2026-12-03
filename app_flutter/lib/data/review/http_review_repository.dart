// lib/data/review/http_review_repository.dart
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/delivery/delivery_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/review/review_repository.dart';

/// `ReviewRepository` over the booking-be API (#55). A booking's review is
/// live on `booking:<id>:review` (an event says "fetch again"). Failures leave
/// as [ReviewException] with the code the Firestore adapter gave the same case.
class HttpReviewRepository implements ReviewRepository {
  HttpReviewRepository({required this.api, this.channel});

  final ApiClient api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw ReviewException(reviewErrorCodeOf(e.code), e.toString());
    }
  }

  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  /// The photographer's review of the booking; the studio review of a studio
  /// booking is read by `getBookingReview` too but has no place in this port.
  @override
  Stream<Review?> watchReview(String bookingId) => watchQuery(
    topics: [DeliveryTopics.review(bookingId)],
    channel: channel,
    fetch: () => _guard(() async {
      final res = _object(await api.get(ApiPaths.bookingReview(bookingId)));
      final review = res['review'];
      return review == null ? null : reviewFromJson(review);
    }),
  );

  @override
  Future<ReviewPage> forPhotographer(
    String photographerId, {
    String? after,
    int limit = 10,
  }) => _guard(() async {
    final res = await api.get(
      ApiPaths.photographerReviews(photographerId),
      query: {'after': ?after, 'limit': '$limit'},
    );
    return reviewPageFromJson(res);
  });

  /// `postId` (a client-chosen post id of the Firestore callable) has no
  /// place on the API: the server makes the real-shoot post itself.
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
  }) => _guard(() async {
    final res = _object(
      await api.post(
        ApiPaths.bookingReview(bookingId),
        submitReviewBody(
          verdict: verdict,
          hits: hits,
          reasons: reasons,
          text: text,
          photos: photos,
          studio: studio,
        ),
        idempotencyKey: newUlid(),
      ),
    );
    final id = res['postId'];
    return id is String ? id : null;
  });
}

ReviewErrorCode reviewErrorCodeOf(String code) => switch (code) {
  'conflict' => ReviewErrorCode.conflict,
  'not_eligible' => ReviewErrorCode.notEligible,
  'permission_denied' || 'unauthenticated' => ReviewErrorCode.permissionDenied,
  'not_found' => ReviewErrorCode.notFound,
  'invalid_argument' => ReviewErrorCode.invalidArgument,
  ApiException.network => ReviewErrorCode.network,
  _ => ReviewErrorCode.unknown,
};
