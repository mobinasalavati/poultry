# App Text Size Implementation Plan

**Goal:** Let users choose a persistent app-only text size from Settings.

**Architecture:** A Dart enum defines supported sizes, a SecureKeyStore adapter
persists the choice, and a Flutter inherited settings scope owns current state.
The root MediaQuery and Settings UI consume that scope.

**Tech Stack:** Flutter, Dart, existing flutter_secure_storage adapter.

## Constraints

- Persian-only UI and RTL; strings live in AppStrings.
- Three sizes: 0.9, 1.0 (default), 1.2; ignore system text scaling.
- No schema changes, dependencies, or farm-backup format changes.
- Run only relevant tests; preserve existing uncommitted work.

## Tasks

- [x] Add regression tests for persistent size selection, invalid/default values,
  immediate rendering updates, and Settings selection/save failure.
- [x] Run the relevant tests to confirm missing behavior.
- [x] Add `AppTextSize` in settings/domain and `TextSizeStore` in settings/data.
  Store the enum name under `app_text_size`; unknown values resolve to normal.
- [x] Add `AppTextSettings` and `AppTextSettingsScope` in app/. Load on creation,
  expose current size and an asynchronous boolean save callback, retain current
  size on failure, and ignore stale startup reads after a user update.
- [x] Wrap MaterialApp in the scope and use the chosen linear TextScaler in its
  builder, preserving all other MediaQuery data.
- [x] Add a Persian font-size section in Settings with a dropdown and preview.
  Disable concurrent saves and show a Persian snackbar when saving fails.
- [x] Format changed paths, run focused storage/app/settings regression tests,
  and analyze changed Dart files. Review the final diff for scope and whitespace.

## Verification

- 15 focused app/settings widget and preference tests passed.
- The 3 existing integration_full_v1_flow tests passed; they emitted existing Drift multiple-database warnings.
- Focused analysis of all changed Dart files reported no issues.
- git diff --check passed.
