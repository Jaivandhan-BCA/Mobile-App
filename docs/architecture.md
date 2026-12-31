# CareSync Architecture Documentation

This document describes the architectural foundation of **CareSync** (`Source-Code/`). No product features are implemented yet; this baseline establishes clean boundaries, flavors, secure configuration, error handling, local/remote infrastructure, strict linting, and CI.

---

## 1. Guiding Principles

- **Clean Architecture (feature-first):** Code is organized into shared `core/` infrastructure, app shell `app/`, and isolated `features/<feature>/` modules split into `data/`, `domain/`, and `presentation/` layers.
- **Unidirectional dependencies:** `presentation` → `domain` ← `data`. Domain code must remain pure Dart without Flutter, Supabase, or Drift imports.
- **Explicit error handling:** Data sources throw typed `AppException`s; repositories catch and map them to domain `Failure`s wrapped in `Result<T>` (`Success` / `Err`).
- **Fail-safe configuration:** No secrets are committed to Git. Runtime configuration is injected at build/run time via `--dart-define-from-file`.
- **Strict static quality:** Enforced locally and in CI via `very_good_analysis`, `strict-casts`, `strict-inference`, `strict-raw-types`, formatting checks, and tests.

---

## 2. Folder Structure (`Source-Code/lib/`)

```text
Source-Code/lib/
├── main_dev.dart                      # dev flavor entrypoint
├── main_staging.dart                  # staging flavor entrypoint
├── main_prod.dart                     # prod flavor entrypoint
├── main.dart                          # fallback delegating to APP_ENV (default: dev)
├── bootstrap.dart                     # shared startup, error hooks, ProviderScope
├── app/
│   ├── app.dart                       # CareSyncApp root (MaterialApp.router)
│   ├── router/
│   │   ├── app_router.dart            # Riverpod-provided GoRouter skeleton
│   │   └── app_routes.dart            # route path & name constants
│   └── theme/
│       └── app_theme.dart             # Material 3 light & dark themes
├── core/
│   ├── config/
│   │   ├── app_flavor.dart            # AppFlavor enum (dev, staging, prod)
│   │   ├── env_config.dart            # typed dart-define config + validation
│   │   └── secure_storage_service.dart# Android Keystore / iOS Keychain wrapper
│   ├── database/
│   │   ├── app_database.dart          # Drift database shell (no feature tables yet)
│   │   ├── app_database.g.dart        # generated Drift code
│   │   └── database_provider.dart     # singleton Riverpod provider
│   ├── error/
│   │   ├── app_exception.dart         # sealed data-layer exception hierarchy
│   │   ├── failure.dart               # sealed domain-layer failure hierarchy
│   │   ├── error_mapper.dart          # exception -> user-safe Failure mapping
│   │   ├── global_error_handler.dart  # FlutterError & PlatformDispatcher hooks
│   │   └── result.dart                # sealed Result<T> (Success / Err)
│   ├── logging/
│   │   └── app_logger.dart            # environment-aware logger wrapper
│   └── network/
│       └── supabase_provider.dart     # secure Supabase bootstrap & client provider
├── features/                          # future feature modules (empty for now)
│   └── .gitkeep
└── shared/
    ├── utils/.gitkeep
    └── widgets/.gitkeep
```

### Target Layout for Future Feature Modules

Each future feature should follow:

```text
lib/features/<feature_name>/
├── data/
│   ├── datasources/    # Drift DAOs & Supabase remote data sources
│   ├── models/         # DTOs with fromJson/toJson and mappers
│   └── repositories/   # concrete implementations returning Result<T>
├── domain/
│   ├── entities/       # pure Dart immutable models
│   ├── repositories/   # abstract repository interfaces
│   └── usecases/       # single-purpose business operations
└── presentation/
    ├── providers/      # Riverpod controllers / AsyncNotifiers
    ├── screens/        # route pages
    └── widgets/        # feature-specific UI components
```

---

## 3. Dependency Flow & State Management

```mermaid
flowchart LR
    UI["Presentation (Widgets / GoRouter)"] --> P["Riverpod Providers / Controllers"]
    P --> D["Domain (Entities / Use Cases / Interfaces)"]
    DATA["Data (Repositories / DTOs)"] --> D
    DATA --> SUPA["Supabase Client (Remote)"]
    DATA --> DRIFT["Drift Database (Local SQLite)"]
    DATA --> SEC["SecureStorageService (Keystore / Keychain)"]
```

- **Riverpod (`flutter_riverpod`)** handles both state management and dependency injection. `envConfigProvider`, `appLoggerProvider`, `secureStorageServiceProvider`, and `supabaseInitializedProvider` are overridden in `bootstrap()`.
- **GoRouter (`go_router`)** is provided via `appRouterProvider`, enabling reactive auth redirects and shell routes later without coupling widgets to navigation internals.
- **Supabase (`supabase_flutter`)** persists auth sessions using `SecureSupabaseLocalStorage` backed by `FlutterSecureStorage` instead of plaintext shared preferences. When credentials are omitted in `dev`/`staging`, initialization is safely skipped and logged.
- **Drift (`drift` + `drift_flutter`)** provides type-safe offline-first SQLite storage with `shareAcrossIsolates: true`. No feature tables exist yet (`schemaVersion = 1`).

---

## 4. Flavors (Android & iOS)

| Flavor | Android `applicationId` | iOS `PRODUCT_BUNDLE_IDENTIFIER` | Display Name | Entrypoint |
|---|---|---|---|---|
| `dev` | `com.caresync.app.dev` | `com.caresync.app.dev` | `CareSync Dev` | `lib/main_dev.dart` |
| `staging` | `com.caresync.app.staging` | `com.caresync.app.staging` | `CareSync Staging` | `lib/main_staging.dart` |
| `prod` | `com.caresync.app` | `com.caresync.app` | `CareSync` | `lib/main_prod.dart` |

- **Android:** Configured in `Source-Code/android/app/build.gradle.kts` under `flavorDimensions += "environment"` with `minSdk = 23`, `INTERNET` permission, and `android:allowBackup="false"` to protect sensitive local data.
- **iOS:** Configured with `Source-Code/ios/Flutter/{Dev,Staging,Prod}.xcconfig`, shared Xcode schemes (`dev`, `staging`, `prod`), `Info.plist` using `$(APP_DISPLAY_NAME)`, and flavor-suffixed build configurations (`Debug-*`, `Profile-*`, `Release-*`).

---

## 5. Secure Configuration

1. Copy the matching template inside `Source-Code/config/`:
   - `config/dev.example.json` → `config/dev.json`
   - `config/staging.example.json` → `config/staging.json`
   - `config/prod.example.json` → `config/prod.json`
2. Populate values locally or inject them via CI secrets. Real `config/*.json`, `.env*`, `local.properties`, and signing keystores are ignored by `Source-Code/.gitignore`.
3. Never place a Supabase `service_role` key in client code or JSON defines—only the public `anon` key paired with strict Row-Level Security (RLS) policies belongs on mobile clients.
4. `EnvConfig.ensureValidForProd()` enforces non-empty HTTPS `SUPABASE_URL` and non-empty `SUPABASE_ANON_KEY` in `prod` builds so misconfigured releases fail fast.

### Run Commands

```powershell
cd Source-Code

# Dev (with optional Supabase config)
flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=config/dev.json

# Staging
flutter run --flavor staging -t lib/main_staging.dart --dart-define-from-file=config/staging.json

# Prod (release)
flutter build apk --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=config/prod.json
```

---

## 6. Error Handling & Logging

- **Global hooks:** `bootstrap()` wraps app startup inside `runZonedGuarded` and installs `GlobalErrorHandler` for `FlutterError.onError` and `PlatformDispatcher.instance.onError`.
- **Typed boundaries:**
  - `AppException` (sealed): `NetworkException`, `ServerException`, `AuthException`, `StorageException`, `ValidationException`, `ConfigurationException`.
  - `Failure` (sealed, `Equatable`): `NetworkFailure`, `ServerFailure`, `AuthFailure`, `StorageFailure`, `ValidationFailure`, `ConfigurationFailure`, `UnexpectedFailure`.
  - `Result<T>` (sealed): `Success<T>` and `Err<T>` with `map`, `fold`, `dataOrNull`, and `failureOrNull`.
  - `mapExceptionToFailure`: maps `AppException`, Supabase `AuthException` / `PostgrestException`, `SocketException`, `TimeoutException`, and `FormatException` into safe domain failures.
- **Logging:** `AppLogger` wraps `package:logger` and disables output by default in `prod` unless `ENABLE_LOGGING=true` is explicitly passed. Avoid logging PII, tokens, or request bodies.

---

## 7. Linting & Code Quality

`Source-Code/analysis_options.yaml` extends `package:very_good_analysis/analysis_options.yaml` with:
- `strict-casts: true`
- `strict-inference: true`
- `strict-raw-types: true`
- `missing_required_param: error`, `missing_return: error`
- `always_use_package_imports: true`, `avoid_print: true`, `require_trailing_commas: true`, `unawaited_futures: true`, `use_build_context_synchronously: true`
- Exclusions for `**/*.g.dart`, `**/*.freezed.dart`, `build/**`, `android/**`, and `ios/**`.

---

## 8. Continuous Integration (`.github/workflows/ci.yml`)

1. **Format, Analyze & Test (`ubuntu-latest`):**
   - `flutter pub get`
   - `dart format --output=none --set-exit-if-changed lib test`
   - `flutter analyze --fatal-infos --fatal-warnings`
   - `dart run build_runner build` + drift check on generated Drift output
   - `flutter test --coverage`
2. **Android Matrix Build (`ubuntu-latest`):** builds debug APKs for `dev`, `staging`, and `prod`.
3. **iOS Matrix Build (`macos-latest`):** builds unsigned simulator apps for `dev`, `staging`, and `prod`.

---

## 9. Verification Notes

- Android & Dart checks (`flutter analyze`, `dart format`, `build_runner`, `flutter test`) run on Windows/Linux.
- iOS Xcode project schemes and `.xcconfig` files should be smoke-built on macOS (or via the `build_ios` GitHub Actions job) with `xcodebuild` / `flutter build ios --simulator --no-codesign`.
