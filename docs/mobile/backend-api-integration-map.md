# LifeKhmer mobile/backend integration map

Audited from Spring Boot controllers/DTOs and Flutter repositories on 2026-12-22. API listens on port `8090`; all paths below are relative to `/api/v1/` unless shown otherwise.

## Transport and envelope

- API base: `http://localhost:8090/api/v1/` locally; Android emulator default is `http://10.0.2.2:8090/api/v1/`, configurable with `--dart-define=API_BASE_URL=...` (must include trailing `/api/v1/`).
- Protected endpoints expect `Authorization: Bearer <application access JWT>`. Firebase ID tokens are not supported.
- Success response: `{ "success": true, "message": "...", "data": ... }`. Delete/cancel/logout operations return `204 No Content` with no body.
- Error response: `{ timestamp, status, error, message, path, validationErrors }`.
- Paginated list endpoints return Spring `Page` fields under `data` (`content`, `totalElements`, `totalPages`, `number`, `size`, etc.). The Flutter client requests `page=0,size=100` and paginates up to bounded page counts for list screens.
- Public access: `GET /nutrition/foods/**`, `GET /public/**`, `GET /dashboard/guest-info`, auth endpoints `POST /auth/register|login|refresh|logout|forgot-password|reset-password`, `OPTIONS /**`, Swagger/OpenAPI, and `/actuator/health`. All other routes require a valid access token.
- List sorting/pagination is server-controlled; client code should not assume ordering beyond what endpoints return.

## Implemented endpoints and mobile usage

| Module | Method and path | Auth | Request/response summary | Mobile use |
|---|---|---|---|---|
| Auth | `POST auth/register` | Public | Body `{fullName, email, password, dateOfBirth?}` → `201` `RegisterResponse`; then client logs in. | Register screen |
| Auth | `POST auth/login` | Public | Body `{email, password}` → tokens + basic profile (`userId`, `accountId`, `fullName`, `email`, `accessToken`, `refreshToken`, `tokenType`, `expiresIn`, timestamps). | Login screen; tokens stored securely, then `/auth/me` |
| Auth | `POST auth/refresh` | Public | Body `{refreshToken}` → rotated token/profile payload. | Automatic single-flight refresh interceptor |
| Auth | `POST auth/logout` | Public route | Body `{refreshToken}` → `204`. | Sign out (local cleanup continues on failure) |
| Auth | `POST auth/logout-all` | Protected | `204`; revokes all refresh tokens for current account. | Profile sign out all devices |
| Auth | `GET auth/me` | Protected | Current user/account profile (`userId`, `accountId`, name, email, profile fields, status, timestamps). | Session restore and login fetch |
| Auth | `POST auth/forgot-password` | Public | Body `{email}` → generic success message. | Forgot-password screen |
| Auth | `POST auth/reset-password` | Public | Body `{token, newPassword}` → success. | Reset-password screen |
| Profile | `GET accounts/me` | Protected | Profile response (`id`, `fullName`, `dateOfBirth`, `gender`, `heightCm`, `weightKg`, `preferredLanguage`, `profileImageKey`, `status`, timestamps). | Profile refresh with cached-user fallback |
| Profile | `PUT accounts/me` | Protected | Body `{fullName, dateOfBirth?, gender?, heightCm?, weightKg?, preferredLanguage}` → updated profile. | Edit profile; language sync |
| Dashboard | `GET dashboard/summary` | Protected | Personalized summary: greeting/profile, daily nutrition, target calories, latest measurements map, recent meals, active medications, upcoming appointments, totals. | Authenticated dashboard; cached per user |
| Dashboard | `GET dashboard/overview` | Protected | Overview DTO with profile, today's nutrition, health snapshot, recent meals/measurements, upcoming appointments, active medications. | Not currently called by mobile |
| Dashboard | `GET dashboard/guest-info` | Public | App name, tagline, feature list, call-to-action. | Guest dashboard |
| Public | `GET public/health-tips` | Public | List of tips with `id`, `title`, `titleKm`, `description`, `descriptionKm`, `category`. | Guest/authenticated dashboard tips |
| Public | `GET public/app-info` | Public | App metadata/version/supported languages/features. | Not currently called by mobile |
| Health | `POST health/measurements` | Protected | Body `{measurementType, value, secondaryValue?, unit, recordedAt, notes?}` → measurement. | Add measurement |
| Health | `GET health/measurements` | Protected | Query `type?`, `from?`, `to?`, `page=0`, `size=20` (capped at 100) → page of measurements. | Health list (pages of 100, optional type filter) |
| Health | `GET health/measurements/{id}` | Protected | Single measurement. | Not currently called by mobile |
| Health | `PUT health/measurements/{id}` | Protected | Same body as create → updated measurement. | No edit UI |
| Health | `DELETE health/measurements/{id}` | Protected | `204`. | Delete measurement |
| Nutrition foods | `POST nutrition/foods` | Protected | Body `{name, nameKm?, caloriesPer100g, proteinPer100g, carbohydratesPer100g, fatPer100g, sugarPer100g, fiberPer100g}` → food (`201`); globally catalogued. | Not currently called by mobile |
| Nutrition foods | `GET nutrition/foods` | Public | Query `query?`, `page=0`, `size=20` (max 100) → page of foods (`id`, `name`, `nameKm`, nutrient fields). `query` matches English normalized names or Khmer `nameKm`. | Catalog/search; first unfiltered page cached |
| Nutrition foods | `GET nutrition/foods/{id}` | Public | Single food including `nameKm`. | Food detail; cached fallback |
| Nutrition meals | `POST nutrition/meals` | Protected | Body `{foodId, mealType, portionGrams, consumedAt, notes?}` → meal with server-calculated nutrient totals. | Add meal |
| Nutrition meals | `GET nutrition/meals` | Protected | Query `from?`, `to?` (dates), `page=0`, `size=20` → page of meals. | Day diary (`from=to=day`, size 100) |
| Nutrition meals | `PUT nutrition/meals/{id}` | Protected | Same body as create → updated meal. | No edit UI |
| Nutrition meals | `DELETE nutrition/meals/{id}` | Protected | `204`. | Delete meal |
| Nutrition summary | `GET nutrition/summary` | Protected | Query `date?` (`YYYY-MM-DD`) → daily totals (`date`, calories, protein, carbohydrates, fat, sugar, fiber). | Daily summary for selected day; daily only |
| AI analysis | `POST food-analysis/analyze` | Protected | Multipart field `image` (JPEG/PNG/WebP, size capped by `UPLOAD_MAX_IMAGE_SIZE_BYTES`, default 5 MiB) → analysis with `id`, `imageUrl?`, `detectedFoodName`, `confidence`, `status`, `estimatedCalories`, `estimatedProtein`, `estimatedCarbohydrates`, `estimatedSugar`, `estimatedFat`, `suggestedPortionGrams`, `isEstimate`, `disclaimer`, `createdAt`. | Scanner upload |
| AI analysis | `GET food-analysis/{id}` | Protected | Owned analysis response. | Not currently called by mobile |
| AI analysis | `GET food-analysis` | Protected | Query `page=0`, `size=20` → page of owned analyses, newest first. | Not currently called by mobile |
| AI analysis | `POST food-analysis/{id}/confirm` | Protected | Body `{mealType, customFoodName?, portionGrams, consumedAt?, notes?}` → created meal (`201`). Ownership enforced on analysis. | Scanner confirmation into diary |
| Medications | `POST medications` | Protected | Body `{name, dosage, frequency, instructions?, startDate, endDate?, active?}` → medication (`201`). | Create medication |
| Medications | `GET medications` | Protected | Query `page=0`, `size=20` → page of medications. | Medication list |
| Medications | `GET medications/active` | Protected | List of active medications. | Repository helper exists; no screen invokes it directly |
| Medications | `GET medications/{id}` | Protected | Single medication. | Not currently called by mobile |
| Medications | `PUT medications/{id}` | Protected | Same body as create → updated medication. | No edit UI |
| Medications | `DELETE medications/{id}` | Protected | `204`. | Delete medication |
| Medication logs | `POST medications/logs` | Protected | Body `{medicationId, scheduledTime, takenAt?, status?, notes?}` → log (`201`). | Record taken (`status: TAKEN`) |
| Medication logs | `GET medications/logs` | Protected | Query `page=0`, `size=20` → page of logs. | Medication log history |
| Appointments | `POST appointments` | Protected | Body `{doctorName, healthcareFacility, appointmentTime, purpose, status?, notes?, reminderMinutesBefore?}` → appointment (`201`). | Create appointment (`status: SCHEDULED`) |
| Appointments | `GET appointments` | Protected | Query `page=0`, `size=20` → page of appointments. | Appointment list |
| Appointments | `GET appointments/upcoming` | Protected | List of upcoming appointments. | Not directly called by mobile (dashboard summary includes upcoming) |
| Appointments | `GET appointments/{id}` | Protected | Single appointment. | Not currently called by mobile |
| Appointments | `PUT appointments/{id}` | Protected | Same body as create → updated appointment. | No edit UI |
| Appointments | `PATCH appointments/{id}/cancel` | Protected | `204`. | Cancel appointment |
| Appointments | `DELETE appointments/{id}` | Protected | `204`. | Not currently called by mobile |
| Symptoms | `POST symptoms` | Protected | Body `{symptomName, severity (1–10), notes?, recordedAt}` → record (`201`). | Log symptom |
| Symptoms | `GET symptoms` | Protected | Query `page=0`, `size=20` → page of records. | Symptom history |
| Symptoms | `GET symptoms/{id}` | Protected | Single record. | Not currently called by mobile |
| Symptoms | `PUT symptoms/{id}` | Protected | Same body as create → updated record. | No edit UI |
| Symptoms | `DELETE symptoms/{id}` | Protected | `204`. | Delete symptom record |

## Request contracts and enums

### Auth and profile

`POST auth/login` returns access and refresh tokens; `expiresIn` is in milliseconds according to configured `JWT_EXPIRATION` (default `900000`). Store tokens securely; do not send `userId`/`accountId` to select resource owners.

`PUT accounts/me` accepts profile fields with validation constraints: `fullName` non-blank max 100; `dateOfBirth` past date; `gender` max 30 (e.g. `MALE`, `FEMALE`, `OTHER`); `heightCm` 30–300; `weightKg` 2–500; `preferredLanguage` non-blank max 10 (`en`/`km` used by app).

### Health measurements

`measurementType` enum: `WEIGHT`, `HEIGHT`, `TEMPERATURE`, `BLOOD_PRESSURE`, `HEART_RATE`, `OTHER`.

`POST/PUT health/measurements` body:

```json
{"measurementType":"WEIGHT","value":55.5,"secondaryValue":null,"unit":"kg","recordedAt":"2026-11-10T09:30:00","notes":"Optional"}
```

`recordedAt` must be past/present. For `BLOOD_PRESSURE`, `secondaryValue` is required; for other types it must be absent/null. Value constraints are 0.01–1000. The Flutter client supplies a default unit per type and sends local date-time strings without timezone offset.

### Nutrition

Food fields are per 100 g: `name` and all six nutrient values (`caloriesPer100g`, `proteinPer100g`, `carbohydratesPer100g`, `fatPer100g`, `sugarPer100g`, `fiberPer100g`) are required and non-negative. Optional `nameKm` (max 150) holds the Khmer display name; `V9` backfills it for the eight initial seeded Cambodian dishes, and `V11` seeds 16 more for 24 total. Food creation is global catalog data.

Meal create/update body:

```json
{"foodId":"UUID","mealType":"BREAKFAST","portionGrams":250,"consumedAt":"2026-11-10T08:00:00","notes":"Optional"}
```

`mealType` enum: `BREAKFAST`, `LUNCH`, `DINNER`, `SNACK`. Portion is 0.01–5000 g; `consumedAt` must be past/present. Server computes meal nutrient totals from the referenced food and portion. Confirm-analysis body additionally supports optional `customFoodName` (max 150) to label the confirmed meal; when omitted the detected food name is used.

Daily summary accepts optional `date` (`YYYY-MM-DD`); there is no weekly/monthly endpoint.

### Medications, appointments, symptoms

Medication: `name`, `dosage`, `frequency` required; `instructions?`, `startDate` required, `endDate?`, `active?`. Log: `medicationId` and `scheduledTime` required; `takenAt?`, `status?` (`TAKEN`, `MISSED`, `SKIPPED`), `notes?`.

Appointment: `doctorName`, `healthcareFacility`, `appointmentTime`, `purpose` required; `status?` (`SCHEDULED`, `COMPLETED`, `CANCELLED`), `notes?`, `reminderMinutesBefore?` (stored integer offset, no notification delivery). Flutter defaults to `reminderMinutesBefore: 30` in its form and `status: SCHEDULED` on create.

Symptom: `symptomName` required max 150, `severity` integer 1–10, `notes?` max 1000, `recordedAt` required. Flutter displays severity out of 10.

### AI food analysis

Analyze accepts multipart `image` only; allowed content types JPEG/PNG/WebP. Max bytes configured by `UPLOAD_MAX_IMAGE_SIZE_BYTES` (default 5 MiB; unit used by service). Requires `OPENROUTER_API_KEY` on backend or returns `503`; defaults use OpenRouter's OpenAI-compatible endpoint and the free-only model `openrouter/free` (override with `OPENROUTER_MODEL`; non-free model IDs are forced back to `openrouter/free`). OpenRouter `429` rate limits return `429` with a clear free-tier retry message. Fields include `estimatedSugar` plus the other estimate values and `disclaimer`; the client must show estimates as guidance, not diagnosis. Confirm scales `estimatedSugar` with the portion and creates a meal owned by the current user. Cloudinary stores image URL best-effort; if unavailable `imageUrl` may be null.

## Missing/not-yet-integrated capabilities

| Capability | Status |
|---|---|
| Firebase Auth/social login | Not implemented; local JWT only. |
| FCM/push notifications/device token registration | Not implemented; no local notification scheduling either. |
| Managed family members | `GET/POST /family-members`, `GET/PUT/DELETE /family-members/{id}`; per-member measurements via `health/measurements?familyMemberId=...`. No multi-account invitations. |
| Weekly/monthly nutrition aggregate | Not implemented; daily summary only. |
| Food category filtering | Not implemented in API responses (only free-text `query`). |
| Profile image upload/delete | Not implemented; profile response has `profileImageKey` only. |
| Real password-reset email delivery | Not implemented; logging sender only (`PASSWORD_RESET_LOG_TOKEN` must be false in production). |
| Mobile edit/detail screens for existing CRUD APIs | Not implemented for health edit, meal update, medication detail/update, appointment detail/update/delete, symptom detail/update, food creation, analysis history/detail, dashboard overview. |
| Full offline mutation/sync | Not implemented; only public food and dashboard read caches exist. |

## Verification

Backend tests: `./mvnw test` → 56 tests, 15 classes, 0 failures/errors; integration test runs Flyway `V1`–`V11` against Testcontainers PostgreSQL 17. Flutter tests cover envelope/error mapping, API refresh/retry, repository/cache paths, auth/routing flows, settings persistence (Khmer default), 24-dish localization/image assets, sugar parsing, multipart analysis/confirm, and ARB key parity.
