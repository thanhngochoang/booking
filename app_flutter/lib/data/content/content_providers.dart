import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/content/cached_photographer_repository.dart';
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/firestore_photographer_repository.dart';
import 'package:photobooking/data/content/firestore_post_publisher.dart';
import 'package:photobooking/data/content/firestore_post_repository.dart';
import 'package:photobooking/data/content/http_photographer_repository.dart';
import 'package:photobooking/data/content/http_post_engagement_repository.dart';
import 'package:photobooking/data/content/http_post_publisher.dart';
import 'package:photobooking/data/content/http_post_repository.dart';
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/features/explore/location_controller.dart';

/// True when posts, likes and saves go through the self-hosted API (#52).
bool _content(Ref ref) =>
    ref.watch(backendConfigProvider).uses(SelfhostedRepo.content);

final postRepositoryProvider = Provider<PostRepository>(
  (ref) => _content(ref)
      ? HttpPostRepository(ref.watch(apiClientProvider))
      : FirestorePostRepository(),
);

final postEngagementRepositoryProvider = Provider<PostEngagementRepository>(
  (ref) => _content(ref)
      ? HttpPostEngagementRepository(ref.watch(apiClientProvider))
      : FirestoreEngagementRepository(),
);

final cachedPhotographerRepositoryProvider =
    Provider<CachedPhotographerRepository>(
      (ref) => CachedPhotographerRepository(
        _content(ref)
            ? HttpPhotographerRepository(
                ref.watch(apiClientProvider),
                // The search cell only (privacy rule), read when candidates are asked for.
                geohash6: () =>
                    ref.read(exploreResolutionProvider).origin?.geohash6,
              )
            : FirestorePhotographerRepository(),
        clock: ref.watch(clockProvider),
        // Over HTTP the pool is "nearest to the cell": a new area is a new pool.
        poolKey: _content(ref)
            ? () => ref.read(exploreResolutionProvider).origin?.geohash6
            : null,
      ),
    );

final photographerRepositoryProvider = Provider<PhotographerRepository>(
  (ref) => ref.watch(cachedPhotographerRepositoryProvider),
);

final photographerPoolCacheProvider = Provider<PhotographerPoolCache>(
  (ref) => ref.watch(cachedPhotographerRepositoryProvider),
);

final serviceRepositoryProvider = Provider<ServiceRepository>(
  (ref) => FirestoreServiceRepository(),
);

final postPublisherProvider = Provider<PostPublisher>(
  (ref) => _content(ref)
      ? HttpPostPublisher(ref.watch(apiClientProvider))
      : FirestorePostPublisher(),
);

/// Bumped each time the signed-in user creates a post: the S10.01 publish
/// (`PostComposerController.publish`), the S11.05 event share
/// (`ShareController.share`) and the S05 review shared with photos
/// (`ReviewController.submit(share: true)`). Lists of the user's own posts
/// watch it to re-read (S09.01 grid and counts), because the shell keeps the
/// Hồ sơ tab mounted and nothing else would make them read again.
class OwnPostsChanged extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final ownPostsChangedProvider = NotifierProvider<OwnPostsChanged, int>(
  OwnPostsChanged.new,
);
