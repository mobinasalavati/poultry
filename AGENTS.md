# Repository Guidelines

## Project Structure & Module Organization

Poultryfarm is an offline-first, Persian-only, Android-first Flutter app for broiler-farm management. `lib/features/<feature>/` separates `presentation/`, `application/`, `domain/`, and `data/` layers. Keep domain logic independent of Flutter and Drift; route database access through repositories and controllers. `lib/core/` contains database, security, money, dates, backup, and notification infrastructure. `lib/app/` owns startup, dependency wiring, shared strings, and design components. Tests mirror these areas under `test/`; fonts live in `assets/fonts/`. See `docs/` for design, toolchain, and release guidance.

## Build, Test, and Development Commands

Use Flutter stable with Dart 3.13+, Android SDK, and JDK 17.

- `flutter pub get`: install dependencies.
- `dart run build_runner build`: regenerate Drift code after table or DAO changes; never hand-edit `*.g.dart`.
- `flutter run -d <device-id>`: launch on a connected device or emulator.
- `dart format lib test`: format Dart sources; prefer changed paths for focused edits.
- `flutter analyze`: check lint and strict typing rules.
- `flutter test test/features/finance/`: run a relevant test directory.
- `flutter build apk --debug`: build a debug Android APK.

## Coding Style & Naming Conventions

Use two-space indentation, `snake_case.dart` filenames, `UpperCamelCase` types, and `lowerCamelCase` members. Follow `flutter_lints` and strict analyzer settings in `analysis_options.yaml`. Reuse `lib/app/design/` components and tokens. Put presentation-layer Persian strings in `lib/app/app_strings.dart`. Preserve RTL behavior, store money as integer rials, and use shared UTC/Jalali date helpers. Wire dependencies through the existing app session.

## Testing Guidelines

Use `flutter_test` with `*_test.dart` filenames. Cover changed behavior and boundary cases; no numeric coverage threshold is configured. Prefer real repositories with temporary databases for data tests. Read `KNOWN_ISSUES.md` before combining widget tests with live Drift streams. Run only relevant tests; run the full suite only when explicitly requested. Include `test/integration_full_v1_flow_test.dart` for cross-feature changes.

## Commit & Pull Request Guidelines

Follow existing Conventional Commits, such as `fix(reports): correct chart labels` or `test(finance): cover import validation`. Keep commits focused. PRs should explain the behavior change, link relevant issues, report verification commands/results, and include screenshots for UI changes. Flag schema, backup, or security implications.

## Agent-Specific Instructions

Choose suitable non-Astra models and reasoning effort for subagent work, balancing quality and cost. Never invoke or delegate to an Astra model without explicit prior user approval.

## GitHub Publishing

After completing and verifying requested project changes, commit and push them to
`https://github.com/mobinasalavati/poultry` unless the user asks to keep them local.
When application behavior changes, also publish the updated Android APK as a GitHub
Release asset, using production signing when available. Clearly label test/debug
artifacts and never replace a production-signed asset with a debug build. Do not
commit APK binaries, signing keys, passwords, or tokens to Git. Never force-push.
Follow `docs/development/app-updates.md` for smaller test APKs, signing separation,
and preserving version codes across CPU architectures and future universal builds.
