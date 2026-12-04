import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/clock/clock.dart';

@immutable
class BookingFeatures {
  const BookingFeatures({
    required this.chat,
    required this.reschedule,
    required this.review,
    this.lateCancel = true,
  });

  final bool chat;
  final bool reschedule;
  final bool review;

  /// Offer the late-delivery cancel (S05.08). Both backends serve it (the API
  /// since be#55: `POST /v1/bookings/{id}/delivery/cancel-late`).
  final bool lateCancel;
}

final bookingFeaturesProvider = Provider<BookingFeatures>(
  (ref) => const BookingFeatures(
    chat: true,
    reschedule: true,
    review: true,
  ),
);

/// "Now" that re-emits every [period]; widgets showing time-dependent text watch it.
final nowTickerProvider =
    StreamProvider.autoDispose.family<DateTime, Duration>((ref, period) async* {
      final now = ref.watch(clockProvider);
      yield now();
      yield* Stream.periodic(period, (_) => now());
    });
