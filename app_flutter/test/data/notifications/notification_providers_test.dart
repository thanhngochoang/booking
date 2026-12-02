import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/notifications/http_notification_prefs_repository.dart';
import 'package:photobooking/data/notifications/http_notification_repository.dart';
import 'package:photobooking/data/notifications/notification_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('both notification repositories follow SelfhostedRepo.chat', () {
    final c = ProviderContainer(
      overrides: [
        backendConfigProvider.overrideWithValue(
          BackendConfig.parse(
            backend: 'selfhosted',
            baseUrl: 'http://localhost:8787',
            repos: 'chat',
          ),
        ),
        idTokenSourceProvider.overrideWithValue(const StaticIdTokenSource('t')),
      ],
    );
    addTearDown(c.dispose);

    expect(
      c.read(notificationRepositoryProvider),
      isA<HttpNotificationRepository>(),
    );
    expect(
      c.read(notificationPrefsRepositoryProvider),
      isA<HttpNotificationPrefsRepository>(),
    );
  });
}
