# Server-hosted Android updates

By default, `POULTRY_UPDATE_MANIFEST_URL` points to
`https://10.88.162.42/latest.json` (`embeddedUpdateManifestUrl`), and all
updater network checks and downloads remain disabled until the installation has
a valid license activation (`LicenseRepository.hasValidActivation()`). Building
with an empty `POULTRY_UPDATE_MANIFEST_URL` disables updater networking and
cancels scheduled jobs. Farm use, local licensing and backups remain offline.
Android's network permission is used only to retrieve the optional update
manifest and APK; no farm data, PIN, license credentials or installation
identifier is uploaded.

## Decisions (final)

1. **Server address stays `10.88.162.42`.** The manifest URL
   (`https://10.88.162.42/latest.json`) does not change for now. When a public
   site exists, a new build with the new address will be distributed; nothing is
   prepared for that today.
2. **Downloads are open to everyone.** There is no token and no server-side
   access control for `latest.json` or the APK. The subscription check is only
   the in-app one (`LicenseRepository.hasValidActivation()`): without a valid
   activation the app stays on the initial license screen and never contacts the
   update server. Anyone who knows the URL can download the APK; this is
   accepted because the APK is useless without a license.

When an update is downloaded, the app asks once per version and launch (inside
the app shell only, never over the lock, onboarding or license screens)
whether to install it; confirming opens Android's installer. The in-app banner
and the Settings entry remain available after "later".

## Local HTTPS server (10.88.162.42)

1. **Default URL and license gating:** Builds default
   `POULTRY_UPDATE_MANIFEST_URL` to `https://10.88.162.42/latest.json`. `App`
   gates `AppUpdates` with `enabled: hasValidLicense` from
   `LicenseRepository.hasValidActivation()`, so unlicensed devices never
   schedule or run updater network checks or downloads. Activating a license
   (`LicenseActivationScreen.onActivated`) enables `AppUpdates` immediately.
   To build without updater networking, pass
   `--dart-define=POULTRY_UPDATE_MANIFEST_URL=`.
2. **Generate the self-signed certificate:** Create a private key and X.509
   certificate with `subjectAltName = IP:10.88.162.42`:

   ```powershell
   openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 3650 `
     -keyout server.key -out update_server.crt `
     -subj "/CN=10.88.162.42" `
     -addext "subjectAltName=IP:10.88.162.42"
   ```

3. **Bundle only the public certificate:** The generated public certificate
   (valid until 2036-12-14, SHA-256 fingerprint
   `64:6B:C0:F4:52:A2:03:B1:CD:EC:47:46:EE:90:01:49:E5:96:A9:9F:D4:FC:69:FA:A5:B0:67:98:88:75:4E:61`)
   is committed at `android/app/src/main/assets/update_server.crt`. Its private
   key `server.key` lives outside the repository
   (`C:\Users\Mobina\keys\update-server\`, with a backup under
   `Documents\Joojeh-Release-Backup\update-server\`) and must be the key the
   server uses; a server presenting any other certificate is rejected by the
   app. A public CA cannot issue a certificate for the private address
   `10.88.162.42`, so this pinned self-signed certificate is the design. Place
   **only** `update_server.crt`
   at `android/app/src/main/assets/update_server.crt`. Never commit or bundle
   `server.key`; keep `server.key` exclusively on the server. Self-signed trust
   in `UpdateDownloader` (loaded via `PinnedTls`) is scoped solely to
   `update_server.crt`, while `HttpsURLConnection`'s `HostnameVerifier` still
   enforces `SAN = IP:10.88.162.42`.
4. **Minimal Nginx configuration:** Serve `/latest.json` with
   `Cache-Control: no-cache` and `.apk` files over HTTPS on port 443:

   ```nginx
   server {
       listen 443 ssl;
       server_name 10.88.162.42;

       ssl_certificate     /etc/nginx/ssl/update_server.crt;
       ssl_certificate_key /etc/nginx/ssl/server.key;
       ssl_protocols       TLSv1.2 TLSv1.3;

       root /var/www/poultry-updates;

       location = /latest.json {
           add_header Cache-Control "no-cache";
           default_type application/json;
       }

       location ~ \.apk$ {
           add_header Cache-Control "public, max-age=31536000, immutable";
           types { application/vnd.android.package-archive apk; }
       }
   }
   ```

5. **Rollout to existing devices:** Existing distributed APKs built without the
   updater (or pointing at another URL/certificate) must install the new
   updater-enabled build manually once before they can receive updates from
   `10.88.162.42`.

## Deployed update server (set up 2026-12-17)

The server (`10.88.162.42`, Debian 12) has no working outbound internet (DNS and
connections time out), so Nginx could not be installed with `apt`. A small
static HTTPS service runs instead (`tool/update_server/server.py`, installed by
`tool/update_server/setup.sh`). It is equivalent to the Nginx example above:

- systemd unit `poultry-updates` (user `poultry-updates`, binds port 443,
  `NoNewPrivileges`, read-only filesystem), restarts on failure.
- Serves only `/latest.json` (`Cache-Control: no-cache`) and `/<name>.apk`
  (immutable) from `/var/www/poultry-updates`; every other path, including
  directory listings, returns 404. TLS 1.2+ with the pinned certificate in
  `/etc/poultry-updates/` (key mode 640, group `poultry-updates`).
- Nothing is published yet: the web root is empty, so the manifest URL returns
  404 and apps simply stay up to date.

Publishing a release (only after the device acceptance checklist passes): copy
the APK first, then replace the manifest atomically.

```powershell
scp joojeh-1.0.3.apk root@10.88.162.42:/var/www/poultry-updates/
scp latest.json root@10.88.162.42:/var/www/poultry-updates/latest.json.new
ssh root@10.88.162.42 "mv /var/www/poultry-updates/latest.json.new /var/www/poultry-updates/latest.json"
```

## Keeping farm data safe across updates

- **Same signing key, always.** Android keeps app data on an update only when the
  new APK is signed with the same certificate as the installed one. The updater
  checks this and never offers a mismatching APK. Test builds signed with the
  Android debug key (SHA-256 `9e9bf7a5…85cb4e`) and production builds (the
  previous production APK is signed with `d3ae63d6…87f189`) cannot update each
  other without uninstalling, which erases data. Check that
  `keytool -list -v -keystore <release.jks>` shows the production fingerprint
  before building a release.
- **Never uninstall to update.** If a device must switch signing key, first make
  an encrypted backup in the app (Backup screen), reinstall, then restore.
- **Snapshot before a schema upgrade.** At startup, if the database file is older
  than the schema this build expects, it is copied to
  `poultryfarm.sqlite.pre-v<N>.bak` in the app's private folder (same encryption)
  before any migration runs (`lib/core/database/pre_migration_snapshot.dart`).
  Only the newest snapshot is kept, and migrations remain transactional.

## Manifest and server builds

Serve a small JSON document and a signed universal APK over HTTPS. The manifest is:

```json
{
  "versionCode": 2,
  "versionName": "1.0.1",
  "apkUrl": "https://10.88.162.42/joojeh-1.0.1.apk",
  "sha256": "64 hexadecimal characters from the exact hosted APK",
  "sizeBytes": 75161622
}
```

Generate a manifest from the built artifact with:

```powershell
dart run tool/update_manifest.dart --apk build/app/outputs/flutter-apk/app-release.apk --url https://10.88.162.42/joojeh-1.0.1.apk --version-code 2 --version-name 1.0.1 --output latest.json
```

Upload the APK first, then atomically replace the manifest. Serve the JSON with
`Cache-Control: no-cache` and the APK as an immutable versioned file. The endpoint
must be accessible without an embedded account password or token. Private GitHub
release URLs need authentication and cannot be used as public updater endpoints.

Build a release APK using the default `https://10.88.162.42/latest.json` endpoint,
or override it explicitly with `--dart-define`:

```powershell
flutter build apk --release --build-name 1.0.1 --build-number 2 --dart-define=POULTRY_UPDATE_MANIFEST_URL=https://10.88.162.42/latest.json
```

Supply the existing `POULTRY_RELEASE_*` signing variables described in the release
checklist. Keep the same application ID and signing key for all releases, increase
the build number each time, and retain the desired manifest URL configuration in
subsequent builds. Changing the server address requires distributing a new
configured build. Passing an empty value
(`--dart-define=POULTRY_UPDATE_MANIFEST_URL=`) disables updater networking and
cancels future updater jobs. Debug builds can only update debug-signed
installations using the same debug key; publish those as clearly labeled test
artifacts, never as production replacements.

Existing users must install an updater-enabled build manually once. Uploading a
new file to a server cannot add an updater to an already distributed older app.

## Behavior and limits

- On launch, resume, and when foreground connectivity (including VPN) becomes
  available, a network-constrained check is queued unless one was attempted
  within the last 15 minutes (or 5 seconds after an `error` state). Settings
  also has a manual check button.
- A persistent JobScheduler job checks approximately every six hours. Pending
  network work resumes when Android permits it, including after reboot. Doze,
  battery restrictions, force-stop and network availability affect timing. It does
  not promise immediate execution whenever connectivity changes.
- Checks/downloads are serialized. Network failures use bounded exponential
  retries (up to three) and the next periodic check remains scheduled.
- HTTPS redirects are limited to five hops; HTTP downgrade and URL credentials
  are rejected. Manifest bodies are capped at 64 KiB. APKs are capped at 512 MiB
  and must match declared length, SHA-256, application ID, newer version code,
  device minimum SDK and the installed signing certificate.
- Downloads stream to app-private storage. Partial/invalid files are removed;
  interrupted downloads restart on the next attempt. One verified download is
  retained offline until installation or replacement of the configured server.
- A ready update appears in Settings and an in-app banner. It never starts an
  installer from the background. After the user taps Install, Android may require
  permission to install from this app. Grant it, return, and tap Install again.
  Declining installation retains the update and does not block farm work.

## Smaller GitHub test artifacts

For a clearly labeled test prerelease, use the same existing Android test keystore
as the previous test installation, supplied through temporary `POULTRY_RELEASE_*`
variables in a disposable build process. A test-signed APK cannot update an
installation signed with the production key. Never upload a keystore to Git.

To reduce upload/download size while keeping the normal version code, build:

```powershell
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64 --android-project-arg=force-version-code-ignoring-abi=true
```

The outputs are `app-arm64-v8a-release.apk` for ARM64 devices and
`app-armeabi-v7a-release.apk` for 32-bit ARM devices. Verify each signature,
version code and native architecture before publication. The explicit project
argument matters: Flutter otherwise adds ABI-specific offsets to version codes,
which would prevent a later ordinary universal build from appearing newer.

Publish these as separate, clearly labeled prerelease assets with SHA-256 sums;
do not commit APK binaries to Git. The updater manifest protocol is deliberately
not ABI-specific: use a universal APK for its server feed. Keep production signing
and test signing separate, and close the temporary test-signing process afterwards.

## Device acceptance before production

Host tests cannot replace these checks on supported Android versions:

1. Install production-signed version N with a test HTTPS manifest URL.
2. Host production-signed version N+1 and its exact generated manifest. Verify
   automatic check/download, progress and the ready banner.
3. Deny unknown-source permission, grant it, return and install. Confirm farm data,
   PIN and license survive. Repeat with the install dialog cancelled.
4. Test offline launch, disconnect during download, force-stop, resume, reboot,
   low storage, and a corrupt/truncated APK. Confirm offline farm use still works.
5. Host an APK with another certificate, application ID, old/mismatching version
   or unsupported minimum SDK. Confirm it is never offered for installation.
6. Build with an empty URL and confirm there are no updater jobs or network
   requests. No live-server acceptance is claimed until these checks run.

Android references: [JobScheduler](https://developer.android.com/reference/android/app/job/JobScheduler),
[network-constrained jobs](https://developer.android.com/reference/android/app/job/JobInfo.Builder),
[unknown-source installation permission](https://developer.android.com/reference/android/content/pm/PackageManager#canRequestPackageInstalls()),
[FileProvider](https://developer.android.com/reference/androidx/core/content/FileProvider).
