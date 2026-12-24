# Flutter implementation audit

Date: 2026-12-22
Scope: `mobile/life_khmer` against the current Spring Boot backend in `backend/life-khmer-api`.

## Overall status

The Flutter client is now a feature-first app covering onboarding/guest exploration, local JWT authentication with refresh rotation, protected navigation, dashboard, health measurements, nutrition diary and public food catalog, AI food scanner, medication schedules/adherence, appointments, symptoms, profile editing, settings, English/Khmer localization (Khmer default), and limited Drift offline caching. Seeded Cambodian dishes show Khmer names and bundled images in the catalog, food detail, add-meal, diary, and dashboard meal lists.

The backend modules and contracts required by these screens are implemented and tested. Remaining gaps are documented in [flutter-known-issues.md](flutter-known-issues.md) and are mostly secondary CRUD/edit screens, external integrations (Firebase/FCM, real password-reset email), and production hardening.

## Verified implementation

- `lib/main.dart` bootstraps SharedPreferences, Riverpod, settings/theme/locale, generated localizations, and `MaterialApp.router`.
- Feature-first structure under `lib/features/` for authentication, dashboard, health, nutrition, scan, medication, appointment, symptoms, profile, and settings, with domain/data/presentation separation.
- Auth states `initializing | guest | authenticated | unauthenticated` and persisted onboarding/guest flags in `AuthController`.
- GoRouter `StatefulShellRoute.indexedStack` with five tabs and stack destinations for protected flows. Protected routes redirect guests to `/auth-required`; pending locations resume exactly once after login; successful login/register rely on router redirect rather than duplicate manual navigation.
- `AuthRequiredScreen` uses a non-dismissible (`PopScope(canPop: false)`) bottom sheet; system back is tested not to dismiss it.
- `ApiClient` uses injected Dio, token attachment, single-flight 401 refresh on the same client with `skipAuth`, one retry, persisted rotated tokens, safe `ApiFailure` mapping, and session-expiry callback.
- Back navigation uses `AppBackButton` fallback (`canPop ? pop : go`) on stack/detail/edit/add screens.
- Responsive onboarding avoids small-screen overflow (scrollable + adaptive sizing).
- Full English/Khmer ARB catalogs with parity test; all user-facing labels/validation/errors localized. The default locale is Khmer. `lib/core/l10n/food_localization.dart` resolves Khmer dish names (API `nameKm` plus fallbacks for the 24 seeded dishes) and maps them to bundled thumbnails in `lib/core/widgets/food_image.dart`; `assets/images/foods/` holds 24 credited 480×320 JPEGs. Date/time month-name formatting remains on `intl` default locale (see known issues).
- Drift caches first unfiltered public food page and per-user dashboard summary; private dashboard cache clears on logout/session expiry; public food cache supports offline search/detail fallback, including Khmer `nameKm` search.
- Removed obsolete template `test/widget_test.dart`; added deterministic fakes and 32 tests across core utilities, API client, repositories, settings, and app/routing flow (including default-Khmer catalog text and image asset rendering).

## Verified commands and outcomes

From `mobile/life_khmer`:

- `dart format lib test` completed.
- `flutter analyze` → `No issues found!`.
- `flutter test` → `All tests passed!` (32 tests).
- `flutter build apk --debug` → succeeded (`build/app/outputs/flutter-apk/app-debug.apk`).
- `flutter build linux --debug` → succeeded (`build/linux/x64/debug/bundle/life_khmer`).

From `backend/life-khmer-api` with Java 21:

- `./mvnw test` → 56 tests, 0 failures/errors/skips; Testcontainers PostgreSQL 17 applied Flyway `V1`–`V11` (11 migrations).

## Backend contract status used by Flutter

Implemented server endpoints now include local auth (`register`, `login`, `refresh`, `logout`, `logout-all`, `me`, `forgot-password`, `reset-password`), profile get/update, health measurement CRUD, public food list/detail + protected food create, meal CRUD + daily summary, dashboard summary/overview/guest-info, public health tips/app-info, medication CRUD + active + adherence logs, appointment CRUD/upcoming/cancel, symptom CRUD, and multipart food analysis analyze/get/list/confirm. Detailed coverage is in `docs/mobile/backend-api-integration-map.md`.

## Risks and remaining work

- No Firebase Auth/FCM, multi-account family invitations, weekly nutrition aggregation, food category filters, or real email delivery for password reset.
- AI analysis requires `OPENROUTER_API_KEY` and uses free-only `openrouter/free`; Cloudinary image URLs are best-effort/optional.
- Mobile lacks edit/detail surfaces for several existing backend CRUD endpoints and a scan history view.
- Offline caching is read-only fallback; writes and other authenticated lists need connectivity.
- Production deployment must replace dev credentials/CORS, enforce HTTPS, secure `JWT_SECRET`, disable reset-token logging, and decide whether SpringDoc endpoints remain exposed.
- No live device E2E/accessibility/load tests were run.
