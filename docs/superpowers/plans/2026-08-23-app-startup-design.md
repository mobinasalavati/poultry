# App Startup Flow Implementation Plan

> **For agentic workers:** Use the existing project conventions and verify each step before proceeding.

**Goal:** Replace the blank release startup page with a persistent Persian farm setup flow that opens the dashboard after initialization.

**Architecture:** `App` owns startup state and opens the local encrypted database using the key in secure storage. First launch renders a setup screen backed by `OnboardingController`; subsequent launches render `DashboardScreen` with Drift repositories connected to the same database.

**Tech Stack:** Flutter, Riverpod, Drift, flutter_secure_storage, path_provider, flutter_test.

## Global Constraints

- Preserve unrelated working-tree changes.
- Keep farm data local and encrypted using the existing database driver.
- Use the existing onboarding, dashboard, repositories, and security abstractions.
- The first-launch setup must collect farm name and PIN, with currency and biometric options.
- Verify with widget tests, the full Flutter test suite, `flutter analyze`, and a signed Android release build.

### Task 1: Regression test

- Add an app widget test asserting that the startup screen contains a farm-name field and setup action.
- Run the focused test and confirm it fails because `App` currently renders an empty body.

### Task 2: Persistent startup wiring

- Add `path_provider` as a direct dependency.
- Add an app startup stateful widget that reads the secure database key and opens the app database under the application documents directory.
- Render setup when no key/profile exists, dashboard when initialization is complete, and a visible error state if database startup fails.

### Task 3: First-launch setup UI

- Add a Persian setup screen with farm name, PIN, currency selection, biometric toggle, validation, progress, and error feedback.
- Call `OnboardingController.initialize`, then refresh startup state so the dashboard opens.

> **Status 2026-09-07**: Task 3's currency and biometric options were not
> implemented in the original pass, and `test/app/app_startup_test.dart`
> asserted their absence. Implemented and the test corrected in
> `plans/011-onboarding-completion.md`.

### Task 4: Verification and device check

- Run the focused widget test, full Flutter tests, and analysis.
- Build the signed release APK with the existing external keystore.
- Install the APK on the connected Android device and verify the app launches beyond the prior blank page.
