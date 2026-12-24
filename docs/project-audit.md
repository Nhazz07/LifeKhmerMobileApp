# LifeKhmer project audit

Date: 2026-12-22
Scope: backend (`backend/life-khmer-api`), mobile (`mobile/life_khmer`), PostgreSQL/Flyway schema, and external integrations.

## Executive summary

LifeKhmer is a full-stack personal health and nutrition app for Cambodian users. The previous 2026-11-11 audit identified a monolithic Flutter prototype, broken guest access, and missing backend modules. Those findings have been addressed in the current tree:

- Backend is a Spring Boot 4.1.2 / Java 21 modular monolith with local JWT authentication, ownership checks, and modules for accounts, health measurements, nutrition, dashboard, medications, appointments, symptoms, public content, and AI food analysis.
- PostgreSQL schema is managed by Flyway migrations `V1`–`V11`, including 24 seeded Cambodian foods with Khmer display names, sugar estimates in food analysis, and password-reset tokens.
- Flutter is a feature-first Riverpod/GoRouter/Dio/Drift app with onboarding, guest mode, non-dismissible auth gate, auth flows, dashboard, health, nutrition, scanner, medications, appointments, symptoms, profile, settings, theme, and English/Khmer localization (Khmer default).

Verification on 2026-12-22: backend `./mvnw test` passed 56 tests in 15 classes (including a Testcontainers PostgreSQL 17 integration test applying all 11 migrations); Flutter `flutter analyze` reported no issues and `flutter test` passed 32 tests. Debug builds for Android APK and Linux desktop were last verified on 2026-12-19.

## Backend status

### Architecture and configuration

- Package-by-feature modules under `com.lifekhmer`: `accounts`, `appointment`, `authentication`, `common`, `config`, `dashboard`, `foodanalysis`, `health`, `medication`, `nutrition`, `publicinfo`, `security`, `symptoms`.
- Server port `8090`; API prefix `/api/v1/`.
- `.env` loaded by `LifeKhmerApiApplication` using Dotenv; `.env.example` lists the actual variables consumed by `application.properties`.
- Flyway runs on startup with `ddl-auto=validate`; PostgreSQL is the database.
- Stateless security with `JwtAuthenticationFilter`, rest entry point/access-denied handlers, BCrypt passwords, SHA-256-hashed refresh tokens rotated on refresh, logout/logout-all revocation, and password reset tokens with expiry.
- Current-user identity is derived from the security context; services enforce per-user ownership for health, nutrition meals, medications/logs, appointments, symptoms, and food analyses.

### Implemented APIs

| Controller | Endpoints | Notes |
|---|---|---|
| `AuthController` | `POST /auth/register`, `/login`, `/refresh`, `/logout`, `/logout-all`, `GET /auth/me`, `POST /auth/forgot-password`, `/reset-password` | Local JWT only; recovery delivery currently logging sender. |
| `AccountController` | `GET/PUT /accounts/me` | Profile read/update; no image upload/delete. |
| `HealthMeasurementController` | `POST/GET /health/measurements`, `GET/PUT/DELETE /health/measurements/{id}` | Type/date filters, pagination; blood-pressure secondary value validation. |
| `NutritionController` | `POST /nutrition/foods`; `GET /nutrition/foods`, `/nutrition/foods/{id}`; `POST/GET /nutrition/meals`; `PUT/DELETE /nutrition/meals/{id}`; `GET /nutrition/summary` | Food GETs public; food POST and all meal/summary routes protected; daily summary only. Food responses include `nameKm`; search matches English normalized names and Khmer names. |
| `DashboardController` | `GET /dashboard/summary`, `/overview`, `/guest-info` | Guest info public; summary/overview protected. |
| `PublicContentController` | `GET /public/health-tips`, `/app-info` | Public English/Khmer health tips and app metadata. |
| `MedicationController` | `POST/GET /medications`, `GET /medications/active`, `GET/PUT/DELETE /medications/{id}`, `POST/GET /medications/logs` | Schedules and adherence log entries. |
| `AppointmentController` | `POST/GET /appointments`, `GET /appointments/upcoming`, `GET/PUT/DELETE /appointments/{id}`, `PATCH /appointments/{id}/cancel` | Reminder offset stored; no notification delivery. |
| `SymptomController` | `POST/GET /symptoms`, `GET/PUT/DELETE /symptoms/{id}` | Severity 1–10. |
| `FoodAnalysisController` | `POST /food-analysis/analyze`, `GET /food-analysis`, `GET /food-analysis/{id}`, `POST /food-analysis/{id}/confirm` | Multipart image analysis via OpenRouter OpenAI-compatible vision API (including `estimatedSugar`); optional Cloudinary image URL; explicit estimate/disclaimer fields. |

### Security posture

- Public access is restricted to auth entry/recovery routes, `GET /nutrition/foods/**`, `GET /public/**`, `GET /dashboard/guest-info`, Swagger/OpenAPI, and `/actuator/health`; OPTIONS is permitted. All other routes require authentication.
- Validation errors and unexpected exceptions are normalized by `GlobalExceptionHandler` to safe response payloads; integration tests assert no internal detail leaks.
- Production hardening still required: strong DB credentials, base64 `JWT_SECRET`, restricted CORS origins, HTTPS, disabling SpringDoc if undesired, and keeping `PASSWORD_RESET_LOG_TOKEN=false`.

### Database

Flyway migrations `V1`–`V11` create identity/accounts/refresh tokens, health measurements, nutrition foods/meals, medications/schedules/logs, appointments and symptoms, food analyses and items, seeded Cambodian foods (with Khmer names via `V9` and 16 additional dishes via `V11`, 24 total), food-analysis sugar (`V10`), and password reset tokens. Migration validation and full schema integration were verified by the Testcontainers test.

## Flutter status

### Architecture and delivered features

- `lib/core/network`: injected-Dio `ApiClient` with bearer attachment, single-flight refresh/retry, multipart upload, safe failure mapping, and session-expiry callback.
- `lib/core/local`: Drift database caching public foods and per-user dashboard payloads.
- `lib/core/storage`: secure token storage and SharedPreferences providers.
- `lib/app/router.dart`: shell with Dashboard, Health, Nutrition, Scanner, Profile tabs plus protected stack routes and pending-route resume.
- Onboarding, guest dashboard, guest food catalog/search/detail with Khmer dish names and bundled food images, auth-required modal sheet, login/register/forgot/reset password, logout/logout-all, and profile editing.
- Authenticated dashboard with today's nutrition, latest vitals, upcoming appointments, active medications, recent meals, quick actions, and charts.
- Health measurement add/list/delete with type-specific input and latest/trend presentation.
- Nutrition diary for a selected day with meals, daily summary, add/delete meal, and food catalog/detail (dishes show localized names and bundled images).
- AI food scanner: camera/gallery image selection, upload analysis, candidate display with estimate disclaimer, portion/meal-type confirmation into diary.
- Medication creation/list/delete, taken logging, and log history.
- Appointment creation/list/cancel.
- Symptom logging/list/delete with severity 1–10.
- Settings: language (Khmer default, English option), theme (system/light/dark), profile language sync, sign out, sign out all devices.
- Localization generated from matching English/Khmer ARB key sets, with Khmer food names from API `nameKm` and local mappings for seeded dishes in meals/dashboard; Material 3 emerald/mint light/dark theme.
- Shared widgets include loading/empty/error states and `AppBackButton` fallback navigation; stack screens avoid dead-end back behavior.

## Feature matrix

| Feature | Backend | Flutter | Database | Integration |
|---|---|---|---|---|
| Local auth + refresh + logout/all + password reset flow | Complete | Complete (recovery email delivery is log-only) | Complete (`V1`/`V9`) | Verified by tests; live UI uses local API |
| Onboarding + persisted guest exploration | Public endpoints complete | Complete | Preferences | Verified widget flow tests |
| Guest conversion gate/pending route resume | N/A | Complete | N/A | Verified widget flow tests |
| Profile view/edit | Complete | Complete (no image upload) | Complete | Covered repository/model tests |
| Dashboard summary/guest info/health tips | Complete | Complete | Complete | Cache fallback and widget flows tested |
| Health measurements | Complete CRUD | Add/list/delete + charts (no edit/detail) | Complete | API/repository tests; no edit UI |
| Food catalog/search/detail | Public reads complete (`nameKm` added) | Complete + offline cache + Khmer names/images | Complete + seed | Cache/search/detail tests |
| Nutrition diary + daily summary | Complete CRUD + daily summary | Create/list/delete + summary (no meal edit) | Complete | API/repository tests |
| AI food scanner | Complete analyze/get/list/confirm (includes sugar estimate) | Capture, analyze, confirm; no history UI | Complete | Multipart/confirm tests; requires `OPENROUTER_API_KEY` (free-only `openrouter/free`) |
| Medications + adherence logs | Complete CRUD/active/logs | Create/list/delete/log taken/logs | Complete | Repository/API tests; no reminder notification |
| Appointments | Complete CRUD/upcoming/cancel | Create/list/cancel | Complete | Repository/API tests |
| Symptoms | Complete CRUD | Add/list/delete | Complete | Repository/API tests |
| Localization | Public tips include `titleKm`/`descriptionKm`; foods include `nameKm` | ARB en/km complete, Khmer default | Food `name_km` column | ARB parity + food localization tests |
| Offline caching | N/A | Drift public foods + per-user dashboard | Local SQLite | Cache fallback tests |
| Notification scheduling | Not implemented | Not implemented | N/A | Out of scope |
| Firebase auth/FCM | Intentionally absent | Intentionally absent | N/A | Out of scope |
| Managed family health profiles | CRUD + per-member measurements complete | Add/edit/delete members, view/record measurements | `V14` | Integration tested |

## Open gaps / recommended follow-up

1. Add edit/detail screens for existing backend CRUD endpoints (measurement, meal, medication, appointment, symptom) and scan history; optionally expose food creation and dashboard overview.
2. Add category data/filtering and weekly/monthly nutrition summary contracts if required by product.
3. Implement real password-reset email delivery and remove development token logging.
4. Add push/local notification scheduling for medication and appointment reminders if required.
5. Expand offline mode with visible stale indicators, connectivity-driven UX, and any needed sync/conflict rules.
6. Add live E2E/device smoke tests and accessibility review before release.
7. Harden deployment: real secrets, HTTPS, CORS allowlist, SpringDoc exposure decision, monitoring/backups.

See `docs/flutter-known-issues.md` and `docs/mobile/backend-api-integration-map.md` for detailed endpoint contracts and limitations.
