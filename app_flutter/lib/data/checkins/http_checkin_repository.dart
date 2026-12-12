// lib/data/checkins/http_checkin_repository.dart
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/checkins/checkin_wire.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// `CheckinRepository` over the booking-be API (be#64). The density call
/// carries only the viewport, the zoom and the filters: never the user's own
/// position. Refusals leave as [CheckinError] with the server code.
class HttpCheckinRepository implements CheckinRepository {
  HttpCheckinRepository(this.api);

  final ApiClient api;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw CheckinError(e.code);
    }
  }

  /// Shortest decimal of [v] with at most 6 places (about 0.1 m).
  static String _deg(double v) {
    final s = v.toStringAsFixed(6);
    return s.contains('.')
        ? s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
        : s;
  }

  /// [b] as the server accepts it (`-180 ≤ west ≤ east ≤ 180`, latitudes in
  /// -90..90). MapLibre reports an unwrapped region when zoomed far out or
  /// across the antimeridian; such a box asks for every longitude.
  static GeoBounds serverBounds(GeoBounds b) {
    double lat(double v) => v.isFinite ? v.clamp(-90.0, 90.0) : 0;
    final wraps =
        !b.west.isFinite ||
        !b.east.isFinite ||
        b.west < -180 ||
        b.east > 180 ||
        b.west > b.east;
    return GeoBounds(
      west: wraps ? -180 : b.west,
      south: lat(b.south),
      east: wraps ? 180 : b.east,
      north: lat(b.north),
    );
  }

  @override
  Future<DensityPage> density({
    required GeoBounds bounds,
    required double zoom,
    int days = 90,
    bool inSeason = false,
  }) => _guard(() async {
    final b = serverBounds(bounds);
    final z = zoom.isFinite ? zoom.clamp(0, 22).toDouble() : 0.0;
    return checkinDensityFromJson(
      await api.get(
        ApiPaths.checkinDensity,
        query: {
          'bbox': [b.west, b.south, b.east, b.north].map(_deg).join(','),
          // The server floors it; two places keep it inside the pattern,
          // truncated so 14.996 never reads as zoom 15.
          'zoom': ((z * 100).floor() / 100).toStringAsFixed(2),
          'days': '$days',
          'inSeason': '$inSeason',
        },
      ),
    );
  });

  Map<String, String> _page(String? cursor, int limit) => {
    'after': ?cursor,
    'limit': '$limit',
  };

  @override
  Future<TimelinePage> myCheckins({String? cursor, int limit = 20}) =>
      _guard(
        () async => checkinPageFromJson(
          await api.get(ApiPaths.myCheckins, query: _page(cursor, limit)),
        ),
      );

  @override
  Future<TimelinePage> userCheckins(
    String uid, {
    String? cursor,
    int limit = 20,
  }) => _guard(
    () async => checkinPageFromJson(
      await api.get(ApiPaths.userCheckins(uid), query: _page(cursor, limit)),
    ),
  );

  @override
  Future<bool> timelinePublic() => _guard(
    () async => checkinSettingsFromJson(await api.get(ApiPaths.checkinSettings)),
  );

  @override
  Future<void> setTimelinePublic(bool value) => _guard(() async {
    await api.put(ApiPaths.checkinSettings, checkinSettingsBody(value));
  });
}
