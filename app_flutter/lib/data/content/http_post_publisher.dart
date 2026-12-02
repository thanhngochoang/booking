// lib/data/content/http_post_publisher.dart
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/wire_post.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// `PostPublisher` over the API (#52). The composer has already uploaded each
/// photo through `HttpMediaUploader` (purpose `portfolio`), so the draft's
/// images carry their file ids. The draft id is the `Idempotency-Key`: a retry
/// after a lost answer replays the first result instead of posting twice, and
/// the same id without a key returns the stored post.
class HttpPostPublisher implements PostPublisher {
  HttpPostPublisher(this._api);
  final ApiClient _api;

  @override
  Future<PostSummary> publish(PostDraft draft) async {
    final body = createPostBody(draft);
    final json = await _api.post(
      ApiPaths.posts,
      body,
      idempotencyKey: draft.id,
    );
    return postFromJson(json);
  }
}
