// lib/data/booking/booking_topics.dart

/// The realtime topics of the booking cluster, copied once from booking-be
/// `src/modules/booking/pg/emit.ts` (`TOPICS`): a booking write emits to the
/// parties of the booking, a price or availability write to everyone. Names
/// use `_`, never `-` (the topic grammar). Only the topics the app's
/// repositories watch are listed.
abstract final class BookingTopics {
  static String booking(String id) => 'booking:$id';
  static String bookings(String uid) => 'user:$uid:bookings';
  static String assigned(String uid) => 'user:$uid:assigned';
  static String addons(String uid) => 'user:$uid:addons';
  static String priceRules(String providerId) => 'price_rules:$providerId';
  static String availability(String uid) => 'availability:$uid';
  static String eventRegistration(String regId) => 'event_registration:$regId';
  static String entryDay(String eventId, String day) =>
      'entry_day:${eventId}_$day';
}
