// lib/data/checkins/checkin_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/checkins/fake_checkin_repository.dart';
import 'package:photobooking/data/checkins/http_checkin_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';

/// Check-ins live with the spots and posts on `content` (be#64). Firebase has
/// no check-ins: there the map and timelines are empty.
final checkinRepositoryProvider = Provider<CheckinRepository>(
  (ref) => ref.watch(backendConfigProvider).uses(SelfhostedRepo.content)
      ? HttpCheckinRepository(ref.watch(apiClientProvider))
      : FakeCheckinRepository(),
);
