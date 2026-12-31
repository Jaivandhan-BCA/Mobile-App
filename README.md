# CareSync

> **Platforms:** Android & iOS (Flutter)  
> **Architecture:** Clean Architecture (feature-first)  
> **Flavors:** `dev`, `staging`, `prod`  
> **Status:** Foundation complete (no product features implemented yet)

---

## Overview

CareSync is a Flutter mobile application scaffolded for Android and iOS with production-ready foundations:

- **State Management & DI:** Riverpod (`flutter_riverpod`)
- **Routing:** GoRouter (`go_router`)
- **Backend Client:** Supabase (`supabase_flutter`) with secure Keystore/Keychain session storage
- **Local Database:** Drift (`drift` + `drift_flutter`) offline-first SQLite shell
- **Flavors:** Separate `dev`, `staging`, and `prod` configurations for Dart, Android, and iOS
- **Secure Configuration:** `--dart-define-from-file` JSON templates (`Source-Code/config/*.example.json`) + `flutter_secure_storage`
- **Error Handling & Logging:** Sealed `AppException`, `Failure`, `Result<T>`, global error hooks, and environment-aware `AppLogger`
- **Strict Linting:** `very_good_analysis` + strict Dart type checking
- **CI:** GitHub Actions workflow (`.github/workflows/ci.yml`) for format, analyze, codegen verification, tests, and Android/iOS flavor builds
- **Documentation:** [docs/architecture.md](docs/architecture.md)

---

## Repository Structure

```text
.
├── Source-Code/            # Flutter application (Android & iOS)
│   ├── config/             # Environment config templates (*.example.json)
│   ├── lib/                # Clean Architecture source code
│   └── test/               # Unit and widget tests
├── docs/
│   └── architecture.md     # Architecture, flavors, security & CI guide
├── .github/workflows/
│   └── ci.yml              # GitHub Actions CI pipeline
├── .agents/                # Commit progression changelog builder skill
├── setup/                  # Template setup scripts & workflow docs
├── apk/                    # Release build output folder
├── assets/                 # App screenshots & assets
└── CHANGELOG.md            # Two-commit progression history
```

---

## Quick Start

```powershell
cd Source-Code
flutter pub get
dart run build_runner build

# Optional: copy a config template and fill in your environment values
Copy-Item config\dev.example.json config\dev.json

# Run a flavor
flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=config/dev.json
flutter run --flavor staging -t lib/main_staging.dart --dart-define-from-file=config/staging.json
flutter run --flavor prod -t lib/main_prod.dart --dart-define-from-file=config/prod.json
```

---

## Verification Commands

```powershell
cd Source-Code
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos --fatal-warnings
flutter test
```

See [docs/architecture.md](docs/architecture.md) for full architecture and security guidelines, and [CHANGELOG.md](CHANGELOG.md) for the commit-by-commit progression history.
