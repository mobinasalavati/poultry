# Server-hosted Android updates

The user authorized automatic version checks and downloads with user confirmation
where installation requires it, and requested server configuration later.

Use Android JobScheduler (API 24+, already above the app's minimum) for persistent,
network-constrained checks every six hours and a one-off check on startup/resume.
No Flutter background isolate or additional scheduler package is needed. Android
controls timing, including Doze, force-stop, reboot and connectivity constraints.

The default empty `POULTRY_UPDATE_MANIFEST_URL` dart-define disables networking
and cancels updater jobs. Invalid/non-HTTPS configuration fails closed. A future
configured build receives a JSON manifest with versionCode, versionName, apkUrl,
sha256 and sizeBytes. URLs and redirects must remain HTTPS; response sizes,
redirects, timeouts, and retry attempts are bounded. No farm, PIN, or license data
is sent. This is public static-file hosting, not a new account backend.

Stream downloads into app-private storage. Check byte length and SHA-256, then
APK application ID, strictly newer matching version code, supported minimum SDK,
and matching signing certificate before atomically making the APK ready. Never
offer a partial or invalid download. Reuse an already verified download and
revalidate before installation. Keep only one ready APK and remove stale files.

Settings shows Persian disabled/waiting/checking/downloading/up-to-date/ready/error
states, manual check and install buttons, and retry guidance. A ready update also
appears as an in-app banner. A user presses Install; Android handles unknown-source
permission and package-install confirmation. Returning from permission settings
keeps the ready file and lets the user press Install again. No forced installation,
deletion of app data, or bypass of Android permissions is attempted.

Native scheduling, transport, verification and install bridge are isolated under
android/app/.../updates. Flutter core adapters and an app-owned update scope expose
status to Settings and the in-app banner. Startup failures never block farm use.
Native strings for Android notifications/permission fallbacks are resources; all
Flutter presentation strings are in AppStrings. No schema or backup changes.

Verify policy/network/download integrity in JVM tests, bridge/status behavior in
Flutter tests, and build the debug APK. Run relevant existing app/settings tests
and the required cross-feature host integration test. The default no-server build
cannot demonstrate a real remote update; document that limitation and a repeatable
signed-release/device acceptance procedure. Existing distributed APKs need one
installation of an updater-enabled build before receiving subsequent updates.
