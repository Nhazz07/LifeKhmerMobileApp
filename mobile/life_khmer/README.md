# LifeKhmer mobile app (`life_khmer`)

Flutter client for the LifeKhmer personal health tracking and smart nutrition application. Runs against the Spring Boot API in `../../backend/life-khmer-api`.

## Features

- Onboarding with persisted guest mode and authenticated local-JWT flows (register, login, refresh, logout/logout-all, forgot/reset password).
- Non-dismissible guest conversion sheet that preserves the requested protected route and resumes it after login.
- Authenticated dashboard with daily nutrition, latest vitals, recent meals, active medications, upcoming appointments, health tips, and quick actions.
- Health measurement tracking (add/list/delete, type-specific fields, charts/trends).
- Cambodian food catalog search/details with Khmer dish names and bundled dish images, daily nutrition diary, meal logging, and daily nutrient summary.
- AI food image scanner with camera/gallery selection, analysis estimates/disclaimer, and confirmation into the diary.
- Medication schedules/adherence logs, doctor appointments, and symptom diary.
- Profile editing, language (Khmer default, English option), theme (system/light/dark), and sign-out settings.
- Limited offline read fallback via Drift: cached public food catalog and per-user dashboard summary.
- Feature-first Riverpod architecture with GoRouter, Dio, secure token storage, and ARB localization.

## Run

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8090/api/v1/
```

Start the backend on port `8090` first (see `docs/flutter-setup.md`). Use `http://localhost:8090/api/v1/` for Linux desktop; physical devices need a reachable API URL (HTTPS in production). The base URL must include `/api/v1/`.

## Verify

```bash
flutter analyze
flutter test
flutter build apk --debug
flutter build linux --debug
```

Verified on 2026-12-22: analyze clean, 32 tests passed. Android debug APK and Linux debug bundle were last verified on 2026-12-19.

## Regenerate generated files

```bash
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
```

## Documentation

See `../../docs/` for setup, architecture, API integration, testing, known issues, and the mobile/backend integration map. Detailed limitations (no Firebase/FCM, notification scheduling, family sharing, real reset email, offline writes, or edit screens for some CRUD APIs) are tracked in `../../docs/flutter-known-issues.md`.
