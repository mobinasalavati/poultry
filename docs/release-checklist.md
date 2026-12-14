# Android v1 release checklist

## Build and signing

- [x] Set a production `applicationId` before distribution. (`ir.joojeh`)
- [x] Provide the release keystore through CI or a local environment outside the repository.
- [x] Release signing now reads `POULTRY_RELEASE_KEYSTORE`, `POULTRY_RELEASE_STORE_PASSWORD`, `POULTRY_RELEASE_KEY_ALIAS`, and `POULTRY_RELEASE_KEY_PASSWORD`; no debug-signing fallback remains.
- [ ] Confirm no license private key, test key, or debug logging is bundled in the release artifact.

  > License signing code was moved out of `lib/` to `tool/license_issuer.dart`
  > (`plans/017-licensing-decision-spike.md`); no private key was ever present in
  > the repository. The box still requires inspecting a built release artifact.

- [x] Confirm `POULTRY_LICENSE_PUBLIC_KEY` / `lib/core/licensing/licensing_config.dart` holds only the production 32-byte Ed25519 public key and no signing seed is present anywhere in the repository.
- [x] Run `flutter build apk --release` with the production signing environment.

## Offline and data protection

- [x] Network access is isolated to the optional APK updater; no farm data is uploaded. See `docs/development/app-updates.md`.
- [ ] Before enabling `POULTRY_UPDATE_MANIFEST_URL`, complete signed-release updater device acceptance in `docs/development/app-updates.md`.
- [ ] Verify the app can create a flock and record a daily log with network disabled.
- [ ] Verify the database cannot be opened with a different encryption key.
- [ ] Verify backup export never includes the backup password or raw database file.
- [ ] Verify wrong-password and tampered-backup restore attempts leave current records unchanged.
- [ ] Verify a failed license activation does not delete or block farm-data export.
- [x] Review `android:allowBackup` / `EncryptedSharedPreferences` behavior in `android/app/src/main/AndroidManifest.xml` so Android Auto Backup cannot restore mismatched Keystore entries across devices. (`android:allowBackup="false"` set)

## Android permissions and lifecycle

- [ ] Android 13+: test notification permission granted.
- [ ] Android 13+: test notification permission denied while in-app reminders remain visible.
- [ ] Test exact-alarm access granted and denied; use inexact scheduling when denied.
- [ ] Reboot a device and verify active reminders are rescheduled.

> Notification delivery implemented in `plans/016-schedules-and-notifications.md`.
> The four checks above are the only verification of it; host tests cover the
> scheduling logic against a fake service, not delivery.
> `tz.local` is `Etc/UTC` (no `setLocalLocation` call). One-shot reminders fire
> at the correct instant regardless; a recurring reminder must not be added
> until a real local time zone is resolved.

- [ ] Test biometric unlock failure falls back to PIN.
- [ ] Kill and reopen the app during a daily-log draft and verify the draft remains.

## iPhone (sideloaded)

- [ ] Build the unsigned IPA and run the device checks in `docs/development/ios-sideload.md`; none of them has been verified on an iPhone yet.

## Field acceptance

- [ ] Test Persian RTL layout on a low-end Android phone.
- [ ] Test Jalali dates and تومان/ریال display.
- [ ] Test glove-friendly primary controls and outdoor brightness.
- [ ] Complete onboarding → license activation → flock → daily log → finance → schedule → backup restore.
- [ ] Test license transfer to a replacement installation.
- [ ] Verify offline device-bound activation with `tool/license_cli.dart issue` for the phone's `installationId`, and verify a code from another `installationId` is rejected with a Persian error.
- [ ] Verify backup export works from the license activation screen on an existing locked/unlicensed install.
- [ ] Open an exported report PDF: the events table reads date-rightmost, the hamza mark in «همهٔ» renders, and a long report paginates.
- [ ] Record device model, Android API level, build number, permission behavior, and results below.

## Automated acceptance coverage

- [x] Host acceptance flow passed with real Drift persistence: `flutter test --no-pub test/integration_full_v1_flow_test.dart`.
- [ ] Android device integration runner (`flutter test integration_test/full_v1_flow_test.dart`) requires the SDK `integration_test` package and its uncached `webdriver` dependency in this environment; it was not represented as a passing device check.
- [ ] Host acceptance coverage does not replace Android notification, alarm, biometric, reboot, or low-end-device checks.

## Recorded results

| Device / API | Build | Result | Notes |
|---|---|---|---|
| Local Windows build environment | Debug APK | Passed | Built `build\app\outputs\flutter-apk\app-debug.apk` in 470.5s with local `desugar_jdk_libs` 2.1.4 and CMake 3.22.1 |
| Local Windows build environment | Release APK | Passed | Built signed `build\app\outputs\flutter-apk\app-release.apk` (71.7MB, `ir.joojeh`) in 764.8s with production keystore |
| Local Windows host test | Host acceptance flow | Passed | Real in-memory Drift flow covered onboarding, offline activation, flock/log/finance/schedule state, encrypted backup, clear, and PIN-gated restore |
| Pending device validation | Pending release signing | Not run | Requires production keystore and Android device |
