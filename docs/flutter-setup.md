# Flutter setup

## Requirements

- Flutter 3.47.7 stable / Dart 3.13.5 (`pubspec.yaml` requires `sdk: ^3.13.5`)
- Java 21 for the backend and Maven wrapper (`./mvnw`). On this workstation: `JAVA_HOME=/usr/lib/jvm/java-21-temurin-jdk`
- PostgreSQL for normal backend runs; Docker for backend integration tests (Testcontainers uses `postgres:17-alpine`)
- Android SDK for `flutter build apk --debug`; Linux desktop toolchain for `flutter build linux --debug`

Example PATH for the verified local Flutter installation:

```bash
export PATH="$HOME/Downloads/flutter_linux_3.47.7-stable/flutter/bin:$PATH"
```

## 1. Start the backend

From `backend/life-khmer-api`:

```bash
cp .env.example .env
# Edit .env: set DB_PASSWORD and a strong base64 JWT_SECRET; optionally set AI_API_KEY/Cloudinary values.
./mvnw spring-boot:run
```

The API listens on `http://localhost:8090`; the mobile API base path is `/api/v1/`. Flyway applies migrations `V1`–`V9` automatically. `JWT_SECRET` is required and has no default; the database defaults in `application.properties` are development conveniences only.

Useful local URLs:

- API base: `http://localhost:8090/api/v1/`
- Health check: `http://localhost:8090/actuator/health`
- OpenAPI docs: `http://localhost:8090/swagger-ui/index.html` and `/v3/api-docs`

### Optional backend integrations

- **AI food analysis**: set `AI_API_KEY`. Without it, `POST /api/v1/food-analysis/analyze` returns `503` service unavailable.
- **Cloudinary image hosting**: set `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, and `CLOUDINARY_API_SECRET`. If unset or upload fails, analysis still completes without an image URL.
- **Password reset**: the current `PasswordResetMailSender` implementation only logs reset events. Set `PASSWORD_RESET_LOG_TOKEN=true` only for local development to log the reset token; never enable it in production. No real email delivery provider is configured yet.

All backend environment variables and defaults are listed in `backend/life-khmer-api/.env.example` and `src/main/resources/application.properties`.

## 2. Run the Flutter app

From `mobile/life_khmer`:

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8090/api/v1/
```

`http://10.0.2.2:8090/api/v1/` is the default and is the Android emulator route to the host machine. For Linux desktop or other local targets use `--dart-define=API_BASE_URL=http://localhost:8090/api/v1/` (keep `/api/v1/` as the Dio base path; endpoint paths are relative). A physical device must use an API URL reachable on the LAN; release builds must use HTTPS. Never point a device at `localhost` unless the server runs on that device.

The app starts with onboarding, then offers guest exploration or authentication. The default UI language is Khmer; users can switch to English in Settings. Guests can browse public content and the food catalog; protected actions redirect to `/auth-required`.

## 3. Regenerate code when contracts change

```bash
# After editing lib/localization/arb/app_en.arb or app_km.arb
flutter gen-l10n

# After changing Drift tables in lib/core/local/app_database.dart
dart run build_runner build --delete-conflicting-outputs
```

## 4. Build and verify

```bash
flutter analyze
flutter test
flutter build apk --debug
flutter build linux --debug
```

The debug APK is written to `build/app/outputs/flutter-apk/app-debug.apk`; the Linux debug bundle is under `build/linux/x64/debug/bundle/`.

For backend tests with Java 21:

```bash
./mvnw test
```

## Configuration notes

- The Flutter client uses local backend JWT authentication only. Firebase Auth/FCM is not configured or required.
- `API_BASE_URL` is the only mobile compile-time Dart define currently consumed (`lib/core/config/app_config.dart`).
- Never commit `.env`, tokens, API keys, or keystore secrets.
