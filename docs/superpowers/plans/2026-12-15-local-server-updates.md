# Local HTTPS Server Updates & License Gating Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Configure Android app updates to fetch releases from `https://10.88.162.42/latest.json` with scoped self-signed TLS certificate pinning, restrict updater activity to licensed installations, and trigger immediate checks when network or VPN connectivity comes online while the app is open.

**Architecture:** Android's native `UpdateDownloader` reads an optional public X.509 certificate (`android/app/src/main/assets/update_server.crt`) via a dedicated `PinnedTls` helper to pin self-signed HTTPS connections without weakening system TLS. Flutter's `App` gates `AppUpdates` behind `hasValidLicense` (reacting immediately on license activation), while `UpdateBridge` monitors `ConnectivityManager.NetworkCallback` (including VPN transports) to trigger `UpdateJobService.checkNow` when connectivity returns.

**Tech Stack:** Flutter / Dart 3.13+, Kotlin / Android SDK (minSdk 24+, JVM 17), JUnit 4 (`android/app/src/test`), `flutter_test`.

## Global Constraints

- Default manifest URL: `https://10.88.162.42/latest.json` via `POULTRY_UPDATE_MANIFEST_URL` (empty string `""` disables updater networking and cancels jobs).
- Only `https://` URLs with non-empty host, no userinfo, and no fragment are permitted; HTTP downgrades and >5 redirects are rejected.
- Self-signed trust is scoped solely to `update_server.crt` in `UpdateDownloader` with `HostnameVerifier` still enforcing `SAN = IP:10.88.162.42`; never commit or bundle private keys (`server.key`).
- Farm data, PINs, installation IDs, and license credentials stay offline and are never uploaded to the update server.
- All updater network checks and downloads remain disabled until the installation has a valid license activation.
- All presentation-layer Persian strings belong in `lib/app/app_strings.dart`; preserve RTL and offline farm usability.

---

### Task 1: Scoped Self-Signed TLS Pinning in Android

**Files:**
- Create: `android/app/src/main/kotlin/com/example/poultryfarm/updates/PinnedTls.kt`
- Modify: `android/app/src/main/kotlin/com/example/poultryfarm/updates/AppUpdater.kt:13-65`
- Modify: `android/app/src/main/kotlin/com/example/poultryfarm/updates/UpdateDownloader.kt:11-15,71-80`
- Test: `android/app/src/test/kotlin/com/example/poultryfarm/updates/UpdatePolicyTest.kt`

**Interfaces:**
- Consumes: `android.content.Context` (`context.assets.open("update_server.crt")`), `java.net.URI`
- Produces:
  - `PinnedTls.trustManagerForCertificate(input: InputStream): X509TrustManager`
  - `PinnedTls.sslSocketFactoryForCertificate(input: InputStream): SSLSocketFactory`
  - `PinnedTls.fromAssetOrNull(context: Context, assetName: String = "update_server.crt"): SSLSocketFactory?`
  - `PinnedTls.openConnection(uri: URI, socketFactory: SSLSocketFactory?): HttpURLConnection`

- [ ] **Step 1: Write the failing JVM test in `UpdatePolicyTest.kt`**

Add imports and two public test-only self-signed X.509 certificates (no private keys) to `android/app/src/test/kotlin/com/example/poultryfarm/updates/UpdatePolicyTest.kt`, testing that `PinnedTls.trustManagerForCertificate` accepts the pinned certificate and rejects a different certificate, and that `PinnedTls.openConnection` attaches the provided `SSLSocketFactory` to an `HttpsURLConnection`.

First generate two public self-signed test certificate PEM strings (without saving or embedding any private key in the repository) or use OpenSSL in a temporary scratch command during execution, then add the following test to `android/app/src/test/kotlin/com/example/poultryfarm/updates/UpdatePolicyTest.kt`:

```kotlin
import java.io.ByteArrayInputStream
import java.security.cert.CertificateException
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLContext
```

Add inside `UpdatePolicyTest`:

```kotlin
    @Test fun pinnedTrustManagerAcceptsOnlyConfiguredCertificate() {
        val factory = CertificateFactory.getInstance("X.509")
        val certA = factory.generateCertificate(ByteArrayInputStream(TEST_CERT_A_PEM.toByteArray())) as X509Certificate
        val certB = factory.generateCertificate(ByteArrayInputStream(TEST_CERT_B_PEM.toByteArray())) as X509Certificate

        val trustManager = PinnedTls.trustManagerForCertificate(ByteArrayInputStream(TEST_CERT_A_PEM.toByteArray()))
        trustManager.checkServerTrusted(arrayOf(certA), "RSA")

        assertThrows(CertificateException::class.java) {
            trustManager.checkServerTrusted(arrayOf(certB), "RSA")
        }
    }

    @Test fun openConnectionAppliesPinnedSocketFactoryToHttps() {
        val factory = PinnedTls.sslSocketFactoryForCertificate(ByteArrayInputStream(TEST_CERT_A_PEM.toByteArray()))
        val connection = PinnedTls.openConnection(URI("https://10.88.162.42/latest.json"), factory) as HttpsURLConnection
        try {
            assertSame(factory, connection.sslSocketFactory)
        } finally {
            connection.disconnect()
        }
    }
```

(Generate `TEST_CERT_A_PEM` and `TEST_CERT_B_PEM` via `openssl req -x509 -newkey rsa:2048 -nodes -keyout NUL -days 36500 -subj "/CN=test-a" -addext "subjectAltName=IP:10.88.162.42"` in scratch during execution so only the public `-----BEGIN CERTIFICATE-----` blocks are placed in `UpdatePolicyTest.kt`.)

- [ ] **Step 2: Run Gradle unit test to verify it fails**

Run (in `android/`):
`.\gradlew.bat testDebugUnitTest --tests "com.example.poultryfarm.updates.UpdatePolicyTest"`
Expected: FAIL with compilation error (`Unresolved reference: PinnedTls`).

- [ ] **Step 3: Implement `PinnedTls.kt` and wire it in `AppUpdater.kt`**

Create `android/app/src/main/kotlin/com/example/poultryfarm/updates/PinnedTls.kt`:

```kotlin
package com.example.poultryfarm.updates

import android.content.Context
import java.io.FileNotFoundException
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URI
import java.security.KeyStore
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLContext
import javax.net.ssl.SSLSocketFactory
import javax.net.ssl.TrustManagerFactory
import javax.net.ssl.X509TrustManager

/** Loads an optional pinned public certificate for the local update server. */
object PinnedTls {
    const val DEFAULT_CERT_ASSET = "update_server.crt"

    fun trustManagerForCertificate(input: InputStream): X509TrustManager {
        val certFactory = CertificateFactory.getInstance("X.509")
        val certificate = certFactory.generateCertificate(input) as X509Certificate
        val keyStore = KeyStore.getInstance(KeyStore.getDefaultType()).apply {
            load(null, null)
            setCertificateEntry("pinned-update-server", certificate)
        }
        val tmf = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm()).apply {
            init(keyStore)
        }
        return tmf.trustManagers.filterIsInstance<X509TrustManager>().first()
    }

    fun sslSocketFactoryForCertificate(input: InputStream): SSLSocketFactory {
        val trustManager = trustManagerForCertificate(input)
        val sslContext = SSLContext.getInstance("TLS").apply {
            init(null, arrayOf(trustManager), null)
        }
        return sslContext.socketFactory
    }

    fun fromAssetOrNull(context: Context, assetName: String = DEFAULT_CERT_ASSET): SSLSocketFactory? =
        try {
            context.assets.open(assetName).use { sslSocketFactoryForCertificate(it) }
        } catch (_: FileNotFoundException) {
            null
        }

    fun openConnection(uri: URI, socketFactory: SSLSocketFactory?): HttpURLConnection {
        val connection = uri.toURL().openConnection() as HttpURLConnection
        if (socketFactory != null && connection is HttpsURLConnection) {
            connection.sslSocketFactory = socketFactory
        }
        return connection
    }
}
```

Update `android/app/src/main/kotlin/com/example/poultryfarm/updates/AppUpdater.kt` line 63 to pass the pinned connection opener:

```kotlin
            val pinnedSocketFactory = PinnedTls.fromAssetOrNull(context)
            val downloader = UpdateDownloader(
                open = { targetUri -> PinnedTls.openConnection(targetUri, pinnedSocketFactory) },
                verify = verifier::verify,
            )
```

- [ ] **Step 4: Run Gradle unit tests to verify they pass**

Run (in `android/`):
`.\gradlew.bat testDebugUnitTest --tests "com.example.poultryfarm.updates.UpdatePolicyTest"`
Expected: PASS (all existing + 2 new tests).

- [ ] **Step 5: Commit**

```bash
git add android/app/src/main/kotlin/com/example/poultryfarm/updates/PinnedTls.kt android/app/src/main/kotlin/com/example/poultryfarm/updates/AppUpdater.kt android/app/src/test/kotlin/com/example/poultryfarm/updates/UpdatePolicyTest.kt
git commit -m "feat(updates): support scoped self-signed TLS pinning for update server"
```

---

### Task 2: Connectivity-Triggered Check & Error Retry Cooldown in Android

**Files:**
- Modify: `android/app/src/main/kotlin/com/example/poultryfarm/updates/AppUpdater.kt:18-22,147-155`
- Modify: `android/app/src/main/kotlin/com/example/poultryfarm/updates/UpdateBridge.kt:13-69`
- Test: `android/app/src/test/kotlin/com/example/poultryfarm/updates/UpdatePolicyTest.kt`

**Interfaces:**
- Consumes: `AppUpdater.shouldCheck(force: Boolean)`, `AppUpdater.configuredUrl()`, `UpdateJobService.checkNow(context, force)`
- Produces:
  - `AppUpdater.shouldAllowCheck(nowMs: Long, lastAttemptMs: Long, lastState: String?, force: Boolean): Boolean`
  - `UpdateBridge` foreground `ConnectivityManager.NetworkCallback` with `NET_CAPABILITY_INTERNET` and `removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)`

- [ ] **Step 1: Write the failing JVM test for check cooldown policy**

Add to `android/app/src/test/kotlin/com/example/poultryfarm/updates/UpdatePolicyTest.kt`:

```kotlin
    @Test fun checkCooldownAllowsQuickRetryAfterErrorButThrottlesSuccess() {
        val now = 1_000_000L
        assertFalse(AppUpdater.shouldAllowCheck(now, now - 60_000L, "upToDate", force = false))
        assertTrue(AppUpdater.shouldAllowCheck(now, now - 15 * 60_000L, "upToDate", force = false))
        assertFalse(AppUpdater.shouldAllowCheck(now, now - 4_000L, "error", force = false))
        assertTrue(AppUpdater.shouldAllowCheck(now, now - 5_000L, "error", force = false))
        assertTrue(AppUpdater.shouldAllowCheck(now, now - 100L, "upToDate", force = true))
    }
```

- [ ] **Step 2: Run Gradle unit test to verify it fails**

Run (in `android/`):
`.\gradlew.bat testDebugUnitTest --tests "com.example.poultryfarm.updates.UpdatePolicyTest"`
Expected: FAIL (`Unresolved reference: shouldAllowCheck`).

- [ ] **Step 3: Implement `shouldAllowCheck` in `AppUpdater.kt` and `NetworkCallback` in `UpdateBridge.kt`**

Update `android/app/src/main/kotlin/com/example/poultryfarm/updates/AppUpdater.kt`:

```kotlin
    fun shouldCheck(force: Boolean): Boolean {
        if (configuredUrl().isEmpty() || readyManifest() != null) return false
        if (force) preferences.edit().putInt("failures", 0).apply()
        return shouldAllowCheck(
            nowMs = System.currentTimeMillis(),
            lastAttemptMs = preferences.getLong("lastAttempt", 0),
            lastState = preferences.getString("state", "waiting"),
            force = force,
        )
    }
```

Add to `AppUpdater.Companion`:

```kotlin
        private const val NORMAL_COOLDOWN_MS = 15L * 60 * 1000
        private const val ERROR_COOLDOWN_MS = 5L * 1000

        fun shouldAllowCheck(
            nowMs: Long,
            lastAttemptMs: Long,
            lastState: String?,
            force: Boolean,
        ): Boolean {
            if (force) return true
            val cooldown = if (lastState == "error") ERROR_COOLDOWN_MS else NORMAL_COOLDOWN_MS
            return nowMs - lastAttemptMs >= cooldown
        }
```

Update `android/app/src/main/kotlin/com/example/poultryfarm/updates/UpdateBridge.kt` to register and clean up a `ConnectivityManager.NetworkCallback` that triggers `UpdateJobService.checkNow(activity, force = false)` on new network or VPN connections after initial registration:

```kotlin
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import java.util.Collections
```

Inside `UpdateBridge`:

```kotlin
    private val connectivityManager =
        activity.applicationContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
    private val knownNetworks = Collections.synchronizedSet(HashSet<Network>())
    private val createdAtMs = System.currentTimeMillis()
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "configure" -> {
                        updater.configure(call.argument<String>("manifestUrl")?.trim() ?: "")
                        result.success(updater.status())
                    }
                    "status" -> result.success(updater.status())
                    "check" -> {
                        UpdateJobService.checkNow(activity, call.argument<Boolean>("force") ?: true)
                        result.success(updater.status())
                    }
                    "install" -> install(result)
                    else -> result.notImplemented()
                }
            } catch (_: Exception) { result.error("update_failed", "Update operation failed", null) }
        }
        registerConnectivityCallback()
    }

    private fun registerConnectivityCallback() {
        val manager = connectivityManager ?: return
        val request = NetworkRequest.Builder()
            .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
            .build()
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                val added = knownNetworks.add(network)
                if (!added) return
                // Startup check is already queued by Flutter's AppUpdates._configure();
                // trigger immediately only when connectivity or VPN comes online afterwards.
                if (System.currentTimeMillis() - createdAtMs < 2_000L) return
                if (updater.configuredUrl().isNotEmpty()) {
                    UpdateJobService.checkNow(activity.applicationContext, force = false)
                }
            }

            override fun onLost(network: Network) {
                knownNetworks.remove(network)
            }
        }
        try {
            manager.registerNetworkCallback(request, callback)
            networkCallback = callback
        } catch (_: Exception) {
            networkCallback = null
        }
    }
```

And in `dispose()`:

```kotlin
    fun dispose() {
        networkCallback?.let { callback ->
            try {
                connectivityManager?.unregisterNetworkCallback(callback)
            } catch (_: Exception) {
            }
        }
        networkCallback = null
        knownNetworks.clear()
        channel.setMethodCallHandler(null)
        executor.shutdownNow()
    }
```

- [ ] **Step 4: Run Gradle unit tests to verify they pass**

Run (in `android/`):
`.\gradlew.bat testDebugUnitTest --tests "com.example.poultryfarm.updates.UpdatePolicyTest"`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add android/app/src/main/kotlin/com/example/poultryfarm/updates/AppUpdater.kt android/app/src/main/kotlin/com/example/poultryfarm/updates/UpdateBridge.kt android/app/src/test/kotlin/com/example/poultryfarm/updates/UpdatePolicyTest.kt
git commit -m "feat(updates): trigger check on foreground network or VPN availability"
```

---

### Task 3: Default Local Server URL & License-Gated `AppUpdates` in Flutter

**Files:**
- Modify: `lib/core/updates/app_update_service.dart:3-5`
- Modify: `lib/app/app_updates.dart:9-148`
- Modify: `lib/app/app.dart:59-119,193-250`
- Test: `test/core/updates/app_update_service_test.dart`
- Test: `test/app/app_updates_test.dart`

**Interfaces:**
- Consumes: `LicenseRepository.hasValidActivation()`, `LicenseActivationScreen.onActivated`
- Produces:
  - `embeddedUpdateManifestUrl` defaulting to `'https://10.88.162.42/latest.json'`
  - `AppUpdates({required this.child, this.service, this.manifestUrl = embeddedUpdateManifestUrl, this.enabled = true, super.key})`
  - `_AppState` gating `AppUpdates(enabled: hasLicense, ...)` via `ValueNotifier<bool>` updated on session open and license activation

- [ ] **Step 1: Write the failing Flutter tests**

Add to `test/core/updates/app_update_service_test.dart`:

```dart
  test('default manifest URL targets the local HTTPS server', () {
    expect(embeddedUpdateManifestUrl, 'https://10.88.162.42/latest.json');
  });
```

Update `test/app/app_updates_test.dart` to test:
1. Unlicensed/startup-failure `App()` keeps the updater disabled (`configure('')` called, no install banner shown).
2. `AppUpdates(enabled: false -> true)` keeps the updater disabled until `enabled` becomes `true`, then configures the manifest URL, checks, preserves open routes, and opens install.

Replace `test/app/app_updates_test.dart` with:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/app_update_banner.dart';
import 'package:poultryfarm/app/app_updates.dart';

void main() {
  testWidgets('unlicensed or failed startup keeps updater disabled', (
    tester,
  ) async {
    const updates = MethodChannel('ir.joojeh/app_updates');
    const storage = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    final configuredUrls = <String?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(updates, (
      call,
    ) async {
      if (call.method == 'configure') {
        configuredUrls.add((call.arguments as Map)['manifestUrl'] as String?);
      }
      return {'state': 'disabled'};
    });
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      storage,
      (_) async => throw PlatformException(code: 'unavailable'),
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        updates,
        null,
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        storage,
        null,
      );
    });

    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(configuredUrls, ['']);
    expect(find.text(AppStrings.updateReadyBanner), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'enabling updates after license activation preserves open route and offers install',
    (tester) async {
      const updates = MethodChannel('ir.joojeh/app_updates');
      var ready = false;
      var installs = 0;
      final configuredUrls = <String?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(updates, (
        call,
      ) async {
        if (call.method == 'configure') {
          final url = (call.arguments as Map)['manifestUrl'] as String?;
          configuredUrls.add(url);
          if (url == null || url.isEmpty) {
            return {'state': 'disabled'};
          }
        }
        if (call.method == 'install') {
          installs++;
          return 'permissionRequired';
        }
        return {'state': ready ? 'ready' : 'waiting', 'versionName': '1.0.1'};
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          updates,
          null,
        );
      });

      Widget buildApp({required bool enabled}) => AppUpdates(
        enabled: enabled,
        child: MaterialApp(
          builder: (context, child) =>
              AppUpdateBanner(child: child ?? const SizedBox.shrink()),
          home: const Scaffold(body: Text('خانه')),
        ),
      );

      await tester.pumpWidget(buildApp(enabled: false));
      await tester.pumpAndSettle();
      expect(configuredUrls, ['']);
      expect(find.text(AppStrings.updateReadyBanner), findsNothing);

      final navigation = Navigator.of(tester.element(find.text('خانه')))
          .push<void>(
            MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('مسیر باز کاربر')),
            ),
          );
      await tester.pumpAndSettle();

      ready = true;
      await tester.pumpWidget(buildApp(enabled: true));
      await tester.pumpAndSettle();
      expect(configuredUrls, ['', 'https://10.88.162.42/latest.json']);
      expect(find.text('مسیر باز کاربر'), findsOneWidget);
      expect(find.text(AppStrings.updateReadyBanner), findsOneWidget);

      await tester.tap(find.text(AppStrings.updateInstall));
      await tester.pumpAndSettle();
      expect(installs, 1);
      expect(find.text(AppStrings.updatePermissionRequired), findsOneWidget);
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.text('مسیر باز کاربر'))).pop();
      await tester.pumpAndSettle();
      await navigation;
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
```

- [ ] **Step 2: Run Flutter tests to verify they fail**

Run:
`flutter test test/core/updates/app_update_service_test.dart test/app/app_updates_test.dart`
Expected: FAIL (`embeddedUpdateManifestUrl` is `''`, and `AppUpdates` has no `enabled` parameter).

- [ ] **Step 3: Update `app_update_service.dart`, `app_updates.dart`, and `app.dart`**

In `lib/core/updates/app_update_service.dart`:

```dart
const embeddedUpdateManifestUrl = String.fromEnvironment(
  'POULTRY_UPDATE_MANIFEST_URL',
  defaultValue: 'https://10.88.162.42/latest.json',
);
```

In `lib/app/app_updates.dart`:

```dart
final class AppUpdates extends StatefulWidget {
  const AppUpdates({
    required this.child,
    this.service,
    this.manifestUrl = embeddedUpdateManifestUrl,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final AppUpdateService? service;
  final String manifestUrl;
  final bool enabled;

  @override
  State<AppUpdates> createState() => _AppUpdatesState();
}
```

In `_AppUpdatesState` (`lib/app/app_updates.dart`):
- Call `unawaited(widget.enabled ? _configure() : _disable());` in `initState()`.
- Add `didUpdateWidget`:

```dart
  @override
  void didUpdateWidget(AppUpdates oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.manifestUrl != widget.manifestUrl) {
      unawaited(widget.enabled ? _configure() : _disable());
    }
  }
```

- Add `_disable()`:

```dart
  Future<void> _disable() async {
    _timer?.cancel();
    _configured = false;
    try {
      await _service.configure('');
    } catch (_) {
      /* Platform unavailable. */
    }
    _setStatus(const AppUpdateStatus(phase: UpdatePhase.disabled));
  }
```

- Guard `_configure()`: if `!widget.enabled`, return immediately; if `didChangeAppLifecycleState` resumes and `widget.enabled && _configured`, refresh/check/startPolling.

In `lib/app/app.dart`:
- In `_AppState`:
  - Add `final ValueNotifier<bool> _hasValidLicense = ValueNotifier<bool>(false);`
  - In `initState()`:
    ```dart
    _sessionFuture = _AppSession.open().then((session) {
      if (mounted) _hasValidLicense.value = session.hasValidLicense;
      return session;
    });
    ```
  - Add `dispose()`:
    ```dart
    @override
    void dispose() {
      _hasValidLicense.dispose();
      super.dispose();
    }
    ```
  - In `build(BuildContext context)`: wrap `AppTextSettings` inside `ValueListenableBuilder<bool>`:
    ```dart
    @override
    Widget build(BuildContext context) => ValueListenableBuilder<bool>(
      valueListenable: _hasValidLicense,
      builder: (context, hasValidLicense, child) =>
          AppUpdates(enabled: hasValidLicense, child: child!),
      child: AppTextSettings(
        store: _textSizeStore,
        child: MaterialApp(
          ...
          home: FutureBuilder<_AppSession>(
            future: _sessionFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return StartupError(error: snapshot.error!);
              }
              if (!snapshot.hasData) {
                return const _StartupLoading();
              }
              return _StartupContent(
                session: snapshot.data!,
                onLicensed: () => _hasValidLicense.value = true,
              );
            },
          ),
        ),
      ),
    );
    ```
- In `_StartupContent`:
  - Accept `required this.onLicensed` (`final VoidCallback onLicensed;`).
  - In `LicenseActivationScreen`'s `onActivated`:
    ```dart
    onActivated: () {
      widget.onLicensed();
      setState(() => _licensed = true);
    },
    ```

- [ ] **Step 4: Run Flutter tests to verify they pass**

Run:
`flutter test test/core/updates/app_update_service_test.dart test/app/app_updates_test.dart test/features/settings/update_settings_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/core/updates/app_update_service.dart lib/app/app_updates.dart lib/app/app.dart test/core/updates/app_update_service_test.dart test/app/app_updates_test.dart
git commit -m "feat(updates): default to 10.88.162.42 and gate updates on active license"
```

---

### Task 4: Server Setup Guide, Full Verification & Debug APK Build

**Files:**
- Modify: `docs/development/app-updates.md`

- [ ] **Step 1: Update `docs/development/app-updates.md`**

Add a section `## Local HTTPS server (10.88.162.42)` to `docs/development/app-updates.md` covering:
1. Default URL `https://10.88.162.42/latest.json` and license gating (`LicenseRepository.hasValidActivation()`).
2. Generating the self-signed certificate with `subjectAltName = IP:10.88.162.42`:
   ```powershell
   openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 3650 `
     -keyout server.key -out update_server.crt `
     -subj "/CN=10.88.162.42" `
     -addext "subjectAltName=IP:10.88.162.42"
   ```
3. Placing **only** `update_server.crt` at `android/app/src/main/assets/update_server.crt` (never commit `server.key`).
4. Minimal Nginx server block serving `/latest.json` with `Cache-Control: no-cache` and `.apk` files over HTTPS on port 443.
5. Reminder that existing distributed APKs must install the new updater-enabled build manually once before receiving updates from `10.88.162.42`.

- [ ] **Step 2: Format Dart sources & run static analysis**

Run:
`dart format lib/core/updates/app_update_service.dart lib/app/app_updates.dart lib/app/app.dart test/core/updates/app_update_service_test.dart test/app/app_updates_test.dart; flutter analyze`
Expected: 0 analyzer issues.

- [ ] **Step 3: Run all relevant tests + cross-feature integration test + Gradle JVM tests**

Run:
- `flutter test test/core/updates/ test/app/app_updates_test.dart test/features/settings/ test/integration_full_v1_flow_test.dart`
- (in `android/`): `.\gradlew.bat testDebugUnitTest`
Expected: All tests PASS.

- [ ] **Step 4: Build debug APK to verify Android compilation**

Run:
`flutter build apk --debug`
Expected: `Built build\app\outputs\flutter-apk\app-debug.apk`.

- [ ] **Step 5: Commit docs & verify git status**

```bash
git add docs/development/app-updates.md
git commit -m "docs(updates): document 10.88.162.42 self-signed cert and Nginx setup"
```

---

## Self-Review

1. **Spec coverage:**
   - Default `https://10.88.162.42/latest.json` (`POULTRY_UPDATE_MANIFEST_URL`): Task 3.
   - Scoped self-signed TLS pinning via `android/app/src/main/assets/update_server.crt` (`PinnedTls.kt`, `AppUpdater.kt`): Task 1.
   - Subscription / license gating (`App`, `AppUpdates`, `LicenseActivationScreen.onActivated`): Task 3.
   - Foreground `ConnectivityManager.NetworkCallback` with `removeCapability(NET_CAPABILITY_NOT_VPN)` + `AppUpdater` error cooldown (`5s` error / `15m` normal): Task 2.
   - OpenSSL cert generation, Nginx guide, rollout note in `docs/development/app-updates.md`: Task 4.
2. **Placeholder scan:** No "TBD", "TODO", or unshown code blocks.
3. **Type consistency:** `PinnedTls.trustManagerForCertificate`, `PinnedTls.sslSocketFactoryForCertificate`, `PinnedTls.fromAssetOrNull`, `PinnedTls.openConnection`, `AppUpdater.shouldAllowCheck`, `AppUpdates(..., enabled: ...)` match across all tasks and tests.
