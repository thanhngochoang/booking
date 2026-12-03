// test/data/booking/booking_cluster_providers_test.dart
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/addons/addon_providers.dart';
import 'package:photobooking/data/addons/firestore_addon_repository.dart';
import 'package:photobooking/data/addons/http_addon_repository.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/booking/booking_providers.dart';
import 'package:photobooking/data/booking/firestore_booking_repository.dart';
import 'package:photobooking/data/booking/http_booking_repository.dart';
import 'package:photobooking/data/collab/collab_providers.dart';
import 'package:photobooking/data/collab/firestore_collab_repository.dart';
import 'package:photobooking/data/collab/http_collab_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/organizer/firestore_organizer_repository.dart';
import 'package:photobooking/data/organizer/http_organizer_repository.dart';
import 'package:photobooking/data/organizer/organizer_providers.dart';
import 'package:photobooking/data/passes/firestore_pass_repository.dart';
import 'package:photobooking/data/passes/http_pass_repository.dart';
import 'package:photobooking/data/passes/pass_providers.dart';
import 'package:photobooking/data/photographer/availability_providers.dart';
import 'package:photobooking/data/photographer/firestore_availability_repository.dart';
import 'package:photobooking/data/photographer/http_availability_repository.dart';
import 'package:photobooking/data/pricing/firestore_price_rule_repository.dart';
import 'package:photobooking/data/pricing/http_price_rule_repository.dart';
import 'package:photobooking/data/pricing/pricing_providers.dart';
import 'package:photobooking/data/recruit/firestore_recruit_repository.dart';
import 'package:photobooking/data/recruit/http_recruit_repository.dart';
import 'package:photobooking/data/recruit/recruit_providers.dart';
import 'package:photobooking/data/spots/firestore_spot_repository.dart';
import 'package:photobooking/data/spots/http_spot_repository.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/studio/firestore_studio_repository.dart';
import 'package:photobooking/data/studio/http_studio_repository.dart';
import 'package:photobooking/data/studio/studio_providers.dart';
import 'package:photobooking/features/booking/booking_features.dart';

BackendConfig _config(String repos) => BackendConfig.parse(
  backend: 'selfhosted',
  baseUrl: 'http://localhost:8787',
  repos: repos,
);

ProviderContainer _container(BackendConfig config, {Stream<AuthUser?>? auth}) {
  final c = ProviderContainer(
    overrides: [
      backendConfigProvider.overrideWithValue(config),
      idTokenSourceProvider.overrideWithValue(const StaticIdTokenSource('t')),
      authStateProvider.overrideWith((ref) => auth ?? Stream.value(null)),
      mediaUploaderProvider.overrideWithValue(FakeMediaUploader()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // The Firestore adapters only need a default app to be constructed.
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
  });

  test('providers pick Http* when booking is selected', () {
    final c = _container(_config('booking'));
    expect(c.read(bookingRepositoryProvider), isA<HttpBookingRepository>());
    expect(c.read(addonRepositoryProvider), isA<HttpAddonRepository>());
    expect(c.read(priceRuleRepositoryProvider), isA<HttpPriceRuleRepository>());
    expect(
      c.read(availabilityRepositoryProvider),
      isA<HttpAvailabilityRepository>(),
    );
    expect(c.read(passRepositoryProvider), isA<HttpPassRepository>());
    expect(c.read(studioRepositoryProvider), isA<HttpStudioRepository>());
    expect(c.read(collabRepositoryProvider), isA<HttpCollabRepository>());
    expect(c.read(recruitRepositoryProvider), isA<HttpRecruitRepository>());
    expect(c.read(organizerRepositoryProvider), isA<HttpOrganizerRepository>());
  });

  test('providers pick Firestore* when booking is not selected', () {
    final c = _container(_config('chat,money'));
    expect(
      c.read(bookingRepositoryProvider),
      isA<FirestoreBookingRepository>(),
    );
    expect(c.read(addonRepositoryProvider), isA<FirestoreAddonRepository>());
    expect(
      c.read(priceRuleRepositoryProvider),
      isA<FirestorePriceRuleRepository>(),
    );
    expect(
      c.read(availabilityRepositoryProvider),
      isA<FirestoreAvailabilityRepository>(),
    );
    expect(c.read(passRepositoryProvider), isA<FirestorePassRepository>());
    expect(c.read(studioRepositoryProvider), isA<FirestoreStudioRepository>());
    expect(c.read(collabRepositoryProvider), isA<FirestoreCollabRepository>());
    expect(
      c.read(recruitRepositoryProvider),
      isA<FirestoreRecruitRepository>(),
    );
    expect(
      c.read(organizerRepositoryProvider),
      isA<FirestoreOrganizerRepository>(),
    );
  });

  test('spot schedules follow the content code, not booking', () {
    expect(
      _container(_config('booking')).read(spotRepositoryProvider),
      isA<FirestoreSpotRepository>(),
    );
    expect(
      _container(_config('content')).read(spotRepositoryProvider),
      isA<HttpSpotRepository>(),
    );
  });

  test('collab and organizer repositories follow the signed-in uid', () async {
    final auth = StreamController<AuthUser?>();
    addTearDown(auth.close);
    final c = _container(_config('booking'), auth: auth.stream);
    final keep = [
      c.listen(authStateProvider, (_, _) {}),
      c.listen(collabRepositoryProvider, (_, _) {}),
      c.listen(organizerRepositoryProvider, (_, _) {}),
    ];
    addTearDown(() {
      for (final s in keep) {
        s.close();
      }
    });

    String? collabUid() =>
        (c.read(collabRepositoryProvider) as HttpCollabRepository).uid;
    String? organizerUid() =>
        (c.read(organizerRepositoryProvider) as HttpOrganizerRepository).uid;

    auth.add(const AuthUser(uid: 'u1'));
    await pumpEventQueue();
    expect(collabUid(), 'u1');
    expect(organizerUid(), 'u1');

    auth.add(null);
    await pumpEventQueue();
    expect(collabUid(), isNull);
    expect(organizerUid(), isNull);

    auth.add(const AuthUser(uid: 'u2'));
    await pumpEventQueue();
    expect(collabUid(), 'u2');
    expect(organizerUid(), 'u2');
  });

  test('the late-delivery cancel is hidden when booking is selfhosted', () {
    expect(
      _container(_config('booking')).read(bookingFeaturesProvider).lateCancel,
      isFalse,
    );
    expect(
      _container(_config('chat')).read(bookingFeaturesProvider).lateCancel,
      isTrue,
    );
    expect(
      _container(BackendConfig.parse(backend: 'firebase'))
          .read(bookingFeaturesProvider)
          .lateCancel,
      isTrue,
    );
  });
}
