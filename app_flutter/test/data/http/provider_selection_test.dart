// test/data/http/provider_selection_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/account/account_providers.dart';
import 'package:photobooking/data/account/http_account_repository.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/contact/http_contact_link_repository.dart';
import 'package:photobooking/data/delivery/delivery_providers.dart';
import 'package:photobooking/data/delivery/http_delivery_repository.dart';
import 'package:photobooking/data/disputes/dispute_providers.dart';
import 'package:photobooking/data/events/event_providers.dart';
import 'package:photobooking/data/events/event_social_providers.dart';
import 'package:photobooking/data/events/http_event_chat_repository.dart';
import 'package:photobooking/data/events/http_event_repository.dart';
import 'package:photobooking/data/events/http_event_timeline_repository.dart';
import 'package:photobooking/data/events/http_nearby_events_repository.dart';
import 'package:photobooking/data/events/nearby_events_repository.dart';
import 'package:photobooking/data/disputes/http_dispute_repository.dart';
import 'package:photobooking/data/review/http_review_repository.dart';
import 'package:photobooking/data/review/review_providers.dart';
import 'package:photobooking/data/support/http_support_repository.dart';
import 'package:photobooking/data/support/support_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/instant/http_instant_repository.dart';
import 'package:photobooking/data/instant/instant_providers.dart';
import 'package:photobooking/data/media/http_media_uploader.dart';
import 'package:photobooking/data/media/http_media_url_resolver.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/photographer/http_photographer_contact_repository.dart';
import 'package:photobooking/data/photographer/http_provider_repository.dart';
import 'package:photobooking/data/photographer/photographer_contact_providers.dart';
import 'package:photobooking/data/photographer/provider_providers.dart';
import 'package:photobooking/data/safety/http_safety_repository.dart';
import 'package:photobooking/data/safety/safety_providers.dart';
import 'package:photobooking/data/user/http_user_contact_repository.dart';
import 'package:photobooking/data/user/http_user_repository.dart';
import 'package:photobooking/data/user/user_contact_providers.dart';

ProviderContainer _container(
  BackendConfig config, {
  List<Override> extra = const [],
}) {
  final c = ProviderContainer(
    overrides: [
      backendConfigProvider.overrideWithValue(config),
      idTokenSourceProvider.overrideWithValue(const StaticIdTokenSource('t')),
      ...extra,
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  // The realtime channel listens to the app lifecycle.
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'BACKEND=selfhosted puts the four slice repositories on one ApiClient',
    () {
      final c = _container(
        BackendConfig.parse(
          backend: 'selfhosted',
          baseUrl: 'http://localhost:8787',
        ),
      );
      expect(c.read(userRepositoryProvider), isA<HttpUserRepository>());
      expect(
        c.read(userContactRepositoryProvider),
        isA<HttpUserContactRepository>(),
      );
      expect(
        c.read(photographerContactRepositoryProvider),
        isA<HttpPhotographerContactRepository>(),
      );
      expect(
        c.read(contactLinkRepositoryProvider),
        isA<HttpContactLinkRepository>(),
      );
      expect(
        identical(c.read(apiClientProvider), c.read(apiClientProvider)),
        isTrue,
      );
    },
  );

  test('SELFHOSTED_REPOS=userContact moves only that repository', () {
    final config = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'http://localhost:8787',
      repos: 'userContact',
    );
    final c = _container(config);
    expect(
      c.read(userContactRepositoryProvider),
      isA<HttpUserContactRepository>(),
    );
    expect(config.uses(SelfhostedRepo.users), isFalse);
  });

  test(
    'SelfhostedRepo.platform selects HttpMediaUploader and HttpMediaUrlResolver',
    () {
      final config = BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
        repos: 'platform',
      );
      final c = _container(config);
      expect(c.read(mediaUploaderProvider), isA<HttpMediaUploader>());
      expect(c.read(mediaUrlResolverProvider), isA<HttpMediaUrlResolver>());
    },
  );

  test(
    'SelfhostedRepo.accounts selects HttpAccountRepository, HttpProviderRepository and HttpSafetyRepository',
    () {
      final config = BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
        repos: 'accounts',
      );
      expect(config.uses(SelfhostedRepo.accounts), isTrue);
      expect(config.uses(SelfhostedRepo.users), isFalse);

      final c = _container(config);
      expect(c.read(accountRepositoryProvider), isA<HttpAccountRepository>());
      expect(c.read(providerRepositoryProvider), isA<HttpProviderRepository>());
      expect(c.read(safetyRepositoryProvider), isA<HttpSafetyRepository>());
    },
  );

  test('BACKEND=selfhosted selects the four delivery-cluster HTTP repositories', () {
    final c = _container(
      BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
      ),
    );
    expect(c.read(deliveryRepositoryProvider), isA<HttpDeliveryRepository>());
    expect(c.read(reviewRepositoryProvider), isA<HttpReviewRepository>());
    expect(c.read(disputeRepositoryProvider), isA<HttpDisputeRepository>());
    expect(c.read(supportRepositoryProvider), isA<HttpSupportRepository>());
  });

  test('SELFHOSTED_REPOS=delivery selects them alone', () {
    // Without `platform` the uploader stays on Firebase (as for chat), which
    // needs a Firebase app: stand a fake in.
    final c = _container(
      BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
        repos: 'delivery',
      ),
      extra: [mediaUploaderProvider.overrideWithValue(FakeMediaUploader())],
    );
    expect(c.read(deliveryRepositoryProvider), isA<HttpDeliveryRepository>());
    expect(c.read(reviewRepositoryProvider), isA<HttpReviewRepository>());
    expect(c.read(disputeRepositoryProvider), isA<HttpDisputeRepository>());
    expect(c.read(supportRepositoryProvider), isA<HttpSupportRepository>());
    // The Firestore adapters need a Firebase app, so the other side is only
    // checked through the selection rule the providers read.
    expect(
      BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
        repos: 'users',
      ).uses(SelfhostedRepo.delivery),
      isFalse,
    );
  });

  test('BACKEND=selfhosted selects the four HTTP event adapters (#56)', () {
    final c = _container(
      BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
      ),
    );
    expect(c.read(eventRepositoryProvider), isA<HttpEventRepository>());
    expect(c.read(eventChatRepositoryProvider), isA<HttpEventChatRepository>());
    expect(
      c.read(eventTimelineRepositoryProvider),
      isA<HttpEventTimelineRepository>(),
    );
    expect(
      c.read(nearbyEventsRepositoryProvider),
      isA<HttpNearbyEventsRepository>(),
    );
  });

  test('BACKEND=selfhosted and SELFHOSTED_REPOS=instant select the HTTP instant adapter (#57)', () {
    for (final repos in ['', 'instant']) {
      final c = _container(
        BackendConfig.parse(
          backend: 'selfhosted',
          baseUrl: 'http://localhost:8787',
          repos: repos,
        ),
      );
      expect(c.read(instantRepositoryProvider), isA<HttpInstantRepository>());
    }
    expect(
      BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
        repos: 'events',
      ).uses(SelfhostedRepo.instant),
      isFalse,
    );
  });

  test('SELFHOSTED_REPOS=events alone selects the four HTTP event adapters (#56)', () {
    final c = _container(
      BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
        repos: 'events',
      ),
      // Uploads and photo URLs go through the `platform` uploader and
      // resolver, which `events` alone does not select (the enum's note):
      // stand in for them.
      extra: [
        mediaUploaderProvider.overrideWithValue(FakeMediaUploader()),
        mediaUrlResolverProvider.overrideWithValue(FakeMediaUrlResolver()),
      ],
    );
    expect(c.read(eventRepositoryProvider), isA<HttpEventRepository>());
    expect(c.read(eventChatRepositoryProvider), isA<HttpEventChatRepository>());
    expect(
      c.read(eventTimelineRepositoryProvider),
      isA<HttpEventTimelineRepository>(),
    );
    expect(
      c.read(nearbyEventsRepositoryProvider),
      isA<HttpNearbyEventsRepository>(),
    );
    // The Firestore adapters need a Firebase app, so the other side is only
    // checked through the selection rule the providers read.
    expect(
      BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://localhost:8787',
        repos: 'delivery',
      ).uses(SelfhostedRepo.events),
      isFalse,
    );
  });
}
