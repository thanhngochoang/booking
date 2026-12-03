# Contract snapshot of the self-hosted backend

`openapi.yaml` is a copy of `api/openapi.bundled.yaml` (the merged file of `api/paths/` and `api/schemas/` since be#48) and `contract-world.json` is a copy of `test/fixtures/contract-world.json` in the backend repository
https://github.com/thanhngochoang/booking-be (the former `services/api/` of this repo).

- `test/data/http/openapi_drift_test.dart` checks the hand-written HTTP client against `openapi.yaml`.
- `contract_world.dart` reads `contract-world.json`, the fixture world the backend seeds with
  `npm run seed:contract`; `selfhosted_contracts_test.dart` runs against that stack.

When the backend contract changes, copy both files again and make the app follow.

`day_pricing_cases.json` is a copy of `packages/domain/test/fixtures/day_pricing_cases.json` in the same
repository; `test/data/pricing/price_rules_test.dart` runs every section of it against the Dart port
(`lib/core/lunar.dart`, `lib/data/pricing/price_rules.dart`). Copy it again when it changes.

`upload-policy.json` is a copy of `src/modules/files/upload-policy.json` in the backend repository;
`test/data/media/image_purpose_sync_test.dart` verifies `ImagePurpose` stays in sync with it. Copy it again
when it changes.

`chat_contract.dart` and `notification_contract.dart` (#58) read the `chats` block of `contract-world.json` and run
against the Fake and, with `--tags selfhosted`, the HTTP adapters. Their last cases change the world (a message sent,
the booking chat marked read, the inbox marked read): seed it again before another run.

`booking_contract.dart`, `addon_contract.dart`, `price_rule_contract.dart`, `availability_contract.dart` and `pass_contract.dart`
(#54) read the `booking` block of `contract-world.json` (`booking_contract_world.dart`) and run against the Fake
(`fake_booking_cluster_harness.dart` seeds the fakes and models what the server decides by caller) and, with
`--tags selfhosted`, the HTTP adapters. The booking cases move `ctr_b_requested` along and add paid studio bookings on
future days (the world's own booking days pass), the pass case scans the entry pass: seed again before another run
(`docker compose run --rm api node dist/tools/seed-contract.js`). The world's customer gets a phone from the HTTP harness,
because booking needs one. Run only these: `--name "(Booking|Addon|PriceRule|Availability|Pass)Repository contract"`.
