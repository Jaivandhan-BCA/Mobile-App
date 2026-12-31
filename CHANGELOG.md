# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

---

## [ce7125f] - 2026-12-31 14:37:00 IST

- **Progression**: `4946c7c` --> `391df36` --> `ce7125f`
- **Old Commit Hash**: `4946c7c` (changelog commit: `391df36`)
- **New Commit Hash**: `ce7125f`
- **Timestamp (IST)**: `2026-12-31 14:37:00 IST`
- **Commit Message**: `feat(caregivers): add caregivers screen, accept invitation screen, routes and tests`

### Progression Summary
Added CaregiverTeamController, CaregiversScreen (invite dialog, role updates, recipient assignments, access removal), and AcceptInvitationScreen.
Wired /caregivers and /accept-invitation routes in app_router.dart and linked from MoreTabScreen.
Added unit and widget tests in caregiver_management_test.dart; all 28 tests and flutter analyze pass.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [4946c7c] - 2026-12-31 14:36:00 IST

- **Progression**: `c682eb1` --> `31bba54` --> `4946c7c`
- **Old Commit Hash**: `c682eb1` (changelog commit: `31bba54`)
- **New Commit Hash**: `4946c7c`
- **Timestamp (IST)**: `2026-12-31 14:36:00 IST`
- **Commit Message**: `feat(caregivers): add caregiver domain, permissions and supabase repository`

### Progression Summary
Added CaregiverMember, CaregiverInvitation, CaregiverPermissions, and CaregiverRepository domain contracts.
Added SupabaseCaregiverDataSource and SupabaseCaregiverRepository wrapping invitation RPCs, recipient assignments, and access revocation.
Enforced last-admin protection and deep-link token extraction in CaregiverPermissions.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [c682eb1] - 2026-12-31 14:33:00 IST

- **Progression**: `a2f3b2a` --> `8f25ea0` --> `c682eb1`
- **Old Commit Hash**: `a2f3b2a` (changelog commit: `8f25ea0`)
- **New Commit Hash**: `c682eb1`
- **Timestamp (IST)**: `2026-12-31 14:33:00 IST`
- **Commit Message**: `feat(db): add caregiver invitations, recipient assignments and access revocation RPCs`

### Progression Summary
Added household_invitations and recipient_assignments tables with SHA-256 token hashing, audit triggers, and RLS policies.
Added create_household_invitation, accept_household_invitation, and revoke_caregiver_access security-definer RPCs.
Added pgTAP test suite 04_caregiver_invitations_test.sql verifying invitation acceptance, assignments, and admin-only permissions.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [a2f3b2a] - 2026-12-31 13:31:00 IST

- **Progression**: `c1754d6` --> `1754135` --> `a2f3b2a`
- **Old Commit Hash**: `c1754d6` (changelog commit: `1754135`)
- **New Commit Hash**: `a2f3b2a`
- **Timestamp (IST)**: `2026-12-31 13:31:00 IST`
- **Commit Message**: `feat(router): wire StatefulShellRoute tabs and add shell widget tests`

### Progression Summary
Updated AppRoutes and appRouterProvider to host the 5-tab StatefulShellRoute.indexedStack and /notifications route.
Updated widget_test.dart and added app_shell_test.dart verifying 5-tab switching, responsive NavigationRail, recipient selection, and notifications.
Verified dart format, flutter analyze --fatal-infos --fatal-warnings, and all 22 tests pass.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [c1754d6] - 2026-12-31 13:30:00 IST

- **Progression**: `5e5159f` --> `30e71a7` --> `c1754d6`
- **Old Commit Hash**: `5e5159f` (changelog commit: `30e71a7`)
- **New Commit Hash**: `c1754d6`
- **Timestamp (IST)**: `2026-12-31 13:30:00 IST`
- **Commit Message**: `feat(shell): add 5-tab responsive shell, recipient selector and notifications`

### Progression Summary
Added CareRecipientSummary and AppNotification domain models plus Riverpod shell_providers.
Added ResponsiveScaffoldShell adapting between bottom NavigationBar (<600px) and NavigationRail (>=600px) for Home, Tasks, Handover, Notes, and More.
Added RecipientSelectorButton/sheet, NotificationsScreen with unread badge/mark-read, and all 5 tab screens.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [5e5159f] - 2026-12-31 13:27:00 IST

- **Progression**: `3f67ab0` --> `bf22bbf` --> `5e5159f`
- **Old Commit Hash**: `3f67ab0` (changelog commit: `bf22bbf`)
- **New Commit Hash**: `5e5159f`
- **Timestamp (IST)**: `2026-12-31 13:27:00 IST`
- **Commit Message**: `feat(auth): add auth screens, role guard, gorouter redirects and tests`

### Progression Summary
Added LoginScreen, RegisterScreen, EmailVerificationScreen, ForgotPasswordScreen, ResetPasswordScreen, AppLockScreen, UnauthorizedScreen, and RoleGuard.
Wired reactive GoRouter auth/verification/recovery/lock/authorization redirects and CareSyncApp lifecycle locking.
Added unit and widget tests for auth flows, role authorization, and App Lock; all 19 tests and flutter analyze pass.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [3f67ab0] - 2026-12-31 13:26:00 IST

- **Progression**: `b838f70` --> `771519f` --> `3f67ab0`
- **Old Commit Hash**: `b838f70` (changelog commit: `771519f`)
- **New Commit Hash**: `3f67ab0`
- **Timestamp (IST)**: `2026-12-31 13:26:00 IST`
- **Commit Message**: `feat(auth): add domain entities, repository, supabase datasource and app lock`

### Progression Summary
Added AppRole (admin, caregiver, familyMember, viewer), AuthUser, AuthState, AuthorizationPolicy, and AuthRepository.
Added SupabaseAuthDataSource and SupabaseAuthRepository for signUp, signIn, signOut, verification, and password reset.
Added AppLockService with salted SHA-256 PIN storage in SecureStorageService and local_auth biometric support.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [b838f70] - 2026-12-31 13:25:00 IST

- **Progression**: `91a3815` --> `7a94de6` --> `b838f70`
- **Old Commit Hash**: `91a3815` (changelog commit: `7a94de6`)
- **New Commit Hash**: `b838f70`
- **Timestamp (IST)**: `2026-12-31 13:25:00 IST`
- **Commit Message**: `chore(deps): add crypto and local_auth and update lint config`

### Progression Summary
Added crypto and local_auth dependencies to Source-Code/pubspec.yaml for salted PIN hashing and biometric unlock.
Updated Source-Code/analysis_options.yaml to allow named-parameter assignment to private fields cleanly.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [91a3815] - 2026-12-31 13:20:00 IST

- **Progression**: `531c198` --> `a05a9fd` --> `91a3815`
- **Old Commit Hash**: `531c198` (changelog commit: `a05a9fd`)
- **New Commit Hash**: `91a3815`
- **Timestamp (IST)**: `2026-12-31 13:20:00 IST`
- **Commit Message**: `test(db): add pgTAP database tests, seed data, docs and CI job`

### Progression Summary
Added pgTAP test suites verifying schema/FKs/RLS flags, household isolation, versioning conflicts, audit logs, and immutable handovers.
Added local development seed data (supabase/seed.sql) and schema/security documentation (docs/database.md).
Added database_tests job to .github/workflows/ci.yml to run supabase db reset and supabase test db in CI.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [531c198] - 2026-12-31 13:18:00 IST

- **Progression**: `98103a5` --> `362ca55` --> `531c198`
- **Old Commit Hash**: `98103a5` (changelog commit: `362ca55`)
- **New Commit Hash**: `531c198`
- **Timestamp (IST)**: `2026-12-31 13:18:00 IST`
- **Commit Message**: `feat(db): add versioning, immutable handover snapshots, audit logs and RLS`

### Progression Summary
Added optimistic row versioning (bump_row_version) across all mutable CareSync tables with SQLSTATE 40001 conflict detection.
Added immutable handover_snapshots with monotonic per-household numbering, previous_snapshot_id linking, SHA-256 checksums, and atomic RPC.
Added immutable audit_logs with automatic INSERT/UPDATE/DELETE capture triggers across all domain tables.
Enabled strict RLS and household isolation policies with security-definer membership and role helpers.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [98103a5] - 2026-12-31 13:15:00 IST

- **Progression**: `24327bb` --> `b055e85` --> `98103a5`
- **Old Commit Hash**: `24327bb` (changelog commit: `b055e85`)
- **New Commit Hash**: `98103a5`
- **Timestamp (IST)**: `2026-12-31 13:15:00 IST`
- **Commit Message**: `feat(db): add supabase config and core caresync schema migrations`

### Progression Summary
Added supabase/config.toml and initial PostgreSQL migrations for extensions, custom enums, and updated_at helpers.
Created profiles, households, household_members, and care_recipients tables with foreign keys and auth signup/owner triggers.
Created care_tasks, observations, medications, medication_logs, and appointments tables with tenant-scoped partial indexes.

### Keylogger Report
Keylogger log files exist in `setup/keylogger/Windows/logs/`.
Their contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
Untracked log files were excluded from Git staging and commits.

---

## [24327bb] - 2026-12-31 13:04:00 IST

- **Progression**: `fa8b641` --> `4b51b9f` --> `24327bb`
- **Old Commit Hash**: `fa8b641` (changelog commit: `4b51b9f`)
- **New Commit Hash**: `24327bb`
- **Timestamp (IST)**: `2026-12-31 13:04:00 IST`
- **Commit Message**: `docs(ci): add architecture documentation, README and GitHub Actions CI`

### Progression Summary
Added GitHub Actions CI workflow (.github/workflows/ci.yml) for format, analyze, Drift codegen check, tests, and Android/iOS flavor builds.
Added docs/architecture.md documenting Clean Architecture boundaries, flavors, secure config, error handling, and CI.
Updated root README.md with CareSync foundation overview, structure, and verification commands.

### Keylogger Report
A keylogger log file (`setup/keylogger/Windows/logs/2026-12-31__12-12-46.log`) exists in the workspace.
Its contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
The untracked log file was excluded from Git staging and commits.

---

## [fa8b641] - 2026-12-31 13:03:00 IST

- **Progression**: `82e3b15` --> `846e6d2` --> `fa8b641`
- **Old Commit Hash**: `82e3b15` (changelog commit: `846e6d2`)
- **New Commit Hash**: `fa8b641`
- **Timestamp (IST)**: `2026-12-31 13:03:00 IST`
- **Commit Message**: `test(core): add unit and widget tests and fix strict lints`

### Progression Summary
Added unit tests for AppFlavor, EnvConfig, Result<T>, and mapExceptionToFailure plus CareSyncApp widget test.
Sorted pubspec.yaml dependencies, updated Supabase initialization to publishableKey, and resolved all analyzer info notices.
Verified dart format, flutter analyze --fatal-infos --fatal-warnings, and all 10 tests pass.

### Keylogger Report
A keylogger log file (`setup/keylogger/Windows/logs/2026-12-31__12-12-46.log`) exists in the workspace.
Its contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
The untracked log file was excluded from Git staging and commits.

---

## [82e3b15] - 2026-12-31 12:57:00 IST

- **Progression**: `262a876` --> `919d685` --> `82e3b15`
- **Old Commit Hash**: `262a876` (changelog commit: `919d685`)
- **New Commit Hash**: `82e3b15`
- **Timestamp (IST)**: `2026-12-31 12:57:00 IST`
- **Commit Message**: `feat(app): add riverpod bootstrap, gorouter shell, theme and flavor entrypoints`

### Progression Summary
Added CareSyncApp root widget with Riverpod ProviderScope, GoRouter skeleton, and Material 3 light/dark themes.
Added shared bootstrap() wiring EnvConfig, AppLogger, GlobalErrorHandler, SecureStorageService, and Supabase.
Added main_dev.dart, main_staging.dart, and main_prod.dart entrypoints plus empty features/ and shared/ placeholders.

### Keylogger Report
A keylogger log file (`setup/keylogger/Windows/logs/2026-12-31__12-12-46.log`) exists in the workspace.
Its contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
The untracked log file was excluded from Git staging and commits.

---

## [262a876] - 2026-12-31 12:56:00 IST

- **Progression**: `7c20770` --> `8830331` --> `262a876`
- **Old Commit Hash**: `7c20770` (changelog commit: `8830331`)
- **New Commit Hash**: `262a876`
- **Timestamp (IST)**: `2026-12-31 12:56:00 IST`
- **Commit Message**: `feat(data): add supabase client provider and drift database shell`

### Progression Summary
Added Drift AppDatabase shell with generated app_database.g.dart and singleton Riverpod appDatabaseProvider.
Added SecureSupabaseLocalStorage backed by FlutterSecureStorage to avoid plaintext auth session persistence.
Added initializeSupabase using publishableKey, safe skip when unconfigured, and Riverpod client providers.

### Keylogger Report
A keylogger log file (`setup/keylogger/Windows/logs/2026-12-31__12-12-46.log`) exists in the workspace.
Its contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
The untracked log file was excluded from Git staging and commits.

---

## [7c20770] - 2026-12-31 12:53:30 IST

- **Progression**: `06b87be` --> `1fdf28a` --> `7c20770`
- **Old Commit Hash**: `06b87be` (changelog commit: `1fdf28a`)
- **New Commit Hash**: `7c20770`
- **Timestamp (IST)**: `2026-12-31 12:53:30 IST`
- **Commit Message**: `feat(core): add typed error handling, result wrapper and logger`

### Progression Summary
Added sealed AppException and domain Failure hierarchies with user-safe error messages and codes.
Added exhaustive Result<T> (Success/Err), mapExceptionToFailure (including Supabase/network/format errors), and GlobalErrorHandler.
Added environment-aware AppLogger and Riverpod appLoggerProvider gated by EnvConfig.enableLogging.

### Keylogger Report
A keylogger log file (`setup/keylogger/Windows/logs/2026-12-31__12-12-46.log`) exists in the workspace.
Its contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
The untracked log file was excluded from Git staging and commits.

---

## [06b87be] - 2026-12-31 12:51:30 IST

- **Progression**: `4595c88` --> `80e9aa1` --> `06b87be`
- **Old Commit Hash**: `4595c88` (changelog commit: `80e9aa1`)
- **New Commit Hash**: `06b87be`
- **Timestamp (IST)**: `2026-12-31 12:51:30 IST`
- **Commit Message**: `feat(core): add secure configuration and dart-define environment setup`

### Progression Summary
Added AppFlavor enum, EnvConfig loader with HTTPS/prod validation, and SecureStorageService backed by FlutterSecureStorage.
Added dev, staging, and prod example JSON config templates for --dart-define-from-file without committing real secrets.
Updated Source-Code/.gitignore to ignore .env files, runtime config JSONs, local.properties, and Android signing keys.

### Keylogger Report
A keylogger log file (`setup/keylogger/Windows/logs/2026-12-31__12-12-46.log`) exists in the workspace.
Its contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
The untracked log file was excluded from Git staging and commits.

---

## [4595c88] - 2026-12-31 12:49:30 IST

- **Progression**: `72699bd` --> `ed47c1d` --> `4595c88`
- **Old Commit Hash**: `72699bd` (changelog commit: `ed47c1d`)
- **New Commit Hash**: `4595c88`
- **Timestamp (IST)**: `2026-12-31 12:49:30 IST`
- **Commit Message**: `build(flavors): configure dev, staging and prod flavors for android and ios`

### Progression Summary
Added Android Gradle productFlavors (dev, staging, prod) under the environment dimension with distinct IDs and labels.
Set Android minSdk to 23, added INTERNET permission, and disabled allowBackup in AndroidManifest.xml.
Added iOS Dev/Staging/Prod xcconfig files, shared Xcode schemes, Info.plist variables, and Xcode build configurations.

### Keylogger Report
A keylogger log file (`setup/keylogger/Windows/logs/2026-12-31__12-12-46.log`) exists in the workspace.
Its contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
The untracked log file was excluded from Git staging and commits.

---

## [72699bd] - 2026-12-31 12:47:00 IST

- **Progression**: `b3e42a5` --> `9a6cf8e` --> `72699bd`
- **Old Commit Hash**: `b3e42a5` (changelog commit: `9a6cf8e`)
- **New Commit Hash**: `72699bd`
- **Timestamp (IST)**: `2026-12-31 12:47:00 IST`
- **Commit Message**: `chore(deps): configure riverpod, gorouter, supabase, drift and strict linting`

### Progression Summary
Added flutter_riverpod, go_router, supabase_flutter, drift, drift_flutter, flutter_secure_storage, logger, and equatable.
Added drift_dev, build_runner, very_good_analysis, and mocktail as dev dependencies and removed redundant flutter_lints.
Configured strict static analysis with strict-casts, strict-inference, strict-raw-types, package imports, and generated-file exclusions.

### Keylogger Report
A keylogger log file (`setup/keylogger/Windows/logs/2026-12-31__12-12-46.log`) exists in the workspace.
Its contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
The untracked log file was excluded from Git staging and commits.

---

## [b3e42a5] - 2026-12-31 12:45:00 IST

- **Progression**: `9942621` --> `b3e42a5`
- **Old Commit Hash**: `9942621`
- **New Commit Hash**: `b3e42a5`
- **Timestamp (IST)**: `2026-12-31 12:45:00 IST`
- **Commit Message**: `chore(scaffold): create caresync flutter project for android and ios`

### Progression Summary
Replaced the starter rainwater_calculator template in Source-Code/ with a fresh caresync Flutter project.
Generated native Android and iOS targets under the com.caresync organization using Flutter 3.50.0.
Removed unused web and legacy template screen files to keep the workspace focused on mobile targets.

### Keylogger Report
A keylogger log file (`setup/keylogger/Windows/logs/2026-12-31__12-12-46.log`) exists in the workspace.
Its contents were not read in accordance with the repository privacy policy in setup/AGENTS.md.
The untracked log file was excluded from Git staging and commits.

---

## [a2b4a70] - 2026-12-10 23:51:22 IST

- **Progression**: `a46535e` --> `57bde24` --> `a2b4a70`
- **Old Commit Hash**: `a46535e`
- **New Commit Hash**: `a2b4a70`
- **Timestamp (IST)**: `2026-12-10 23:51:22 IST`
- **Commit Message**: `chore(template): single-copy agent layout and 5-step build prompt`

### Progression Summary
Removed the duplicate root .agents/, keylogger/ and .opencode/commands copies so setup/ is the single home for the agent.
Added a root opencode.json that registers the nested skill, loads setup/AGENTS.md and defines /commit from setup/COMMIT_COMMAND.md.
Renamed the app folder SRC/ to Source-Code/ and rewrote PROMPT.md as a five-step build plan with commit checkpoints, screenshots, APK and AAB output.
Deleted the 53.63 MB apk/app-release.apk artifact and repointed setup docs, SKILL.md and update_changelog.py to setup/ paths.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-10__22-20-26.log (6.8 KB) covers this session in VS Code on application-02.
It records the OpenCode chat asking which files matter, the request to stop duplicating the agent, and the SRC to Source-Code rename.
It also shows edits to PROMPT.md, README.md and COMMIT_COMMAND.md, plus typing /commit.
A newer log, 2026-12-10__23-00-00.log, is empty, and no root keylogger/ logs exist because that folder was removed.

---

## [a46535e] - 2026-12-10 22:34:40 IST

- **Progression**: `None (Initial Commit)` --> `a46535e`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `a46535e`
- **Timestamp (IST)**: `2026-12-10 22:34:40 IST`
- **Commit Message**: `first commit on the opencode`

### Progression Summary
Added the commit-progression-changelog-builder skill and the /commit slash command.
Documented the mandatory two-commit changelog workflow in AGENTS.md and PROMPT.md.
Promoted the keylogger to keylogger/ with logs/.gitkeep tracked and binaries/logs ignored.
Captured the initial project template (docs, assets, APK) in the repository's first commit.

### Keylogger Report
keylogger/Windows/logs/ contains only .gitkeep; no promoted-keylogger .log exists for this session.
The active keylogger is klog_main.exe (pid 11636) running from setup/keylogger/Windows/, writing to setup logs.
Its newest log, 2026-12-10__22-20-26.log, records the VS Code edits and git add/commit typing behind this commit.
No root-path keylog matched this commit; start the promoted keylogger/Windows copy to populate that folder.

---
