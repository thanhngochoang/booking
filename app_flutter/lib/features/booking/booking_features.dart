import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_providers.dart';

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

  /// Offer the late-delivery cancel (S05.08). False when the booking cluster
  /// is self-hosted: the API cannot serve it until be#55.
  final bool lateCancel;
}

final bookingFeaturesProvider = Provider<BookingFeatures>(
  (ref) => BookingFeatures(
    chat: true,
    reschedule: true,
    review: true,
    lateCancel: !ref.watch(backendConfigProvider).uses(SelfhostedRepo.booking),
  ),
);

/// "Now" that re-emits every [period]; widgets showing time-dependent text watch it.
final nowTickerProvider =
    StreamProvider.autoDispose.family<DateTime, Duration>((ref, period) async* {
      final now = ref.watch(clockProvider);
      yield now();
      yield* Stream.periodic(period, (_) => now());
    });
