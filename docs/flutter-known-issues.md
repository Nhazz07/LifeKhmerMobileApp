# Known issues and limitations

Last reviewed: 2026-12-22. These are current, intentionally scoped gaps rather than stale pre-implementation placeholders.

## Backend/product gaps

- **No Firebase Authentication/FCM**: the system uses local email/password JWT accounts only. Firebase Auth, social login, push notifications, device-token registration, and notification history do not exist. Do not add Firebase bearer tokens to this API.
- **Managed family profiles only**: owners can add/edit/remove family member profiles and log/view health measurements for them; there are no multi-account invitations, shared logins, or granular permissions yet.
- **Nutrition limitations**: summary is daily only (no weekly/monthly aggregate endpoint); no category filter/category field in the food response; catalog food creation is an authenticated backend endpoint with no mobile UI, while users can log custom foods with sugar/macros to their diary and set a daily sugar limit. Food responses include `nameKm` for seeded dishes and search matches English or Khmer names. Meal create/read/delete work; meal update exists on the server but has no mobile edit screen.
- **Password reset delivery is log-only**: `PasswordResetMailSender` logs reset notifications. Setting `PASSWORD_RESET_LOG_TOKEN=true` logs the reset token for local development; that must remain `false` in production. Configure a real mail provider before exposing password recovery to users.
- **AI scanner needs external configuration**: `POST /food-analysis/analyze` returns `503` when `OPENROUTER_API_KEY` is not set. The provider is OpenRouter (`https://openrouter.ai/api/v1`, free-only model `openrouter/free`); override with `AI_BASE_URL` and `OPENROUTER_MODEL` (paid model IDs are rejected/forced to `openrouter/free`). Free-model rate limits (`429`) return a clear retry message (about 20 requests/minute and 50/day). Cloudinary is optional; if unconfigured or upload fails, analysis proceeds without an image URL. AI nutrition values are estimates and the response includes a disclaimer; they are not medical advice.
- **No real notification scheduling**: medication schedules have free-text frequency and adherence logs, and appointments store a `reminderMinutesBefore` value, but no push/local notification scheduling is implemented. Nothing fires at reminder time.
- **Profile image upload/delete is missing**: profile responses expose `profileImageKey`, but there are no upload/delete endpoints or mobile picker flow.
- **No food category APIs**: the schema/seed may include categories, but current food endpoints expose only name/nutrient fields, search query, and pagination.

## Mobile coverage gaps

- **Partial CRUD UI**: mobile supports creating/listing/deleting measurements, logging/listing/deleting symptoms, creating/listing/deleting medications and recording taken logs, creating/listing/canceling appointments, listing/searching foods, and creating/listing/deleting meals. Mobile does not expose:
  - health measurement detail/edit (`GET`/`PUT /health/measurements/{id}`);
  - meal update (`PUT /nutrition/meals/{id}`);
  - medication detail/update (`GET`/`PUT /medications/{id}`, and the repository's `listActive` helper is not wired to a screen);
  - appointment detail/update/delete or the dedicated upcoming endpoint;
  - symptom detail/update;
  - food creation (`POST /nutrition/foods`);
  - food-analysis history/detail (`GET /food-analysis`, `GET /food-analysis/{id}`);
  - dashboard overview endpoint (`GET /dashboard/overview`).
- **Limited food images**: bundled thumbnails cover only the 24 seeded Cambodian dishes (mapped by dish name/aliases); custom or newly created foods show a generic restaurant icon. There is no food `imageUrl` API field or image upload flow.
- **Limited offline mode**: only the first unfiltered public food page (`page=0,size=100`) is cached in Drift for offline search by English or Khmer name, and the last per-user dashboard summary is cached. There are no offline writes, sync queue, conflict resolution, retry-after-reconnect flow, or cache-age indicator. Authenticated health/medications/appointments/symptoms/meal lists require network access.
- **Cached fallback is silent**: when network reads fail, cached foods/dashboard/profile data may be shown without visible freshness metadata.
- **Guest restrictions**: guests can browse public foods, health tips, guest info, and food details, but protected areas redirect to the auth-required sheet. Guest preferences (language/theme) persist locally; guest accounts are not server identities.
- **Localization formatting gap**: UI copy, validation, and errors use English/Khmer ARB resources, but date/time helper formatting uses `intl`'s default locale patterns; month names in formatted dates/times are not Khmer-localized.
- **No global connectivity integration**: `connectivity_plus` is a dependency, but offline behavior is driven by failed network requests rather than proactive connectivity state.
- **No image persistence**: scan uploads send selected bytes; there is no local scan history.

## Security and operational notes

- Development defaults: `.env.example` contains placeholder database credentials and example CORS origins. Production must set strong secrets, HTTPS, restricted CORS, and rotate `JWT_SECRET` (base64, 32+ bytes).
- Default Spring Boot dev setup enables SpringDoc endpoints (`/swagger-ui/**`, `/v3/api-docs`); disable or restrict them in production if not desired.
- A legacy `mobile/life_khmer/android/app/google-services.json` (project `lifekhmer-25e26`, package `com.example.life_khmer`) remains tracked even though no Firebase plugin/dependency or Gradle configuration uses it. Remove it or replace/restrict the key and application ID before a production release.
- Never commit `.env`, JWT secrets, Cloudinary/OpenRouter keys, or keystore files.
- Database-backed integration tests require Docker (Testcontainers uses `postgres:17-alpine`). Unit tests do not require a running database.

## Test coverage gaps

- No live-backend device/emulator E2E test, accessibility audit, or load/performance test is included.
- OpenRouter/Cloudinary calls are verified through unit tests/fakes rather than live credentials.
