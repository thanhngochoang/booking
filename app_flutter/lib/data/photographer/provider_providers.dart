import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/photographer/callable_provider_repository.dart';
import 'package:photobooking/data/photographer/http_provider_repository.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';

final providerRepositoryProvider = Provider<ProviderRepository>((ref) {
  if (ref.watch(backendConfigProvider).uses(SelfhostedRepo.accounts)) {
    final repo = HttpProviderRepository(api: ref.watch(apiClientProvider));
    ref.onDispose(repo.dispose);
    return repo;
  }
  return CallableProviderRepository();
});
