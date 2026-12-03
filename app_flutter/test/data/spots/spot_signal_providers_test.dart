// test/data/spots/spot_signal_providers_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/features/explore/location_controller.dart';

import '../../support/fake_spot_repository.dart';

class _Recording extends FakeSpotRepository {
  final geohashes = <String?>[];
  @override
  Future<List<SpotEntry>> hot(String key, {String? geohash6}) async {
    geohashes.add(geohash6);
    return super.hot(key, geohash6: geohash6);
  }
}

class _Loc extends LocationController {
  @override
  LocationState build() => const LocationState(
    loaded: true,
    area: SavedArea(id: 'da-lat', name: 'Đà Lạt', geohash5: 'w7cx5'),
  );
}

ProviderContainer _container(BackendConfig config) {
  final c = ProviderContainer(
    overrides: [
      backendConfigProvider.overrideWithValue(config),
      idTokenSourceProvider.overrideWithValue(const StaticIdTokenSource('t')),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('on Firebase the signal sender is a no-op', () {
    final c = _container(const BackendConfig.firebase());
    final sender = c.read(spotSignalSenderProvider);
    expect(sender.enabled, isFalse);
    sender.startList('rules-v1');
    sender.impression('s1', 0);
    sender.click('s1');
    sender.bookStart('s1');
    sender.flush();
  });

  test('self-hosted content code enables the sender; other codes do not', () {
    final on = _container(
      BackendConfig.parse(backend: 'selfhosted', baseUrl: 'http://localhost:8787'),
    );
    expect(on.read(spotSignalSenderProvider).enabled, isTrue);
    final off = _container(
      BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
        repos: 'users',
      ),
    );
    expect(off.read(spotSignalSenderProvider).enabled, isFalse);
  });

  test('hotSpotsProvider sends the geohash6 of the picked area, never coordinates', () async {
    final repo = _Recording()..seedRanking('da-lat', const []);
    final c = ProviderContainer(
      overrides: [
        spotRepositoryProvider.overrideWithValue(repo),
        locationControllerProvider.overrideWith(_Loc.new),
      ],
    );
    addTearDown(c.dispose);
    await c.read(hotSpotsProvider('da-lat').future);
    expect(repo.geohashes.single, matches(RegExp(r'^[0-9b-hjkmnp-z]{6}$')));
  });
}
