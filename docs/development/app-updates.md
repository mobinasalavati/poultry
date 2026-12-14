# Server-hosted Android updates

The updater is disabled in builds that do not specify a manifest URL. Farm use,
local licensing and backups remain offline. Android's network permission is used
only to retrieve the optional update manifest and APK; no farm data, PIN, license
or installation identifier is uploaded.

## Enable a server later

Serve a small JSON document and a signed universal APK over HTTPS. The manifest is:

```json
{
  "versionCode": 2,
  "versionName": "1.0.1",
  "apkUrl": "https://updates.example.com/joojeh-1.0.1.apk",
  "sha256": "64 hexadecimal characters from the exact hosted APK",
  "sizeBytes": 75161622
}
```

Generate a manifest from the built artifact with:

```powershell
dart run tool/update_manifest.dart --apk build/app/outputs/flutter-apk/app-release.apk --url https://updates.example.com/joojeh-1.0.1.apk --version-code 2 --version-name 1.0.1 --output latest.json
```

Upload the APK first, then atomically replace the manifest. Serve the JSON with
`Cache-Control: no-cache` and the APK as an immutable versioned file. The endpoint
must be accessible without an embedded account password or token. Private GitHub
release URLs need authentication and cannot be used as public updater endpoints.

Build the first updater-enabled distribution with:

```powershell
flutter build apk --release --build-name 1.0.1 --build-number 2 --dart-define=POULTRY_UPDATE_MANIFEST_URL=https://updates.example.com/latest.json
```

Supply the existing `POULTRY_RELEASE_*` signing variables described in the release
checklist. Keep the same application ID and signing key for all releases, increase
the build number each time, and retain this dart-define in subsequent builds.
Changing the server address requires distributing a new configured build. An empty
value cancels future updater jobs. Debug builds can only update debug-signed
installations using the same debug key; publish those as clearly labeled test
artifacts, never as production replacements.

Existing users must install an updater-enabled build once. Uploading a new file to
a server cannot add an updater to an already distributed older app.

## Behavior and limits

- On launch and resume, a network-constrained check is queued unless one was
  attempted within the last 15 minutes. Settings also has a manual check button.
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
