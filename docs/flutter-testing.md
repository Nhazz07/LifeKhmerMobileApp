# Flutter testing and verification

All commands below were run from `mobile/life_khmer` unless noted. Final test verification date: 2026-12-22; debug builds last verified 2026-12-19.

## Commands and results

```bash
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
flutter build linux --debug
```

Verified results:

- `flutter analyze`: `No issues found!`
- `flutter test`: **32 tests passed** across 5 test files plus `test_support.dart` helpers (the obsolete template `widget_test.dart` was removed).
- `flutter build apk --debug`: succeeded; APK at `build/app/outputs/flutter-apk/app-debug.apk`.
- `flutter build linux --debug`: succeeded; bundle under `build/linux/x64/debug/bundle/life_khmer`.

Backend from `backend/life-khmer-api` with Java 21 (`./mvnw test`): **56 tests across 15 test classes, 0 failures, 0 errors, 0 skipped**. The integration test starts PostgreSQL 17 via Testcontainers and runs all 11 Flyway migrations (`V1`–`V11`).

## Flutter test coverage

Tests use `test/test_support.dart` helpers: an in-memory Drift database, mocked `SharedPreferences`, `flutter_secure_storage` channel mocks, a fake Dio `HttpClientAdapter` with deterministic JSON envelopes/errors, and app-flow harness wrapping the real router/controllers with fake API responses.

- `test/core_utils_test.dart`
  - `PageResult` parsing from Spring page envelopes, next-page inference, and missing-data handling.
  - `ApiFailure` mapping for Dio/HTTP errors and status codes without leaking raw payloads; every failure kind maps to a safe localized message.
  - API date/time formatting helpers.
  - Domain JSON parsing for health, nutrition (including `nameKm`), account, medication, appointment, symptom, and scan models.
  - Localized domain labels, Khmer names/image asset mapping for the 24 seeded Cambodian dishes, scan sugar parsing, and English/Khmer ARB key parity (identical non-empty key sets).
- `test/api_client_test.dart`
  - Bearer token attachment and envelope unwrapping.
  - Single refresh on `401`, persisted rotated tokens, single retry.
  - Refresh failure clears session and signals expiry.
  - Auth endpoints are never refreshed on `401`.
  - `success: false` envelope rejection and server failure mapping.
- `test/repository_test.dart`
  - `AuthRepository`: login token/user persistence and logout clearing private session.
  - `AuthRepository`: registration with profile fields followed by login.
  - `NutritionRepository`: cached catalog fallback, offline search by English or Khmer names, cached food detail, multipart meal/analysis paths.
  - `DashboardRepository`: summary parsing, per-user cache fallback, guest info, public health tips.
  - `FoodAnalysisRepository`: multipart analysis upload and meal confirmation.
- `test/settings_controller_test.dart`
  - Defaults to Khmer/system and persists language/theme updates.
- `test/app_flow_test.dart`
  - Fresh-install onboarding and persisted guest mode.
  - Guest bottom-navigation gate and auth-required sheet; system back does not dismiss; "continue as guest" returns to root.
  - Guest food catalog renders Khmer dish names and the bundled image asset in the default Khmer locale.
  - Pending protected route resumes exactly once after login.
  - Failed login stays on login with a safe localized error.

## Backend test coverage

15 test classes cover JWT issuance/rotation and security error handling, auth login/register/refresh/logout/password reset, global error/validation handling, current-user/ownership checks, health measurement ownership, appointment/medication/symptom services, dashboard summary/overview, public content, Cloudinary storage signing/upload, OpenRouter/OpenAI-compatible vision client parsing (including sugar) and error handling, food-analysis analyze/confirm ownership, and Spring context/API integration via MockMvc and Testcontainers PostgreSQL.

## Not covered by automated tests

- No device/emulator instrumentation, screenshot, or end-to-end UI test executes against a live backend.
- No live OpenRouter/Cloudinary integration test (clients are tested with fakes/HTTP mocks).
- No real email/password-reset delivery test (backend currently logs reset events/token only as configured).
- No offline sync-queue test because offline writes are not implemented.
- Performance/load/accessibility audits were not run.
