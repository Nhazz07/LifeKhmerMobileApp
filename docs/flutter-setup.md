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
# Edit .env: set DB_PASSWORD and a strong base64 JWT_SECRET; set OPENROUTER_API_KEY (and optionally OPENROUTER_MODEL=openrouter/free)/Cloudinary values.
./mvnw spring-boot:run
```

The API listens on `http://localhost:8090`; the mobile API base path is `/api/v1/`. Flyway applies migrations `V1`–`V12` automatically. `JWT_SECRET` is required and has no default; the database defaults in `application.properties` are development conveniences only.

Useful local URLs:

- API base: `http://localhost:8090/api/v1/`
- Health check: `http://localhost:8090/actuator/health`
- OpenAPI docs: `http://localhost:8090/swagger-ui/index.html` and `/v3/api-docs`

### Optional backend integrations

- **AI food analysis (OpenRouter, free models only)**: set `OPENROUTER_API_KEY`. Defaults use the OpenAI-compatible OpenRouter endpoint `https://openrouter.ai/api/v1` and model `openrouter/free`; override with `OPENROUTER_MODEL` only using `openrouter/free` or a `:free` model ID (non-free IDs are forced back to `openrouter/free`). Optional: `AI_BASE_URL`, `AI_HTTP_REFERER`, `AI_APP_TITLE`. OpenRouter free-tier rate limits return HTTP `429` with a clear message. Without a key, `POST /api/v1/food-analysis/analyze` returns `503` service unavailable.
- **Cloudinary image hosting**: set `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, and `CLOUDINARY_API_SECRET`. If unset or upload fails, analysis still completes without an image URL.
- **Password reset**: the current `PasswordResetMailSender` implementation only logs reset events. Set `PASSWORD_RESET_LOG_TOKEN=true` only for local development to log the reset token; never enable it in production. No real email delivery provider is configured yet.

All backend environment variables and defaults are listed in `backend/life-khmer-api/.env.example` and `src/main/resources/application.properties`.

## 2. Run the Flutter app

From `mobile/life_khmer`:

```bash
flutter pub get
flutter run
```

Without configuration, an Android build defaults to `http://10.0.2.2:8090/api/v1/` (the Android emulator route to the host machine) and every other platform defaults to `http://localhost:8090/api/v1/`. Override the default at build time with `--dart-define=API_BASE_URL=...` (keep `/api/v1/` as the path; endpoint paths are relative), or change it at runtime in the app: tap the server icon on the Login screen or open Settings → Server → Server URL. The saved URL is persisted on the device and takes precedence over the build default.

- **Android emulator:** use the default `http://10.0.2.2:8090/api/v1/`.
- **Physical Android over USB:** enable USB debugging, connect the phone, run `adb reverse tcp:8090 tcp:8090` on the computer, then set the in-app Server URL to `http://127.0.0.1:8090/api/v1/` (or build with `--dart-define=API_BASE_URL=http://127.0.0.1:8090/api/v1/`). `adb reverse` only works while USB is connected.
- **Physical Android on Wi-Fi:** find the computer's LAN IP (for example with `hostname -I`), make sure port `8090` is allowed through the firewall, and set the Server URL to `http://<LAN-IP>:8090/api/v1/`.
- **Linux desktop or web:** the default `http://localhost:8090/api/v1/` works. For web, add the browser origin to `CORS_ALLOWED_ORIGINS` on the backend.
- **Deployed backend:** set the Server URL or `API_BASE_URL` to its HTTPS address, for example `https://api.example.com/api/v1/`.

Debug and profile Android builds permit cleartext HTTP for local development (`android/app/src/debug` and `android/app/src/profile` manifests). Release builds block cleartext HTTP, so production must use HTTPS.

### Install on a physical phone over USB

```bash
flutter devices
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

You can also use `flutter install -d <device-id>`. After installing, open the app, tap the server icon on the Login screen, and enter the reachable backend URL described above. For a release install pointed at a deployed HTTPS backend:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com/api/v1/
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Deploy the backend

The API can run anywhere that provides Java 21 (or Docker) and PostgreSQL. Set `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, a base64 `JWT_SECRET` of at least 32 bytes, `JWT_EXPIRATION`, `JWT_REFRESH_TOKEN`, and `CORS_ALLOWED_ORIGINS`; optional keys (including `OPENROUTER_API_KEY`/`OPENROUTER_MODEL`) are documented in `.env.example`. Flyway migrations `V1`–`V14` run on startup. The server listens on `PORT` when set (default `8090`). The root `Dockerfile` builds the executable jar and runs it with Java 21; it does not bundle `.env`, so configure secrets through the hosting platform's environment variables.

For a self-contained local Docker deployment (PostgreSQL + API):

```bash
cd backend/life-khmer-api
cp .env.example .env  # then replace JWT_SECRET and any other needed values
docker compose -f infrastructure/docker/docker-compose.yml up --build -d
curl http://localhost:8090/actuator/health
```

The Compose file loads `backend/life-khmer-api/.env` into the API container and overrides the database settings to use the bundled PostgreSQL service. Set `API_PORT` or `POSTGRES_PORT` if `8090` or `5432` are already in use on the host.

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
