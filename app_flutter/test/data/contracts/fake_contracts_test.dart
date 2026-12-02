// test/data/contracts/fake_contracts_test.dart
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/contact/contact_link_repository.dart';
import 'package:photobooking/data/photographer/photographer_contact_repository.dart';
import 'package:photobooking/data/photographer/provider_repository.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/data/user/user_repository.dart';

import '../../support/fake_account_repository.dart';
import '../../support/fake_safety_repository.dart';
import 'account_repository_contract.dart';
import 'content_world_contract.dart';
import 'contact_link_contract.dart';
import 'photographer_contact_contract.dart';
import 'provider_repository_contract.dart';
import 'safety_repository_contract.dart';
import 'user_contact_contract.dart';
import 'user_repository_contract.dart';

void main() {
  userRepositoryContract(
    'Fake',
    () async => (repo: FakeUserRepository(), uid: 'u1'),
  );
  userContactRepositoryContract(
    'Fake',
    () async => (repo: FakeUserContactRepository(), uid: 'u1'),
  );
  photographerContactRepositoryContract(
    'Fake',
    () async => (repo: FakePhotographerContactRepository(), uid: 'p1'),
  );
  contactLinkRepositoryContract('Fake', (world) async {
    final fake = FakeContactLinkRepository();
    for (final b in world.bookings) {
      final p = world.photographers[b.photographerId]!;
      fake.add(
        ContactSubject.booking(b.id),
        numbers: p.numbers,
        channels: p.channels,
        unlocked: b.unlocked,
      );
    }
    return fake;
  });

  accountRepositoryContract('Fake', ({
    bool deadlinePassedOnRestore = false,
    bool limitExceededOnExport = false,
    List<DeletionBlocker>? blockers,
  }) async {
    final fake = FakeAccountRepository(
      blockers: blockers,
      deadlinePassedOnRestore: deadlinePassedOnRestore,
      limitExceededOnExport: limitExceededOnExport,
    );
    return (repo: fake, uid: 'u1');
  });

  providerRepositoryContract('Fake', ({ProviderError? failWith}) async {
    final fake = FakeProviderRepository();
    fake.failWith = failWith;
    return (repo: fake, uid: 'p1');
  });

  safetyRepositoryContract('Fake', ({SafetyError? nextError}) async {
    final fake = FakeSafetyRepository();
    fake.nextError = nextError;
    return (repo: fake, uid: 'u1');
  });

  // #52: the content cluster on the contract world's content block.
  allContentContracts('Fake', fakeContentRepos);
}
