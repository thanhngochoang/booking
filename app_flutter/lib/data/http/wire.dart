// lib/data/http/wire.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/booking/booking_milestones.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/passes/pass_repository.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';
import 'package:photobooking/data/photographer/photographer_contact.dart';
import 'package:photobooking/data/pricing/price_rule_repository.dart';
import 'package:photobooking/data/pricing/price_rules.dart';
import 'package:photobooking/data/studio/studio_relation.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';

/// Paths of the booking-be contract. Ids are opaque [A-Za-z0-9_-].
abstract final class ApiPaths {
  static const me = '/v1/me';
  static String user(String id) => '/v1/users/${Uri.encodeComponent(id)}';
  static String userRole(String id) => '${user(id)}/role';
  static String userContact(String id) => '${user(id)}/contact';
  static String photographer(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}';
  static String contactChannels(String id) =>
      '${photographer(id)}/contact-channels';
  static String contactNumbers(String id) =>
      '${photographer(id)}/contact-numbers';
  static String serviceArea(String id) => '${photographer(id)}/service-area';
  static String contactSetup(String id) => '${photographer(id)}/contact-setup';
  static const contactLinks = '/v1/contact-links';
  static String device(String installationId) =>
      '/v1/me/devices/${Uri.encodeComponent(installationId)}';
  static const events = '/v1/events';
  static const files = '/v1/files';
  static String file(String id) => '/v1/files/${Uri.encodeComponent(id)}';
  static String fileComplete(String id) => '${file(id)}/complete';
  static const account = '/v1/me/account';
  static const deletionBlockers = '/v1/me/account/blockers';
  static const accountDeletion = '/v1/me/account/deletion';
  static const accountRestore = '/v1/me/account/restore';
  static const dataExports = '/v1/me/data-exports';
  static const latestDataExport = '/v1/me/data-exports/latest';
  static String dataExportDownload(String id) =>
      '/v1/me/data-exports/${Uri.encodeComponent(id)}/download';
  static const blockIndex = '/v1/me/blocks/index';
  static const blocks = '/v1/me/blocks';
  static String block(String userId) =>
      '/v1/me/blocks/${Uri.encodeComponent(userId)}';
  static const reports = '/v1/reports';
  static const providerType = '/v1/me/provider-type';
  static const studioAddress = '/v1/me/studio-address';
  static const discoveryVisibility = '/v1/me/discovery-visibility';
  static const myIntro = '/v1/me/photographer/intro';
  static const mySkills = '/v1/me/photographer/skills';
  static String photographerSkills(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}/skills';
  static String photographerServices(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}/services';
  static const myServices = '/v1/me/photographer/services';
  static String myService(String serviceId) =>
      '/v1/me/photographer/services/${Uri.encodeComponent(serviceId)}';
  static const myServiceOrder = '/v1/me/photographer/services/order';
  static String follow(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}/follow';
  static const following = '/v1/me/following';
  static const followingIds = '/v1/me/following/ids';
  static String followers(String id) =>
      '/v1/photographers/${Uri.encodeComponent(id)}/followers';
  static const savedPhotographers = '/v1/me/saved-photographers';
  static String savedPhotographer(String id) =>
      '/v1/me/saved-photographers/${Uri.encodeComponent(id)}';
  static const socialCounts = '/v1/me/social-counts';
  // #52 content: posts, likes and saves.
  static const posts = '/v1/posts';
  static String post(String id) => '/v1/posts/${Uri.encodeComponent(id)}';
  static String postLike(String id) => '${post(id)}/like';
  static String postSave(String id) => '${post(id)}/save';
  static String photographerPosts(String id) => '${photographer(id)}/posts';
  static String userPosts(String id) => '${user(id)}/posts';
  static String userPostsCount(String id) => '${user(id)}/posts/count';
  static String albumPosts(String id) =>
      '/v1/albums/${Uri.encodeComponent(id)}/posts';
  static const myEngagement = '/v1/me/engagement';
  static const savedPosts = '/v1/me/saved-posts';
  static const albums = '/v1/albums';
  static String album(String id) => '/v1/albums/${Uri.encodeComponent(id)}';
  static const albumsReorder = '/v1/albums/reorder';
  static const albumsMovePosts = '/v1/albums/move-posts';
  static String albumReorderPosts(String id) => '${album(id)}/reorder-posts';
  static String photographerAlbums(String id) => '${photographer(id)}/albums';
  static const awards = '/v1/awards';
  static String award(String id) => '/v1/awards/${Uri.encodeComponent(id)}';
  static const myAwards = '/v1/me/awards';
  static String photographerAwards(String id) => '${photographer(id)}/awards';
  static const badges = '/v1/badges';
  static String userBadges(String id) => '${user(id)}/badges';
  static const myBadgeProgress = '/v1/me/badge-progress';
  static const hotSpots = '/v1/spots/hot';
  static const spotDirectory = '/v1/spots/directory';
  static String spot(String id) => '/v1/spots/${Uri.encodeComponent(id)}';
  static String spotPosts(String id) => '${spot(id)}/posts';
  static const exploreCatalog = '/v1/discovery/explore';
  static const photographerSummaries = '/v1/discovery/photographers';
  static const freeThisWeek = '/v1/discovery/free-this-week';
  static const candidates = '/v1/discovery/candidates';

  // ── money (#53) ──
  static String payment(String id) => '/v1/payments/${Uri.encodeComponent(id)}';
  static String paymentInstructions(String id) => '${payment(id)}/instructions';
  static String paymentFakeConfirm(String id) => '${payment(id)}/fake-confirm';
  static const myPayments = '/v1/me/payments';
  static const myPaymentTotals = '/v1/me/payments/totals';
  static const pendingRefund = '/v1/refunds/pending';
  static String refund(String id) => '/v1/refunds/${Uri.encodeComponent(id)}';
  static String refundAccountLookup(String id) => '${refund(id)}/account-lookup';
  static String refundAccount(String id) => '${refund(id)}/account';
  static const myEarnings = '/v1/me/earnings';
  static const myEarningItems = '/v1/me/earnings/items';
  static const myPayoutAccount = '/v1/me/payout-account';
  static const payoutNameLookup = '/v1/me/payout-account/name-lookup';
  static const payoutOtp = '/v1/me/payout-account/otp';
  static const myVerification = '/v1/me/verification';
  static String verification(String step) => '/v1/me/verification/$step';
  static String taxCode(String code) => '/v1/tax-codes/${Uri.encodeComponent(code)}';

  // ── chat and notifications (#58) ──
  static const chats = '/v1/chats';
  static const chatInquiries = '/v1/chats/inquiries';
  static String chat(String id) => '/v1/chats/${Uri.encodeComponent(id)}';
  static String chatMessages(String id) => '${chat(id)}/messages';
  static String chatPins(String id) => '${chat(id)}/pins';
  static String chatRead(String id) => '${chat(id)}/read';
  static const notifications = '/v1/notifications';
  static const unreadNotificationCount = '/v1/notifications/unread-count';
  static const notificationsRead = '/v1/notifications/read';
  static const notificationsReadAll = '/v1/notifications/read-all';
  static const notificationTargetExists = '/v1/notifications/target-exists';
  static const notificationPrefs = '/v1/me/notification-prefs';
  static String chatMessageAnswer(String chatId, String messageId) =>
      '${chatMessages(chatId)}/${Uri.encodeComponent(messageId)}/answer';

  // ── booking cluster (#54) ──
  static const bookings = '/v1/bookings';
  static String booking(String id) =>
      '/v1/bookings/${Uri.encodeComponent(id)}';
  static String bookingContact(String id) => '${booking(id)}/contact';
  static String bookingEvents(String id) => '${booking(id)}/events';
  static String bookingMilestones(String id) => '${booking(id)}/milestones';
  static String bookingTransitions(String id) => '${booking(id)}/transitions';
  static String bookingShootAnswer(String id) => '${booking(id)}/shoot-answer';
  static String bookingRescheduleProposals(String id) =>
      '${booking(id)}/reschedule-proposals';
  static String bookingAssign(String id) => '${booking(id)}/assign';
  static String bookingChangeRequest(String id) =>
      '${booking(id)}/change-request';
  static String bookingChangeRequestDecline(String id) =>
      '${bookingChangeRequest(id)}/decline';
  static String bookingAssignmentReturn(String id) =>
      '${booking(id)}/assignment/return';
  static String bookingPayments(String id) => '${booking(id)}/payments';
  static String bookingPaymentsCheck(String id) =>
      '${bookingPayments(id)}/check';
  static String bookingPass(String id) => '${booking(id)}/pass';
  static String registrationPass(String eventId, String regId) =>
      '/v1/events/${Uri.encodeComponent(eventId)}/registrations/'
      '${Uri.encodeComponent(regId)}/pass';
  static const passScan = '/v1/passes/scan';
  static const addons = '/v1/addons';
  static String addon(String id) => '/v1/addons/${Uri.encodeComponent(id)}';
  static String providerAddons(String id) => '${photographer(id)}/addons';
  static const priceRules = '/v1/price-rules';
  static String priceRule(String id) =>
      '/v1/price-rules/${Uri.encodeComponent(id)}';
  static String priceRuleSplit(String id) => '${priceRule(id)}/split';
  static String priceRuleException(String id, String day) =>
      '${priceRule(id)}/exceptions/${Uri.encodeComponent(day)}';
  static String providerPriceRules(String id) =>
      '${photographer(id)}/price-rules';
  static String availability(String id) => '${photographer(id)}/availability';
}

/// Every (method, contract path) the app calls; test/data/http/openapi_drift_test.dart
/// checks each against openapi.yaml.
const apiOperations = <(String, String)>[
  ('PUT', '/v1/me'),
  ('GET', '/v1/users/{userId}'),
  ('PATCH', '/v1/users/{userId}'),
  ('PUT', '/v1/users/{userId}/role'),
  ('GET', '/v1/users/{userId}/contact'),
  ('PUT', '/v1/users/{userId}/contact'),
  ('GET', '/v1/photographers/{photographerId}/contact-channels'),
  ('GET', '/v1/photographers/{photographerId}/contact-numbers'),
  ('GET', '/v1/photographers/{photographerId}/service-area'),
  ('PUT', '/v1/photographers/{photographerId}/contact-setup'),
  ('POST', '/v1/contact-links'),
  ('PUT', '/v1/me/devices/{installationId}'),
  ('DELETE', '/v1/me/devices/{installationId}'),
  ('GET', '/v1/events'),
  ('POST', '/v1/files'),
  ('POST', '/v1/files/{fileId}/complete'),
  ('GET', '/v1/files/{fileId}'),
  ('DELETE', '/v1/files/{fileId}'),
  ('GET', '/v1/me/account'),
  ('GET', '/v1/me/account/blockers'),
  ('POST', '/v1/me/account/deletion'),
  ('POST', '/v1/me/account/restore'),
  ('POST', '/v1/me/data-exports'),
  ('GET', '/v1/me/data-exports/latest'),
  ('GET', '/v1/me/data-exports/{exportId}/download'),
  ('GET', '/v1/me/blocks/index'),
  ('GET', '/v1/me/blocks'),
  ('PUT', '/v1/me/blocks/{userId}'),
  ('DELETE', '/v1/me/blocks/{userId}'),
  ('POST', '/v1/reports'),
  ('GET', '/v1/photographers/{photographerId}'),
  ('PUT', '/v1/me/photographer/intro'),
  ('GET', '/v1/photographers/{photographerId}/skills'),
  ('PUT', '/v1/me/photographer/skills'),
  ('GET', '/v1/photographers/{photographerId}/services'),
  ('POST', '/v1/me/photographer/services'),
  ('PATCH', '/v1/me/photographer/services/{serviceId}'),
  ('PUT', '/v1/me/photographer/services/order'),
  ('PUT', '/v1/me/provider-type'),
  ('PUT', '/v1/me/studio-address'),
  ('GET', '/v1/me/studio-address'),
  ('PUT', '/v1/me/discovery-visibility'),
  ('PUT', '/v1/photographers/{photographerId}/follow'),
  ('DELETE', '/v1/photographers/{photographerId}/follow'),
  ('GET', '/v1/photographers/{photographerId}/follow'),
  ('GET', '/v1/me/following'),
  ('GET', '/v1/me/following/ids'),
  ('GET', '/v1/photographers/{photographerId}/followers'),
  ('PUT', '/v1/me/saved-photographers/{photographerId}'),
  ('DELETE', '/v1/me/saved-photographers/{photographerId}'),
  ('GET', '/v1/me/saved-photographers/{photographerId}'),
  ('GET', '/v1/me/saved-photographers'),
  ('GET', '/v1/me/social-counts'),
  ('GET', '/v1/posts'),
  ('POST', '/v1/posts'),
  ('GET', '/v1/posts/{postId}'),
  ('PUT', '/v1/posts/{postId}/like'),
  ('DELETE', '/v1/posts/{postId}/like'),
  ('PUT', '/v1/posts/{postId}/save'),
  ('DELETE', '/v1/posts/{postId}/save'),
  ('GET', '/v1/photographers/{photographerId}/posts'),
  ('GET', '/v1/users/{userId}/posts'),
  ('GET', '/v1/users/{userId}/posts/count'),
  ('GET', '/v1/albums/{albumId}/posts'),
  ('GET', '/v1/me/engagement'),
  ('GET', '/v1/me/saved-posts'),
  ('POST', '/v1/albums'),
  ('GET', '/v1/albums/{albumId}'),
  ('PATCH', '/v1/albums/{albumId}'),
  ('DELETE', '/v1/albums/{albumId}'),
  ('POST', '/v1/albums/reorder'),
  ('POST', '/v1/albums/move-posts'),
  ('POST', '/v1/albums/{albumId}/reorder-posts'),
  ('GET', '/v1/photographers/{photographerId}/albums'),
  ('POST', '/v1/awards'),
  ('GET', '/v1/awards/{awardId}'),
  ('PATCH', '/v1/awards/{awardId}'),
  ('DELETE', '/v1/awards/{awardId}'),
  ('GET', '/v1/me/awards'),
  ('GET', '/v1/photographers/{photographerId}/awards'),
  ('GET', '/v1/badges'),
  ('GET', '/v1/users/{userId}/badges'),
  ('GET', '/v1/me/badge-progress'),
  ('GET', '/v1/spots/hot'),
  ('GET', '/v1/spots/directory'),
  ('GET', '/v1/spots/{spotId}'),
  ('GET', '/v1/spots/{spotId}/posts'),
  ('GET', '/v1/discovery/explore'),
  ('GET', '/v1/discovery/photographers'),
  ('GET', '/v1/discovery/free-this-week'),
  ('GET', '/v1/discovery/candidates'),
  // #58 chat and notifications.
  ('GET', '/v1/chats'),
  ('POST', '/v1/chats/inquiries'),
  ('GET', '/v1/chats/{chatId}'),
  ('GET', '/v1/chats/{chatId}/messages'),
  ('POST', '/v1/chats/{chatId}/messages'),
  ('GET', '/v1/chats/{chatId}/pins'),
  ('PUT', '/v1/chats/{chatId}/read'),
  ('POST', '/v1/bookings/{bookingId}/reschedule-proposals'),
  ('POST', '/v1/chats/{chatId}/messages/{messageId}/answer'),
  ('GET', '/v1/notifications'),
  ('GET', '/v1/notifications/unread-count'),
  ('POST', '/v1/notifications/read'),
  ('POST', '/v1/notifications/read-all'),
  ('GET', '/v1/notifications/target-exists'),
  ('GET', '/v1/me/notification-prefs'),
  ('PUT', '/v1/me/notification-prefs'),
  // #54 booking cluster: bookings, payments, add-ons, price rules,
  // availability and passes.
  ('GET', '/v1/bookings'),
  ('POST', '/v1/bookings'),
  ('GET', '/v1/bookings/{bookingId}'),
  ('GET', '/v1/bookings/{bookingId}/contact'),
  ('GET', '/v1/bookings/{bookingId}/events'),
  ('GET', '/v1/bookings/{bookingId}/milestones'),
  ('POST', '/v1/bookings/{bookingId}/transitions'),
  ('POST', '/v1/bookings/{bookingId}/shoot-answer'),
  ('POST', '/v1/bookings/{bookingId}/assign'),
  ('POST', '/v1/bookings/{bookingId}/change-request'),
  ('POST', '/v1/bookings/{bookingId}/change-request/decline'),
  ('POST', '/v1/bookings/{bookingId}/assignment/return'),
  ('POST', '/v1/bookings/{bookingId}/payments'),
  ('POST', '/v1/bookings/{bookingId}/payments/check'),
  ('POST', '/v1/payments/{paymentId}/fake-confirm'),
  ('GET', '/v1/bookings/{bookingId}/pass'),
  ('GET', '/v1/events/{eventId}/registrations/{registrationId}/pass'),
  ('POST', '/v1/passes/scan'),
  ('GET', '/v1/addons'),
  ('POST', '/v1/addons'),
  ('DELETE', '/v1/addons/{addonId}'),
  ('GET', '/v1/photographers/{photographerId}/addons'),
  ('GET', '/v1/photographers/{photographerId}/price-rules'),
  ('POST', '/v1/price-rules'),
  ('DELETE', '/v1/price-rules/{ruleId}'),
  ('PUT', '/v1/price-rules/{ruleId}/exceptions/{day}'),
  ('POST', '/v1/price-rules/{ruleId}/split'),
  ('GET', '/v1/photographers/{photographerId}/availability'),
  ('PUT', '/v1/photographers/{photographerId}/availability'),
];

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

String _name(String raw) => raw.length > 80 ? raw.substring(0, 80) : raw;

/// Same fallback name as FirestoreUserRepository.ensureProfile.
Map<String, Object?> ensureProfileBody(AuthUser user) {
  final given = user.displayName?.trim() ?? '';
  final name = given.isNotEmpty
      ? given
      : (user.email?.split('@').first ?? 'Người dùng');
  return {
    'displayName': _name(name.isEmpty ? 'Người dùng' : name),
    if (user.photoUrl != null) 'avatarUrl': user.photoUrl,
  };
}

Map<String, Object?> updateUserBody(String displayName) => {
  'displayName': _name(displayName),
};

Map<String, Object?> setRoleBody(UserRole role) => {'role': role.name};

UserProfile profileFromJson(Object? json) {
  final m = _map(json);
  if (m['id'] is! String || m['displayName'] is! String) _malformed();
  try {
    return UserProfile.fromJson({
      'uid': m['id'],
      'displayName': m['displayName'],
      'role': m['role'],
      'avatarUrl': m['avatarUrl'],
    });
  } on Object {
    _malformed();
  }
}

UserContact userContactFromJson(Object? json) {
  final m = _map(json);
  final phone = m['phone'];
  if (phone is! String) _malformed();
  return UserContact(
    phone: phone,
    phoneVerified: m['phoneVerified'] == true,
    allowZalo: m['allowZalo'] != false,
    allowWhatsApp: m['allowWhatsApp'] == true,
  );
}

Map<String, Object?> saveContactBody({
  required String phone,
  required bool allowZalo,
  required bool allowWhatsApp,
}) => {'phone': phone, 'allowZalo': allowZalo, 'allowWhatsApp': allowWhatsApp};

ContactChannels channelsFromJson(Object? json) =>
    ContactChannels.fromMap(_map(json)) ?? _malformed();

ContactNumbers numbersFromJson(Object? json) =>
    ContactNumbers.fromMap(_map(json)) ?? _malformed();

ServiceArea areaFromJson(Object? json) =>
    ServiceArea.fromMap(_map(json)) ?? _malformed();

Map<String, Object?> contactSetupBody({
  required ServiceArea area,
  required ContactChannels channels,
  required ContactNumbers numbers,
}) => {
  'area': area.toMap(),
  'channels': channels.toMap(),
  'numbers': numbers.toMap(),
};

Map<String, Object?> registerDeviceBody({
  required String token,
  required String platform,
  String provider = 'fcm',
}) => {'token': token, 'provider': provider, 'platform': platform};

// ── booking cluster (#54): schemas Booking, Addon, StudioRelation and
// Organizer of booking-be api/schemas/booking.yaml. Instants are ISO-8601 UTC,
// money integer VND, enums string codes. Required fields are strict (a
// missing or mistyped one is `malformed`); optional ones may be absent or null.

/// Typed reader over one JSON object; every failure is [ApiException.malformed].
class _Json {
  _Json(Object? json) : m = _map(json);

  final Map<String, dynamic> m;

  String str(String k) => m[k] is String ? m[k] as String : _malformed();
  String? optStr(String k) => m[k] == null ? null : str(k);

  int integer(String k) => _int(m[k]) ?? _malformed();
  int? optInt(String k) => m[k] == null ? null : integer(k);

  bool boolean(String k) => m[k] is bool ? m[k] as bool : _malformed();
  bool? optBool(String k) => m[k] == null ? null : boolean(k);

  DateTime time(String k) => _instant(m[k]);
  DateTime? optTime(String k) => m[k] == null ? null : time(k);

  _Json obj(String k) => _Json(m[k]);
  _Json? optObj(String k) => m[k] == null ? null : obj(k);

  List<Object?> list(String k) => m[k] is List ? m[k] as List : _malformed();
  List<Object?>? optList(String k) => m[k] == null ? null : list(k);

  List<String> strings(String k) => [
    for (final v in list(k)) v is String ? v : _malformed(),
  ];
}

/// A whole JSON number; `5.0` counts, `5.5` and strings do not.
int? _int(Object? v) {
  if (v is int) return v;
  if (v is double && v.isFinite && v == v.roundToDouble()) return v.toInt();
  return null;
}

/// An ISO-8601 UTC instant (`…Z`); a date that does not exist is malformed.
DateTime _instant(Object? v) {
  if (v is! String || !v.endsWith('Z') || v.length < 11) _malformed();
  final t = DateTime.tryParse(v);
  if (t == null || t.toIso8601String().substring(0, 10) != v.substring(0, 10)) {
    _malformed();
  }
  return t.toUtc();
}

String _iso(DateTime t) => t.toUtc().toIso8601String();

String? _isoN(DateTime? t) => t == null ? null : _iso(t);

R? _opt<R>(_Json? j, R Function(_Json) f) => j == null ? null : f(j);

T _enumOf<T>(String code, T? Function(String) parse) =>
    parse(code) ?? _malformed();

BookingStatus _statusOf(String code) =>
    _enumOf(code, bookingStatusFromCode);

String _statusCode(BookingStatus s) =>
    s == BookingStatus.revisionRequested ? 'revision_requested' : s.name;

EscrowStatus? _escrowOf(String code) => switch (code) {
  'held' => EscrowStatus.held,
  'released' => EscrowStatus.released,
  'disputed' => EscrowStatus.disputed,
  'refunded' => EscrowStatus.refunded,
  'partially_refunded' => EscrowStatus.partiallyRefunded,
  _ => null,
};

String _escrowCode(EscrowStatus s) =>
    s == EscrowStatus.partiallyRefunded ? 'partially_refunded' : s.name;

BookingPlace _placeFromJson(_Json j) {
  final point = j.optObj('point');
  if (point == null) return BookingPlace(name: j.str('name'));
  final lat = point.m['lat'];
  final lng = point.m['lng'];
  if (lat is! num || lng is! num) _malformed();
  return BookingPlace(
    name: j.str('name'),
    lat: lat.toDouble(),
    lng: lng.toDouble(),
  );
}

Map<String, Object?> _placeToJson(BookingPlace p) => {
  'name': p.name,
  if (p.lat != null && p.lng != null) 'point': {'lat': p.lat, 'lng': p.lng},
};

BookingAddonLine _addonLineFromJson(Object? json) {
  final j = _Json(json);
  return BookingAddonLine(
    addonId: j.str('addonId'),
    kind: _enumOf(j.str('kind'), AddonKind.fromCode),
    name: j.str('name'),
    unit: _enumOf(j.str('unit'), AddonUnit.fromCode),
    unitPrice: j.integer('unitPrice'),
    qty: j.integer('qty'),
    amount: j.integer('amount'),
  );
}

Map<String, Object?> _addonLineToJson(BookingAddonLine l) => {
  'addonId': l.addonId,
  'kind': l.kind.name,
  'name': l.name,
  'unit': l.unit.code,
  'unitPrice': l.unitPrice,
  'qty': l.qty,
  'amount': l.amount,
};

BookingCancel _cancelFromJson(_Json j) {
  final percent = j.m['refundPercent'];
  if (percent is! num) _malformed();
  return BookingCancel(
    by: j.str('by'),
    reason: j.optStr('reason'),
    at: j.time('at'),
    refundPercent: percent.round(),
  );
}

DeliveryCancel _deliveryCancelFromJson(_Json j) => DeliveryCancel(
  at: j.time('at'),
  dueAt: j.time('dueAt'),
  refundedAmount: j.integer('refundedAmount'),
);

EntryLine _entryLineFromJson(Object? json) {
  final j = _Json(json);
  return EntryLine(
    ticketTypeId: j.str('ticketTypeId'),
    name: j.optStr('name') ?? '',
    price: j.integer('price'),
    qty: j.integer('qty'),
  );
}

BookingEntry _entryFromJson(_Json j) {
  final waived = j.obj('waived');
  return BookingEntry(
    eventId: j.str('eventId'),
    visitDay: j.str('visitDay'),
    registrationId: j.optStr('registrationId'),
    items: [for (final i in j.list('items')) _entryLineFromJson(i)],
    providerTicket: j.boolean('providerTicket'),
    waivedProvider: waived.boolean('provider'),
    waivedGuests: waived.boolean('guests'),
    waivedGuestCount: j.optInt('waivedGuests') ?? 0,
    amount: j.integer('amount'),
  );
}

Map<String, Object?> _entryToJson(BookingEntry e) => {
  'eventId': e.eventId,
  'visitDay': e.visitDay,
  'items': [
    for (final i in e.items)
      {
        'ticketTypeId': i.ticketTypeId,
        'name': i.name,
        'price': i.price,
        'qty': i.qty,
      },
  ],
  'providerTicket': e.providerTicket,
  'waived': {'provider': e.waivedProvider, 'guests': e.waivedGuests},
  'waivedGuests': e.waivedGuestCount,
  'amount': e.amount,
  'registrationId': ?e.registrationId,
};

BookingCheckout _checkoutFromJson(_Json j) => BookingCheckout(
  paymentId: j.str('paymentId'),
  method: _enumOf(j.str('method'), PayMethod.fromCode),
  amount: j.integer('amount'),
  expiresAt: j.time('expiresAt'),
  transferCode: j.str('transferCode'),
  attempt: j.integer('attempt'),
  qrPayload: j.optStr('qrPayload'),
  bankName: j.optStr('bankName'),
  accountMasked: j.optStr('accountMasked'),
  payUrl: j.optStr('payUrl'),
  bankAppsUrl: j.optStr('bankAppsUrl'),
);

/// The checkout of a payment (`createPayment`'s `checkout`).
BookingCheckout checkoutFromJson(Object? json) =>
    _checkoutFromJson(_Json(json));

Map<String, Object?> _checkoutToJson(BookingCheckout c) => {
  'paymentId': c.paymentId,
  'method': c.method.code,
  'amount': c.amount,
  'expiresAt': _iso(c.expiresAt),
  'transferCode': c.transferCode,
  'attempt': c.attempt,
  'qrPayload': ?c.qrPayload,
  'bankName': ?c.bankName,
  'accountMasked': ?c.accountMasked,
  'payUrl': ?c.payUrl,
  'bankAppsUrl': ?c.bankAppsUrl,
};

StudioAssignment _assignmentFromJson(Object? json) {
  final j = _Json(json);
  final kind = j.str('assigneeKind');
  if (kind != 'member' && kind != 'collaborator') _malformed();
  return StudioAssignment(
    assigneeId: j.str('assigneeId'),
    assigneeKind: kind,
    at: j.time('at'),
    by: j.str('by'),
    reason: j.optStr('reason'),
    late: j.boolean('late'),
    offerExpiresAt: j.optTime('offerExpiresAt'),
    acceptedAt: j.optTime('acceptedAt'),
    declinedAt: j.optTime('declinedAt'),
  );
}

Map<String, Object?> _assignmentToJson(StudioAssignment a) => {
  'assigneeId': a.assigneeId,
  'assigneeKind': a.assigneeKind,
  'at': _iso(a.at),
  'by': a.by,
  'reason': ?a.reason,
  'late': a.late,
  'offerExpiresAt': ?_isoN(a.offerExpiresAt),
  'acceptedAt': ?_isoN(a.acceptedAt),
  'declinedAt': ?_isoN(a.declinedAt),
};

StudioChangeRequest _changeRequestFromJson(_Json j) => StudioChangeRequest(
  at: j.time('at'),
  note: j.optStr('note'),
  respondBy: j.time('respondBy'),
  status: _enumOf(
    j.str('status'),
    (c) => ChangeRequestStatus.values.where((s) => s.name == c).firstOrNull,
  ),
  declineReason: j.optStr('declineReason'),
  answeredAt: j.optTime('answeredAt'),
);

Map<String, Object?> _changeRequestToJson(StudioChangeRequest c) => {
  'at': _iso(c.at),
  'note': ?c.note,
  'respondBy': _iso(c.respondBy),
  'status': c.status.name,
  'declineReason': ?c.declineReason,
  'answeredAt': ?_isoN(c.answeredAt),
};

/// The start of a booking as an instant (`day` and `start` are Vietnam wall
/// clock); a day or time that does not exist is malformed.
DateTime _startInstant(String day, String start) {
  final d = parseDayKey(day);
  final t = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(start);
  if (d == null || t == null) _malformed();
  return fromVnWallClock(
    DateTime.utc(d.year, d.month, d.day, int.parse(t[1]!), int.parse(t[2]!)),
  );
}

/// The studio part of a booking: null unless `isStudio` is true. `day` and
/// `start` of the same object give the deadline when it is not sent.
StudioBookingInfo? studioBookingFromJson(Object? json) {
  final j = _Json(json);
  if (j.optBool('isStudio') != true) return null;
  final kind = j.optStr('assigneeKind');
  if (kind != null && kind != 'member' && kind != 'collaborator') _malformed();
  final status = switch (j.optStr('assignStatus')) {
    null || 'unassigned' => StudioAssignStatus.unassigned,
    'assigned' => StudioAssignStatus.assigned,
    _ => _malformed(),
  };
  final fault = j.optObj('studioFault');
  final returned = j.optObj('assignmentReturned');
  return StudioBookingInfo(
    assigneeId: j.optStr('assigneeId'),
    assigneeKind: kind,
    assigneeAccepted: j.optBool('assigneeAccepted') ?? false,
    assignStatus: status,
    // Optional in the contract (not every studio booking carries it): without
    // one the deadline is the booking's start, the latest it can be, as in
    // the Firestore mapper.
    assignDeadline:
        j.optTime('assignDeadline') ?? _startInstant(j.str('day'), j.str('start')),
    assignOverdue: j.optBool('assignOverdue') ?? false,
    assignedAt: j.optTime('assignedAt'),
    assignments: [
      for (final a in j.optList('assignments') ?? const <Object?>[])
        _assignmentFromJson(a),
    ],
    changeRequest: _opt(j.optObj('changeRequest'), _changeRequestFromJson),
    studioFault: fault == null
        ? null
        : StudioFault(
            kind: _enumOf(fault.str('kind'), StudioFaultKind.fromCode),
            at: fault.time('at'),
          ),
    returnedAt: returned?.time('at'),
    returnReason: returned?.optStr('reason'),
  );
}

/// A booking as the API returns it for one viewer. `deposit` and `remaining`
/// may be absent (the money fields follow the viewer): `deposit` reads 0 and
/// `remaining` the total minus the deposit, as the Firestore mapper does.
Booking bookingFromJson(Object? json) {
  final j = _Json(json);
  final s = j.obj('serviceSnapshot');
  final snapshot = BookingServiceSnapshot(
    name: s.str('name'),
    price: s.integer('price'),
    durationMinutes: s.integer('durationMinutes'),
    priceKind: switch (s.optStr('priceKind')) {
      null || 'base' => PriceKind.base,
      'rule' => PriceKind.rule,
      _ => _malformed(),
    },
    ruleName: s.optStr('ruleName'),
  );
  final addons = [
    for (final l in j.optList('addons') ?? const <Object?>[])
      _addonLineFromJson(l),
  ];
  final deposit = j.optInt('deposit') ?? 0;
  final total = addons.fold(snapshot.price, (t, l) => t + l.amount);
  final escrow = j.optStr('escrowStatus');
  return Booking(
    id: j.str('id'),
    customerId: j.str('customerId'),
    photographerId: j.str('photographerId'),
    serviceId: j.str('serviceId'),
    serviceSnapshot: snapshot,
    day: j.str('day'),
    start: j.str('start'),
    end: j.str('end'),
    place: _placeFromJson(j.obj('place')),
    note: j.optStr('note'),
    addons: addons,
    pickup: _opt(j.optObj('pickup'), _placeFromJson),
    status: _statusOf(j.str('status')),
    deposit: deposit,
    remaining: j.optInt('remaining') ?? total - deposit,
    // An open string in the contract: an unknown state reads as null.
    escrowStatus: escrow == null ? null : _escrowOf(escrow),
    depositRefunded: j.optInt('depositRefunded'),
    depositPaidAt: j.optTime('depositPaidAt'),
    depositRefundedAt: j.optTime('depositRefundedAt'),
    refundAccountNeeded: j.optBool('refundAccountNeeded') ?? false,
    acceptDeadline: j.optTime('acceptDeadline'),
    cancel: _opt(j.optObj('cancel'), _cancelFromJson),
    completedAt: j.optTime('completedAt'),
    reviewedAt: j.optTime('reviewedAt'),
    disputeId: j.optStr('disputeId'),
    chatId: j.optStr('chatId'),
    source: j.optStr('source'),
    spotId: j.optStr('spotId'),
    spotScheduleId: j.optStr('spotScheduleId'),
    slotOfferId: j.optStr('slotOfferId'),
    entry: _opt(j.optObj('entry'), _entryFromJson),
    groupId: j.optStr('groupId'),
    passCode4: j.optStr('passCode4'),
    checkedInAt: j.optTime('checkedInAt'),
    shootQuestionAt: j.optTime('shootQuestionAt'),
    shootQuestionUntil: j.optTime('shootQuestionUntil'),
    shootDeniedAt: j.optTime('shootDeniedAt'),
    checkout: _opt(j.optObj('checkout'), _checkoutFromJson),
    payableUntil: j.optTime('payableUntil'),
    revisionsIncluded: j.optInt('revisionsIncluded') ?? 1,
    deliveryDays: j.optInt('deliveryDays') ?? 7,
    deliveryCancel: _opt(j.optObj('deliveryCancel'), _deliveryCancelFromJson),
    revisionsUsed: j.optInt('revisionsUsed') ?? 0,
    revisionsGranted: j.optInt('revisionsGranted') ?? 0,
    deliveryRound: j.optInt('deliveryRound') ?? 0,
    shotAt: j.optTime('shotAt'),
    deliveredAt: j.optTime('deliveredAt'),
    approvedAt: j.optTime('approvedAt'),
    checkUntil: j.optTime('checkUntil'),
    autoApproveAt: j.optTime('autoApproveAt'),
    autoApproveNoticeAt: j.optTime('autoApproveNoticeAt'),
    samplesPurged: j.optBool('samplesPurged') ?? false,
    jobId: j.optStr('jobId'),
    quoteId: j.optStr('quoteId'),
    studio: studioBookingFromJson(json),
    version: j.integer('version'),
    createdAt: j.time('createdAt'),
    updatedAt: j.time('updatedAt'),
  );
}

/// The wire form of [b]: the schema's fields only (the model's
/// `depositProvider` and `samplesPurgeAfter` are Firestore-only), nulls left out.
Map<String, Object?> bookingToJson(Booking b) {
  final s = b.studio;
  return {
    'id': b.id,
    'customerId': b.customerId,
    'photographerId': b.photographerId,
    'serviceId': b.serviceId,
    'serviceSnapshot': {
      'name': b.serviceSnapshot.name,
      'price': b.serviceSnapshot.price,
      'priceKind': b.serviceSnapshot.priceKind.name,
      'ruleName': ?b.serviceSnapshot.ruleName,
      'durationMinutes': b.serviceSnapshot.durationMinutes,
    },
    'day': b.day,
    'start': b.start,
    'end': b.end,
    'place': _placeToJson(b.place),
    'note': ?b.note,
    'addons': [for (final l in b.addons) _addonLineToJson(l)],
    if (b.pickup case final v?) 'pickup': _placeToJson(v),
    'status': _statusCode(b.status),
    'deposit': b.deposit,
    'remaining': b.remaining,
    if (b.escrowStatus case final v?) 'escrowStatus': _escrowCode(v),
    'depositRefunded': ?b.depositRefunded,
    'depositPaidAt': ?_isoN(b.depositPaidAt),
    'depositRefundedAt': ?_isoN(b.depositRefundedAt),
    'refundAccountNeeded': b.refundAccountNeeded,
    'acceptDeadline': ?_isoN(b.acceptDeadline),
    if (b.cancel case final c?)
      'cancel': {
        'by': c.by,
        'reason': ?c.reason,
        'at': _iso(c.at),
        'refundPercent': c.refundPercent,
      },
    'completedAt': ?_isoN(b.completedAt),
    'reviewedAt': ?_isoN(b.reviewedAt),
    'disputeId': ?b.disputeId,
    'chatId': ?b.chatId,
    'source': ?b.source,
    'spotId': ?b.spotId,
    'spotScheduleId': ?b.spotScheduleId,
    'slotOfferId': ?b.slotOfferId,
    if (b.entry case final v?) 'entry': _entryToJson(v),
    'groupId': ?b.groupId,
    'passCode4': ?b.passCode4,
    'checkedInAt': ?_isoN(b.checkedInAt),
    'shootQuestionAt': ?_isoN(b.shootQuestionAt),
    'shootQuestionUntil': ?_isoN(b.shootQuestionUntil),
    'shootDeniedAt': ?_isoN(b.shootDeniedAt),
    if (b.checkout case final v?) 'checkout': _checkoutToJson(v),
    'payableUntil': ?_isoN(b.payableUntil),
    'revisionsIncluded': b.revisionsIncluded,
    'deliveryDays': b.deliveryDays,
    if (b.deliveryCancel case final d?)
      'deliveryCancel': {
        'at': _iso(d.at),
        'dueAt': _iso(d.dueAt),
        'refundedAmount': d.refundedAmount,
      },
    'revisionsUsed': b.revisionsUsed,
    'revisionsGranted': b.revisionsGranted,
    'deliveryRound': b.deliveryRound,
    'shotAt': ?_isoN(b.shotAt),
    'deliveredAt': ?_isoN(b.deliveredAt),
    'approvedAt': ?_isoN(b.approvedAt),
    'checkUntil': ?_isoN(b.checkUntil),
    'autoApproveAt': ?_isoN(b.autoApproveAt),
    'autoApproveNoticeAt': ?_isoN(b.autoApproveNoticeAt),
    'samplesPurged': b.samplesPurged,
    'jobId': ?b.jobId,
    'quoteId': ?b.quoteId,
    if (s != null) ...{
      'isStudio': true,
      'assigneeId': ?s.assigneeId,
      'assigneeKind': ?s.assigneeKind,
      'assigneeAccepted': s.assigneeAccepted,
      'assignStatus': s.assignStatus.name,
      'assignDeadline': _iso(s.assignDeadline),
      'assignOverdue': s.assignOverdue,
      'assignedAt': ?_isoN(s.assignedAt),
      'assignments': [for (final a in s.assignments) _assignmentToJson(a)],
      if (s.changeRequest case final v?) 'changeRequest': _changeRequestToJson(v),
      if (s.studioFault case final f?)
        'studioFault': {'kind': f.kind.code, 'at': _iso(f.at)},
      if (s.returnedAt case final at?)
        'assignmentReturned': {'at': _iso(at), 'reason': ?s.returnReason},
    },
    'version': b.version,
    'createdAt': _iso(b.createdAt),
    'updatedAt': _iso(b.updatedAt),
  };
}

ServiceAddon addonFromJson(Object? json) {
  final j = _Json(json);
  return ServiceAddon(
    id: j.str('id'),
    providerId: j.str('providerId'),
    kind: _enumOf(j.str('kind'), AddonKind.fromCode),
    name: j.str('name'),
    description: j.optStr('description'),
    price: j.integer('price'),
    unit: _enumOf(j.str('unit'), AddonUnit.fromCode),
    maxQty: j.integer('maxQty'),
    serviceIds: j.strings('serviceIds'),
    active: j.boolean('active'),
    createdAt: j.time('createdAt'),
    updatedAt: j.time('updatedAt'),
  );
}

StudioRelation studioRelationFromJson(Object? json) {
  final j = _Json(json);
  return StudioRelation(
    id: j.str('id'),
    studioId: j.str('studioId'),
    memberId: j.str('memberId'),
    status: _enumOf(j.str('status'), RelationStatus.fromCode),
    initiatedBy: switch (j.str('initiatedBy')) {
      'studio' => RelationInitiator.studio,
      'member' => RelationInitiator.member,
      _ => _malformed(),
    },
    createdAt: j.time('createdAt'),
    expiresAt: j.time('expiresAt'),
    joinedAt: j.optTime('joinedAt'),
    studioName: j.str('studioName'),
    studioAvatarUrl: j.optStr('studioAvatarUrl'),
    memberName: j.str('memberName'),
    memberAvatarUrl: j.optStr('memberAvatarUrl'),
  );
}

/// The private Organizer (the owner's own record, with `phoneVerified`);
/// `canSell` is derived by the model, not read.
Organizer organizerFromJson(Object? json) {
  final j = _Json(json);
  return Organizer(
    id: j.str('id'),
    name: j.str('name'),
    bio: j.str('bio'),
    avatarUrl: j.optStr('avatarUrl'),
    status: switch (j.str('status')) {
      'active' => OrganizerStatus.active,
      'suspended' => OrganizerStatus.suspended,
      _ => _malformed(),
    },
    phoneVerified: j.boolean('phoneVerified'),
    businessVerified: j.boolean('businessVerified'),
    payoutAccountOk: j.boolean('payoutAccountOk'),
    managedSpotIds: j.strings('managedSpotIds'),
    createdAt: j.time('createdAt'),
    updatedAt: j.time('updatedAt'),
  );
}

// ── booking cluster, part 2 (#54 Task 19): the private contact, the timeline,
// milestones, price rules, availability, passes and scans, and the request
// bodies of the HTTP repositories.

/// The customer's contact of a booking (`getBookingContact`). The API never
/// sends a redacted one (it answers `not_found`/`contact_locked`).
BookingContactSnapshot bookingContactFromJson(Object? json) {
  final j = _Json(json);
  return BookingContactSnapshot(
    name: j.str('name'),
    phone: j.str('phone'),
    allowZalo: j.boolean('allowZalo'),
    allowWhatsApp: j.boolean('allowWhatsApp'),
  );
}

/// One entry of a booking's timeline; the booking id is the one asked for.
BookingEventRecord bookingEventFromJson(Object? json, String bookingId) {
  final j = _Json(json);
  return BookingEventRecord(
    id: j.str('id'),
    bookingId: bookingId,
    status: _statusOf(j.str('status')),
    at: j.time('at'),
    actorId: j.optStr('actorId'),
  );
}

/// The `{items}` of `listBookingMilestones` as the read model: null before the
/// payment (no rows), otherwise both the shoot and the delivery milestone. A
/// milestone `status` is an open string.
BookingMilestones? bookingMilestonesFromJson(Object? json) {
  final items = _Json(json).list('items');
  if (items.isEmpty) return null;
  ({int amount, String status})? shoot;
  ({int amount, String status})? delivery;
  for (final item in items) {
    final m = _Json(item);
    final line = (amount: m.integer('amount'), status: m.str('status'));
    switch (m.str('kind')) {
      case 'shoot':
        shoot = line;
      case 'delivery':
        delivery = line;
      default:
        _malformed();
    }
  }
  if (shoot == null || delivery == null) _malformed();
  return BookingMilestones(
    shootAmount: shoot.amount,
    deliveryAmount: delivery.amount,
    shootStatus: shoot.status,
    deliveryStatus: delivery.status,
  );
}

/// A price rule (`PriceRule` schema); a rule the model cannot hold (unknown
/// repeat, a weekly rule without weekdays, a bad range) is malformed.
PriceRule priceRuleFromJson(Object? json) {
  final m = _map(json);
  final id = m['id'];
  if (id is! String) _malformed();
  return PriceRule.tryParse(id, m) ?? _malformed();
}

/// One non-free day (`AvailabilityDayItem`). Like the Firestore reader, a
/// state the app does not know blocks the day (counted as booked, the server
/// state kept in `rawState`): never shown free.
AvailabilityDay availabilityDayFromJson(Object? json) {
  final j = _Json(json);
  return availabilityDayFromFirestore(j.str('day'), {
        'state': j.str('state'),
        'bookingId': j.optStr('bookingId'),
        'scheduleId': j.optStr('scheduleId'),
      }) ??
      _malformed();
}

/// The code of a `PassView`, as the app keeps it: the API shows it as
/// `VE-XXXX-XXXX`, the repositories hand out the 8 characters (`passDisplay`
/// formats them again under the QR). A code of another shape stays as sent.
String passCodeFromJson(Object? json) {
  final code = _Json(json).str('code');
  if (code.isEmpty) _malformed();
  return normalizePassCode(code) ?? code;
}

/// The `scanPass` answer, strictly (the lenient `scanResultFrom` stays for the
/// Firestore callable).
ScanResult scanResultFromJson(Object? json) {
  final j = _Json(json);
  for (final k in const ['booking', 'waived', 'todayCount']) {
    if (!j.m.containsKey(k)) _malformed();
  }
  final booking = j.optObj('booking');
  final waived = j.optObj('waived');
  return ScanResult(
    booking: booking == null
        ? null
        : ScanBooking(
            id: booking.str('id'),
            customerName: booking.str('customerName'),
          ),
    registrations: [
      for (final r in j.list('registrations'))
        () {
          final x = _Json(r);
          return ScanRegistration(
            id: x.str('id'),
            eventTitle: x.str('eventTitle'),
            quantity: x.integer('quantity'),
            kind: switch (x.str('kind')) {
              'entry' => ScanKind.entry,
              'event' => ScanKind.event,
              'venue_gate' => ScanKind.venueGate,
              _ => _malformed(),
            },
          );
        }(),
    ],
    waivedCount: waived?.integer('count') ?? 0,
    todayCount: j.optInt('todayCount'),
  );
}

/// The `CreateBookingRequest` of `createBooking`.
Map<String, Object?> createBookingBody({
  required String photographerId,
  required String serviceId,
  required String day,
  required String start,
  required BookingPlace place,
  String? note,
  int? expectedPrice,
  List<AddonPick> addons = const [],
  BookingPlace? pickup,
  int? expectedTotal,
  String? spotScheduleId,
  String? slotOfferId,
  BookingEntryRequest? entry,
}) => {
  'photographerId': photographerId,
  'serviceId': serviceId,
  'day': day,
  'start': start,
  'place': _placeToJson(place),
  'note': ?note,
  'expectedPrice': ?expectedPrice,
  if (addons.isNotEmpty) 'addons': [for (final a in addons) a.toPayload()],
  if (pickup != null) 'pickup': _placeToJson(pickup),
  'expectedTotal': ?expectedTotal,
  'spotScheduleId': ?spotScheduleId,
  'slotOfferId': ?slotOfferId,
  'entry': ?entry?.toCallable(),
};

/// The `TransitionBookingRequest`; `keepTickets` only when set.
Map<String, Object?> transitionBookingBody(
  String action, {
  String? reason,
  bool keepTickets = false,
}) => {
  'action': action,
  'reason': ?reason,
  if (keepTickets) 'keepTickets': true,
};

/// The `AssignBookingRequest` (the booking id is in the path).
Map<String, Object?> assignBookingBody(
  String assigneeId, {
  bool collaborator = false,
  int? agreedFee,
}) => {
  'assigneeId': assigneeId,
  if (collaborator) ...{'assigneeKind': 'collaborator', 'agreedFee': ?agreedFee},
};

/// The `PriceRuleExceptionRequest` (Task 12 ruling: `{mode, price?}`).
Map<String, Object?> priceExceptionBody(PriceException value) => switch (value) {
  CustomDayPrice(:final price) => {'mode': 'price', 'price': price},
  SkipDay() => {'mode': 'skip'},
  ClearDayException() => {'mode': 'clear'},
};

