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

  @override
  Future<DensityPage> density({
    required GeoBounds bounds,
    required double zoom,
    int days = 90,
    bool inSeason = false,
  }) => _guard(() async {
    final b = bounds;
    final z = zoom.isFinite ? zoom.clamp(0, 22).toDouble() : 0.0;
    return checkinDensityFromJson(
      await api.get(
        ApiPaths.checkinDensity,
        query: {
          'bbox': [b.west, b.south, b.east, b.north].map(_deg).join(','),
          // The server floors it; two places keep it inside the pattern.
          'zoom': z.toStringAsFixed(2),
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
