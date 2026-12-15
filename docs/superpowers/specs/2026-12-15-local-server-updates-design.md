# Local HTTPS Server Updates & License Gating

## Overview

Configure the Android app updater to fetch releases from the local/VPN server `https://10.88.162.42/latest.json` using a pinned self-signed X.509 certificate, restrict update checks and downloads to installations with an active license, and trigger an immediate update check when network connectivity becomes available while the app is open.

All farm data, PINs, and licensing credentials remain offline on the device. The updater continues to download only public static files (`latest.json` and the signed APK) without sending installation IDs, license payloads, or farm identifiers to the server.

## Architecture

### 1. Default Endpoint & Build Configuration

- `embeddedUpdateManifestUrl` (`POULTRY_UPDATE_MANIFEST_URL` in `lib/core/updates/app_update_service.dart`) defaults to `https://10.88.162.42/latest.json`.
- Builds can still override this URL via `--dart-define=POULTRY_UPDATE_MANIFEST_URL=...` or pass an empty string (`""`) to disable all updater networking.
- Existing URL validation remains strict: only `https://` URLs with a non-empty host, no userinfo, and no fragment are accepted in both Dart (`AndroidAppUpdateService`) and Kotlin (`UpdateManifest.requireHttps`).

### 2. Scoped Self-Signed TLS Pinning

- The server's public certificate (not the private key) is placed at `android/app/src/main/assets/update_server.crt` (PEM or DER X.509 certificate containing `subjectAltName = IP:10.88.162.42`).
- Private keys (`server.key`) must never be committed to Git or bundled into the app.
- In `android/app/src/main/kotlin/com/example/poultryfarm/updates/`:
  - A dedicated helper loads `update_server.crt` from Android `AssetManager` when present.
  - If `update_server.crt` is present, `UpdateDownloader` configures its `HttpsURLConnection` instances with an `SSLContext` backed by an in-memory `KeyStore` containing only that certificate and its `TrustManagerFactory`. Standard `HttpsURLConnection` hostname verification remains enabled so the certificate's `subjectAltName` must match `10.88.162.42`.
  - If `update_server.crt` is absent (for example, in builds pointing to a publicly trusted CA endpoint or JVM unit tests), `UpdateDownloader` uses the default platform trust store.
  - Redirects continue to require HTTPS (maximum 5 hops) and reject HTTP downgrades.
- No global `network_security_config.xml` relaxation or trust-all `X509TrustManager` is used.

### 3. Subscription / License Gating

- `AppUpdates` in `lib/app/app_updates.dart` adds an `enabled` boolean parameter (default `true` for standalone widget usage, driven by license state in `App`).
- In `lib/app/app.dart`:
  - `App` tracks whether the current session has a valid license (`hasValidLicense`, initially `false` until `_AppSession.open()` resolves).
  - When `_StartupContent` transitions to licensed (either from `_AppSession.open()` or immediately via `LicenseActivationScreen`'s `onActivated` callback), `App` sets `hasValidLicense = true` and passes `enabled: _hasValidLicense` to `AppUpdates`.
- Behavior inside `AppUpdates`:
  - When `enabled == false`, `AppUpdates` passes `""` to `_service.configure('')`, cancelling any scheduled `UpdateJobService` jobs, clearing ready/error state to `UpdatePhase.disabled`, stopping the foreground status polling timer, and ignoring `check()` / `install()` calls.
  - When `enabled` changes from `false` to `true`, `AppUpdates` runs `_configure()` with `widget.manifestUrl`, starts polling, and queues an automatic check.
  - This boundary depends only on a boolean entitlement signal, so future changes to how subscriptions are activated (such as OTP or server-verified activation) require no changes to the updater.

### 4. Connectivity-Triggered Checks

- Background scheduling in `UpdateJobService` stays unchanged: a persistent `JobScheduler` periodic job runs approximately every 6 hours with `NETWORK_TYPE_ANY`, resuming pending checks after reboot or network restoration when Android permits.
- Foreground connectivity detection is added in `UpdateBridge` (API 24+, matching the app's `minSdk`):
  - Register a `ConnectivityManager.NetworkCallback` with `NetworkRequest.Builder().addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET).removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN).build()` while `MainActivity` is active, so both standard internet connections and VPN tunnels trigger callbacks.
  - Track active network IDs (`Set<Network>`) or initial registration state so a new network/VPN coming online (including turning on VPN while already on mobile data/Wi-Fi) invokes `UpdateJobService.checkNow(context, force = false)` without looping on the initial startup callback.
  - In `AppUpdater.shouldCheck(force = false)`, if the previous attempt ended in `state == "error"` and at least 30 seconds have elapsed since `lastAttempt`, allow a connectivity-restored check immediately instead of waiting the full 15-minute launch/resume throttle. Successful/up-to-date checks continue to respect the 15-minute throttle.
  - Unregister the callback in `UpdateBridge.dispose()`.

### 5. Installation & Rollout

- Once an update APK is downloaded and verified (byte length, SHA-256, `packageName`, strictly newer `versionCode`, `minSdk`, and matching signing certificate), `AppUpdateBanner` and `SettingsScreen` offer the `Install` action as before. Android still prompts the user for package installation permission and confirmation.
- `docs/development/app-updates.md` is updated with:
  - OpenSSL commands to generate a self-signed certificate with `subjectAltName = IP:10.88.162.42`.
  - Nginx/static-file server configuration notes (`latest.json` with `Cache-Control: no-cache`, immutable versioned APK, and generating `latest.json` with `tool/update_manifest.dart`).
  - Placement of `android/app/src/main/assets/update_server.crt` and reminder that previously distributed APKs must be updated manually once to adopt the new server URL and pinned certificate.

## Testing & Verification

- **Kotlin JVM tests (`UpdatePolicyTest.kt`):**
  - Verify `PinnedTls` / `UpdateDownloader` accepts a connection presenting the matching pinned X.509 certificate and rejects a mismatched certificate, while preserving all existing HTTPS/redirect/size/hash/identity checks.
  - Verify `AppUpdater.shouldCheck` cooldown behavior for `error` vs `upToDate` states.
- **Flutter unit & widget tests:**
  - `test/core/updates/app_update_service_test.dart`: default manifest URL check and HTTPS validation.
  - `test/app/app_updates_test.dart`: `AppUpdates` remains `disabled` (`configure('')`) when `enabled: false`, enables and checks when `enabled` switches to `true`, and `App` keeps updates disabled on startup failure / unlicensed state while `AppUpdates(enabled: true)` preserves open routes and triggers install.
  - Existing `test/features/settings/update_settings_test.dart` and `test/integration_full_v1_flow_test.dart`.
- **Static analysis & build:**
  - `flutter analyze`
  - Gradle JVM tests (`./gradlew testDebugUnitTest`) and `flutter build apk --debug`.
