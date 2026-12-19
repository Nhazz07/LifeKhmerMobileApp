# Flutter architecture

The Flutter app in `mobile/life_khmer` uses a feature-first layout with Riverpod state, GoRouter navigation, a shared Dio API client, local Drift/Preferences storage, and generated English/Khmer localizations.

## Directory structure

- `lib/main.dart`: bootstrap. Loads `SharedPreferences`, overrides `sharedPreferencesProvider`, and builds `MaterialApp.router` using theme, locale, and generated localizations.
- `lib/app/`: app theme, router, bottom-navigation shell, and auth gate service.
- `lib/core/`:
  - `config/app_config.dart`: `API_BASE_URL` dart-define with emulator default.
  - `network/`: `ApiClient`, `ApiFailure`, and `PageResult`.
  - `storage/`: `TokenStorage` (flutter_secure_storage), Riverpod providers for API/Dio/DB.
  - `local/app_database.dart`: Drift SQLite database (`cached_foods`, `cached_dashboards`) and generated `app_database.g.dart`.
  - `l10n/`: locale helpers, localized domain enum labels, and `food_localization.dart` (Khmer dish names plus bundled image lookup for seeded foods).
  - `utils/formatters.dart`: date/time/API formatting.
  - `widgets/app_widgets.dart`: shared cards, empty/error/loading states, and `AppBackButton` fallback navigation.
  - `widgets/food_image.dart`: `FoodImage` widget rendering bundled dish assets with a restaurant-icon fallback for unknown foods.
- `lib/features/<feature>/`: each feature owns `data/` repositories, `domain/` models, and `presentation/` screens/controllers.
- `lib/localization/arb/`: `app_en.arb` and `app_km.arb`; generated code lives in `lib/localization/generated/` (`l10n.yaml`).

Features implemented under `lib/features/`: `authentication`, `dashboard`, `health`, `nutrition`, `scan`, `medication`, `appointment`, `symptoms`, `profile`, and `settings`.

Screens depend on repositories/providers rather than constructing Dio clients directly. Protected providers check the authenticated auth state before calling protected endpoints.

## Authentication and guest state

`AuthController` (`lib/features/authentication/presentation/auth_controller.dart`) owns an `AuthState` with status `initializing | guest | authenticated | unauthenticated`, an optional `AppUser`, and onboarding state.

Startup (`_restoreSession`):

1. With no stored tokens, restore persisted guest mode if set; otherwise remain unauthenticated/onboarding.
2. With tokens, call `GET /auth/me`. Success marks onboarding seen and clears guest mode.
3. On unauthorized/forbidden, clear local session and tokens and fall back to persisted guest or unauthenticated.
4. On transient failure, use the locally cached user if present.

Auth transitions:

- Onboarding continues to guest (persisted) or login/register.
- Login/register persist access and refresh tokens in secure storage, cache the user, and mark onboarding seen. Screens do not manually navigate after successful auth; the router redirect is the single source of truth.
- Logout/all-device logout revoke tokens server-side when possible, clear local tokens and cached user, clear private dashboard cache, and reset state to unauthenticated. Local sign-out still completes if the server request fails.
- Refresh failure notifies `ApiClient.onSessionExpired`, which clears local session and private caches.

## Routing and protected routes

`lib/app/router.dart` uses GoRouter with `StatefulShellRoute.indexedStack` and five persistent tabs:

- `/` Dashboard
- `/health` Health measurements
- `/nutrition` Nutrition diary
- `/scan` AI food scanner
- `/profile` Profile

Stack routes include `/onboarding`, `/login`, `/register`, `/forgot-password`, `/reset-password`, `/auth-required`, `/health/add`, `/nutrition/catalog`, `/nutrition/diary`, `/nutrition/foods/:id`, `/nutrition/foods/:id/add`, `/medications`, `/appointments`, `/symptoms`, `/profile/edit`, and `/settings`.

Protected stack routes are guarded by the router redirect. An unauthenticated/guest user attempting one is sent to `/auth-required`, which records the intended location in `AuthGateService`. The auth-required screen is a bottom sheet wrapped in `PopScope(canPop: false)` so system back does not dismiss it; choosing guest clears the pending route. After successful login or register, the router redirect resumes the pending location once via `AuthGateService.consume()`.

Stack screens use `AppBackButton` with `context.canPop() ? context.pop() : context.go(fallback)` so direct/deep navigation never leaves a dead end. Dashboard quick actions use `push` for stack destinations and `go` for shell tabs.

## Networking

`ApiClient` (`lib/core/network/api_client.dart`) wraps a single injected Dio instance with `BaseOptions(baseUrl: AppConfig.apiBaseUrl, connect/receive/send timeouts)` and a request interceptor that attaches `Authorization: Bearer <accessToken>` unless a request is marked `skipAuth`.

Responses are unwrapped from the backend envelope `{ success, message, data }`. Successful HTTP responses with `success == false` are rejected; errors are normalized by `ApiFailure.from`, which maps Dio/HTTP failures to safe localized error keys/messages without leaking raw server payloads.

### Token refresh

When a non-auth request receives `401`, `ApiClient` performs one single-flight refresh on the same Dio client using `POST auth/refresh` with `skipAuth: true`, persists the rotated access/refresh tokens, and retries the original request once. Concurrent 401s share the in-flight refresh. Auth endpoints (`auth/login`, `auth/register`, `auth/refresh`, `auth/logout`, `auth/logout-all`, `auth/forgot-password`, `auth/reset-password`) are excluded from refresh attempts. If refresh fails, tokens are cleared, `onSessionExpired` is invoked, and the caller receives an `unauthorized` failure.

Multipart uploads use `ApiClient.postMultipart` for `food-analysis/analyze` with the selected image bytes and MIME type.

## Storage and offline behavior

- **Secure storage**: access and refresh JWTs (`flutter_secure_storage` via `TokenStorage`).
- **SharedPreferences**: `onboarding_seen`, `guest_mode`, cached user JSON, `app_language`, `app_theme_mode`.
- **Drift/SQLite**:
  - `cached_foods`: replaces the first unfiltered public food page (`page=0,size=100`) and supports offline text search and cached food detail lookup. Public cache is intentionally retained across auth changes.
  - `cached_dashboards`: per-user latest dashboard summary payload; cleared on logout/session expiry.
- Writes and user-specific lists remain network-only; there is no sync queue or offline mutation support.

## Localization, theme, and settings

- ARB catalogs exist for `en` and `km` and are generated with `flutter gen-l10n`. `docs/flutter-testing.md` notes key-parity tests. The default locale is Khmer (`SettingsController` falls back to `km` when no preference is stored).
- All user-facing UI labels, validation, errors, and domain enum labels go through generated localizations/ARB keys. A few numeric label expressions are composed from localized parts. Seeded Cambodian foods display Khmer names (`nameKm` from the API or local fallback aliases) and bundled images from `assets/images/foods/` (credits in `assets/images/foods/CREDITS.md`); unknown/custom foods fall back to the English name and a restaurant icon.
- `SettingsController` reads/writes language and theme (`system`, `light`, `dark`) in SharedPreferences; language changes sync `preferredLanguage` to the profile when authenticated, with local preference remaining effective if sync fails.
- Theme uses Material 3 with emerald/mint palette and adaptive light/dark surfaces.

## Navigation helpers

Shared widgets and states in `lib/core/widgets/app_widgets.dart` provide loading, empty, error/retry, stat cards, and fallback back navigation. `lib/core/l10n/domain_labels.dart` maps domain enums to localized labels.
