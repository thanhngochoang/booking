// lib/data/spots/http_spot_repository.dart
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/wire_post.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_repository.dart';

/// `SpotRepository` over the booking-be API (#52): hot, directory, spot and
/// posts at a spot. Schedules, offers, residents and the entry event belong to
/// be#54 (events at a spot to be#56): until they land their reads are empty, so
/// the spot page still opens, and their writes throw [UnimplementedError].
class HttpSpotRepository implements SpotRepository {
  HttpSpotRepository(this._api);
  final ApiClient _api;

  /// The server's cursor for the page after the one ending at that post time.
  final Map<String, String> _nextAfter = {};

  List<SpotEntry> _entries(Object? list) => [
    for (final e in (list is List ? list : const []))
      if (e is Map) ?spotEntryFromMap(e.cast<String, dynamic>()),
  ];

  @override
  Future<List<SpotEntry>> hot(String key) async {
    final json = await _api.get(ApiPaths.hotSpots, query: {'key': key});
    final entries = _entries(json is Map ? json['entries'] : null);
    // A region with no active spot has no ranking: show the national one, as the Firestore adapter does.
    if (entries.isEmpty && key != 'all') return hot('all');
    return entries;
  }

  @override
  Future<List<SpotEntry>> directory() async {
    final json = await _api.get(ApiPaths.spotDirectory);
    return _entries(json is Map ? json['items'] : null);
  }

  @override
  Future<Spot?> spot(String spotId) async {
    if (spotId.isEmpty || spotId.contains('/')) return null;
    try {
      final json = await _api.get(ApiPaths.spot(spotId));
      return json is Map
          ? spotFromMap(spotId, json.cast<String, dynamic>())
          : null;
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  @override
  Future<List<PostSummary>> postsAt(
    String spotId, {
    DateTime? before,
    int limit = 20,
  }) async {
    final after = before == null
        ? null
        : _nextAfter['$spotId|${before.toUtc().toIso8601String()}'];
    final page = postPageFromJson(
      await _api.get(
        ApiPaths.spotPosts(spotId),
        query: {'after': ?after, 'limit': '$limit'},
      ),
    );
    // A `before` the repository did not hand out: keep only the older posts.
    final posts = before != null && after == null
        ? page.posts.where((p) => p.createdAt.isBefore(before)).toList()
        : page.posts;
    final next = page.nextCursor;
    if (next != null && page.posts.isNotEmpty) {
      _nextAfter['$spotId|${page.posts.last.createdAt.toUtc().toIso8601String()}'] =
          next;
    }
    return posts;
  }

  // be#54 / be#56: reads are empty until the cluster lands.
  @override
  Future<List<SpotSchedule>> openSchedulesAt(String spotId) async => const [];
  @override
  Future<List<SlotOffer>> openOffersAt(String spotId) async => const [];
  @override
  Future<SpotDay?> spotDay(String scheduleId, String day) async => null;
  @override
  Future<SpotSchedule?> schedule(String scheduleId) async => null;
  @override
  Future<SlotOffer?> offer(String offerId) async => null;
  @override
  Future<List<EventSummary>> eventsAt(String spotId, {int limit = 10}) async =>
      const [];
  @override
  Stream<List<Resident>> watchResidents(String spotId) =>
      Stream.value(const []);
  @override
  Stream<EntryEvent?> watchEntryEvent(String spotId) => Stream.value(null);
  @override
  Stream<List<SpotSchedule>> watchMine(String uid) => Stream.value(const []);
  @override
  Stream<List<SlotOffer>> watchMyOffers(String uid) => Stream.value(const []);

  @override
  Future<({String scheduleId, List<String> addedDays})> saveSchedule(
    SpotScheduleInput input,
  ) => throw UnimplementedError('be#54: spot schedules');
  @override
  Future<void> cancelSchedule(String scheduleId) =>
      throw UnimplementedError('be#54: spot schedules');
  @override
  Future<String> saveOffer(SlotOfferInput input) =>
      throw UnimplementedError('be#54: slot offers');
  @override
  Future<void> closeOffer(String offerId) =>
      throw UnimplementedError('be#54: slot offers');
}
