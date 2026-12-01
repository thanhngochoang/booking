import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/account/firebase_account_repository.dart';
import 'package:photobooking/data/account/http_account_repository.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/media/media_providers.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  if (ref.watch(backendConfigProvider).uses(SelfhostedRepo.accounts)) {
    final repo = HttpAccountRepository(
      api: ref.watch(apiClientProvider),
      currentUid: () => ref.watch(authStateProvider).value?.uid ?? '',
    );
    ref.onDispose(repo.dispose);
    return repo;
  }
  return FirebaseAccountRepository(
    urlResolver: ref.watch(mediaUrlResolverProvider),
  );
});

final accountLockProvider = StreamProvider<AccountLock?>((ref) async* {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) {
    yield null;
    return;
  }
  yield* ref.watch(accountRepositoryProvider).watchLock(user.uid);
});

final dataExportProvider = StreamProvider<DataExport?>((ref) async* {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) {
    yield null;
    return;
  }
  yield* ref.watch(accountRepositoryProvider).watchExport(user.uid);
});
