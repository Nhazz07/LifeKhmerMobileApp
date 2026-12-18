# LifeKhmer documentation

Current implementation and operations documentation for the LifeKhmer full-stack app. Verified on 2026-12-18.

## Documents

- [Flutter setup](flutter-setup.md): environment, backend configuration, mobile run and build instructions.
- [Flutter architecture](flutter-architecture.md): feature-first structure, state, routing, networking, storage, and localization.
- [Flutter API integration](flutter-api-integration.md): base URL, JWT refresh/session behavior, and endpoint coverage.
- [Flutter testing](flutter-testing.md): verified checks and what the test suite covers.
- [Flutter known issues](flutter-known-issues.md): remaining product, integration, and operational limitations.
- [Flutter implementation audit](flutter-audit-report.md): current-state audit with verification evidence.
- [Project audit](project-audit.md): full-stack status snapshot and resolved audit findings.
- [Mobile/backend API integration map](mobile/backend-api-integration-map.md): request/response contracts and API coverage matrix.

## Repository layout

- `backend/life-khmer-api`: Spring Boot 4.1.2 / Java 21 REST API on port `8090`, PostgreSQL + Flyway (`V1`–`V8`).
- `mobile/life_khmer`: Flutter 3.47.7 / Dart 3.13.5 client using Riverpod, GoRouter, Dio, Drift, and generated ARB localizations.

## Current verification

Run from `mobile/life_khmer`:

```bash
flutter analyze
flutter test
flutter build apk --debug
flutter build linux --debug
```

Run from `backend/life-khmer-api` with Java 21:

```bash
./mvnw test
```

Latest verified results: Flutter analyze clean, 26 Flutter tests passed, debug APK and Linux builds succeeded, and backend 56 tests across 15 test classes passed with Docker/Testcontainers PostgreSQL 17.
