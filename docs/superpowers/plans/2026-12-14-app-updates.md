# Server-hosted App Updates Implementation Plan

**Goal:** Prepare automatic Android update checks/downloads with configurable hosting.

**Architecture:** Native JobScheduler owns persistent network work and private APK
storage; a MethodChannel exposes configuration, status, checks and installation.
A Flutter app scope and Settings section render Persian status and install UI.

**Constraints:** No server URL by default; HTTPS only; preserve offline farm use;
validate content and signing identity; no database/backup changes; relevant tests only.

- [x] Write failing tests for disabled configuration, manifest validation, corrupt
  and interrupted downloads, retained ready files, and Flutter bridge/settings states.
- [x] Implement native manifest policy, bounded streaming downloader, APK verifier,
  private status store, persistent JobScheduler service, and install bridge.
- [x] Wire the native channel and minimal Android permissions/FileProvider.
- [x] Implement Flutter status adapter and app scope, startup/resume checks, Settings
  controls and a ready-to-install banner above app routes.
- [x] Document manifest generation and HTTPS hosting, stable release signing,
  build-time configuration, scheduling limits and device acceptance checks.
- [x] Run native unit tests, relevant Flutter tests including the cross-feature
  host flow, focused analysis, and a debug APK build. Review diff and report limits.

## Verification

- 19 focused Flutter tests passed, including the existing full v1 host flow.
- 8 native JVM tests passed: URL/size limits, checksum/truncation, cancellation,
  redirect limits and downgrade rejection, and package/version/SDK/signer policy.
- Focused Dart analysis passed; the manifest generator matched an independent APK
  SHA-256 and byte-length calculation.
- The debug APK built successfully as ir.joojeh, version 1.0.1, versionCode 2,
  minimum SDK 24. Production signing is not configured in this environment.
- No server URL is embedded. Live signed-release update and permission/device
  acceptance remains explicitly pending until a real HTTPS endpoint is available.
- Git diff whitespace verification uses cr-at-eol because existing Android and
  pubspec blobs are tracked with CRLF.
