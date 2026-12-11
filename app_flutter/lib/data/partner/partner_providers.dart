// lib/data/partner/partner_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/partner/fake_partner_repository.dart';
import 'package:photobooking/data/partner/http_partner_repository.dart';
import 'package:photobooking/data/partner/partner_repository.dart';

final partnerRepositoryProvider = Provider<PartnerRepository>(
  (ref) => ref.watch(backendConfigProvider).uses(SelfhostedRepo.partner)
      ? HttpPartnerRepository(
          ref.watch(apiClientProvider),
          uid: ref.watch(authStateProvider).value?.uid,
          channel: ref.watch(realtimeChannelProvider),
        )
      : FakePartnerRepository(
          uid: ref.watch(authStateProvider).value?.uid ?? 'local',
        ),
);
