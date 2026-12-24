# API integration

The mobile client talks to the Spring Boot API at `/api/v1/` using local JWT authentication. The base URL defaults to `http://10.0.2.2:8090/api/v1/` on Android (emulator host alias) and `http://localhost:8090/api/v1/` elsewhere. Override it at build/run time with `--dart-define=API_BASE_URL=...`, or at runtime via Login/Settings → Server URL (persisted in shared preferences and normalized to always end with `/api/v1/` or a trailing slash). Physical devices need a reachable LAN, `adb reverse`, or deployed HTTPS URL; production must use HTTPS. Firebase ID tokens are not supported by this backend.

## Transport and error behavior

- Protected endpoints require `Authorization: Bearer <accessToken>`.
- Success envelope: `{ "success": true, "message": "...", "data": ... }`.
- Error envelope: `{ "timestamp", "status", "error", "message", "path", "validationErrors" }`.
- Paginated lists return Spring `Page` data in `data` (`content`, `totalElements`, `totalPages`, `number`, etc.). `PageResult` parses content and infers the next-page flag from paging/total fields.
- `ApiClient` attaches bearer tokens via Dio interceptor and unwraps `data`.
- HTTP errors and `success: false` envelopes are mapped through `ApiFailure` to safe localized messages. Raw backend messages/payloads are not shown directly.
- A non-auth `401` triggers one shared refresh via `POST auth/refresh` (marked `skipAuth`), saves rotated tokens, and retries the original request once. If refresh fails, local tokens and private caches are cleared and the app transitions to unauthenticated/session-expired state.
- Auth requests are excluded from refresh retry; their `401` is surfaced as an API failure.

## Mobile-consumed endpoints

| Area | Method and path (relative to `/api/v1/`) | Auth | Mobile usage |
|---|---|---|---|
| Auth | `POST auth/register` | Public | Register form (`fullName`, `email`, `password`, optional `dateOfBirth`); then login. |
| Auth | `POST auth/login` | Public | Store returned access/refresh tokens, fetch `/auth/me`, cache user. |
| Auth | `POST auth/refresh` | Public | Automatic single-flight refresh interceptor. |
| Auth | `POST auth/logout` | Public route | Sends stored `refreshToken`; local sign-out continues if request fails. |
| Auth | `POST auth/logout-all` | Protected | Profile sign-out-all action; then local session/cache cleanup. |
| Auth | `GET auth/me` | Protected | Startup session restore and login profile fetch. |
| Auth | `POST auth/forgot-password` | Public | Forgot-password form sends `{ email }`. Response is deliberately generic. |
| Auth | `POST auth/reset-password` | Public | Reset form sends `{ token, newPassword }`. |
| Profile | `GET accounts/me` | Protected | Profile screen/refresh; falls back to cached user on read failure. |
| Profile | `PUT accounts/me` | Protected | Edit profile and settings language sync (`fullName`, `dateOfBirth`, `gender`, `heightCm`, `weightKg`, `preferredLanguage`). |
| Dashboard | `GET dashboard/summary` | Protected | Authenticated home metrics, recent meals, active medications, upcoming appointments, latest measurements; cached per user for fallback. |
| Dashboard | `GET dashboard/guest-info` | Public | Guest home info/features. |
| Public info | `GET public/health-tips` | Public | Guest/authenticated health tips with English and Khmer fields. |
| Health | `POST health/measurements` | Protected | Add measurement form (type, value, optional secondary value for blood pressure, unit, recordedAt, notes). |
| Health | `GET health/measurements` | Protected | Paginated history; mobile requests pages of 100 (up to 20 pages) with optional `type` filter. |
| Health | `DELETE health/measurements/{id}` | Protected | Delete measurement action. |
| Nutrition catalogue | `GET nutrition/foods` | Public | Paginated search/browse (`query`, `page`, `size=100`); matches English normalized names or Khmer `nameKm`; food responses include `nameKm` and per-100 g nutrients including `sugarPer100g`; first unfiltered page cached in Drift for offline browsing/search (both name fields). |
| Nutrition catalogue | `GET nutrition/foods/{id}` | Public | Food detail including `nameKm` and `sugarPer100g`; falls back to cached catalog item when available. |
| Nutrition diary | `POST nutrition/meals` | Protected | Add meal (`foodId`, `mealType`, `portionGrams`, `consumedAt`, optional `notes`). |
| Nutrition diary | `GET nutrition/meals` | Protected | Day diary query (`from`/`to` date, pagination). |
| Nutrition diary | `DELETE nutrition/meals/{id}` | Protected | Delete meal action. |
| Nutrition summary | `GET nutrition/summary` | Protected | Daily nutrient totals for selected date (`date=YYYY-MM-DD`); daily only. |
| AI food analysis | `POST food-analysis/analyze` | Protected | Multipart image upload (`image`); requires backend `OPENROUTER_API_KEY` using free-only `openrouter/free`; returns estimate fields including `estimatedSugar` and disclaimer. |
| AI food analysis | `POST food-analysis/{id}/confirm` | Protected | Confirm estimate into a meal (`mealType`, `portionGrams`, optional `customFoodName`, `consumedAt`, `notes`). |
| Medications | `POST medications`, `GET medications`, `DELETE medications/{id}` | Protected | Create schedule, list all, and delete. (`GET medications/active` exists and has a repository helper but is not wired to a screen; the dashboard's active list comes from `/dashboard/summary`.) |
| Medication logs | `POST medications/logs`, `GET medications/logs` | Protected | Record taken log (`medicationId`, `scheduledTime`, `takenAt`, `status: TAKEN`) and list logs. |
| Appointments | `POST appointments`, `GET appointments`, `PATCH appointments/{id}/cancel` | Protected | Create appointment, list all (dashboard uses upcoming), cancel. |
| Symptoms | `POST symptoms`, `GET symptoms`, `DELETE symptoms/{id}` | Protected | Log symptom with severity 1–10, list history, delete. |

Additional backend endpoints that exist but are not currently invoked by the mobile UI:

- Health: `GET /health/measurements/{id}`, `PUT /health/measurements/{id}`.
- Nutrition: `POST /nutrition/foods`, `PUT /nutrition/meals/{id}`.
- Medications: `GET /medications/active` (repository helper only), `GET /medications/{id}`, `PUT /medications/{id}`.
- Appointments: `GET /appointments/upcoming`, `GET /appointments/{id}`, `PUT /appointments/{id}`, `DELETE /appointments/{id}`.
- Symptoms: `GET /symptoms/{id}`, `PUT /symptoms/{id}`.
- AI analysis: `GET /food-analysis`, `GET /food-analysis/{id}`.
- Dashboard/public: `GET /dashboard/overview`, `GET /public/app-info`.

## Contracts

All request/response field details and validation rules are documented in [the integration map](mobile/backend-api-integration-map.md). Key enums:

- `MeasurementType`: `WEIGHT`, `HEIGHT`, `TEMPERATURE`, `BLOOD_PRESSURE`, `HEART_RATE`, `OTHER`.
- `MealType`: `BREAKFAST`, `LUNCH`, `DINNER`, `SNACK`.
- `MeasurementRequest` requires `secondaryValue` for `BLOOD_PRESSURE` and expects it absent/null for other types.
- Medication log status values include `TAKEN`, `MISSED`, `SKIPPED`; mobile records `TAKEN`.
- Appointment status values include `SCHEDULED`, `COMPLETED`, `CANCELLED`; mobile creates `SCHEDULED` and cancels via the cancel endpoint.

## Auth, ownership, and security expectations

- The server derives the current user from the JWT; clients never send a user ID to access another user's records. Resource ownership is enforced by backend services/repositories.
- Never log tokens or passwords. Access/refresh tokens live in Flutter secure storage; cached user JSON and settings live in SharedPreferences; tokens are excluded from preferences.
- Public endpoints are limited to GET food catalog/detail, public content, guest dashboard info, and listed auth endpoints. Everything else requires a valid access token.
- Production deployment must replace development DB credentials and CORS origins, use HTTPS, rotate `JWT_SECRET`, and keep `PASSWORD_RESET_LOG_TOKEN=false`.

## Offline behavior

- Public food catalog: first unfiltered page (`size=100`) cached in Drift; offline search filters cached English and Khmer names and cached detail can satisfy by ID. Unauthorized/forbidden errors do not fall back to cache.
- Dashboard: latest `/dashboard/summary` cached per user in Drift; network errors (except unauthorized/forbidden) fall back to the cached summary.
- Profile: read failures fall back to the auth controller's cached user.
- No offline writes, sync queue, or stale-data banner exists; authenticated lists other than dashboard require network.
