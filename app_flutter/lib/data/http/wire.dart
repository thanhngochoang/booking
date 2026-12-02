// lib/data/http/wire.dart
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/photographer/photographer_contact.dart';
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
  // #58 chat and notifications. proposeReschedule/answerReschedule are not
  // listed: the server routes land with be#54.
  ('GET', '/v1/chats'),
  ('POST', '/v1/chats/inquiries'),
  ('GET', '/v1/chats/{chatId}'),
  ('GET', '/v1/chats/{chatId}/messages'),
  ('POST', '/v1/chats/{chatId}/messages'),
  ('GET', '/v1/chats/{chatId}/pins'),
  ('PUT', '/v1/chats/{chatId}/read'),
  ('GET', '/v1/notifications'),
  ('GET', '/v1/notifications/unread-count'),
  ('POST', '/v1/notifications/read'),
  ('POST', '/v1/notifications/read-all'),
  ('GET', '/v1/notifications/target-exists'),
  ('GET', '/v1/me/notification-prefs'),
  ('PUT', '/v1/me/notification-prefs'),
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
