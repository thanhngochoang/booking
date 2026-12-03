import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/review/firestore_review_repository.dart';
import 'package:photobooking/data/review/http_review_repository.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/review/review_repository.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  if (ref.watch(backendConfigProvider).uses(SelfhostedRepo.delivery)) {
    return HttpReviewRepository(
      api: ref.watch(apiClientProvider),
      channel: ref.watch(realtimeChannelProvider),
    );
  }
  return FirestoreReviewRepository();
});

final bookingReviewProvider =
    StreamProvider.autoDispose.family<Review?, String>((ref, bookingId) {
  return ref.watch(reviewRepositoryProvider).watchReview(bookingId);
});
