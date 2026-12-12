# Installing on an iPhone without a Mac (free Apple ID)

No Mac is needed. A GitHub Actions macOS runner builds an **unsigned** IPA; you
sign and install it from Windows with Sideloadly using a free Apple ID.

Limits of a free Apple ID: the installed app expires after **7 days** and must be
re-installed (AltStore can refresh it automatically), at most 3 sideloaded apps,
and no remote push (the app only uses local reminders, so that is fine). The
installed app keeps its data when you re-install over it with the same Apple ID.

## 1. Build the IPA

1. Push the repository to a **private** GitHub repository (the app is
   commercial and licensed; macOS minutes are billed at 10x on private repos, so
   build manually and only when needed).
2. GitHub → **Actions** → **Build iOS IPA (unsigned)** → **Run workflow**.
3. When it finishes, download the `Joojeh-unsigned-ipa` artifact and unzip it to
   get `Joojeh-unsigned.ipa`. Artifacts are kept for 14 days.

The workflow pins Flutter 3.47.1 (the version used for development). Update
`flutter-version` in `.github/workflows/ios-ipa.yml` when you upgrade locally.

## 2. Install on the iPhone from Windows

1. Install iTunes from apple.com (not the Microsoft Store build) and Sideloadly.
2. On the iPhone: connect by USB, tap **Trust**, and enable **Settings → Privacy &
   Security → Developer Mode** (restarts the phone).
3. In Sideloadly choose the IPA, enter your Apple ID, and press **Start**.
   Sideloadly re-signs the app and may change the bundle id (`ir.joojeh`) by
   adding a team suffix; that is expected.
4. On the iPhone: **Settings → General → VPN & Device Management** → trust your
   Apple ID profile. Then open the app.

## 3. Device checks (nothing here is covered by `flutter test`)

None of this has been run on an iPhone yet. Check each item and record failures:

- [ ] App opens; Persian text and the Vazirmatn font render right-to-left.
- [ ] Onboarding creates the encrypted database (sqlite3mc via the build hook);
      force-quit and reopen, data is still there.
- [ ] The key and `installationId` survive a relaunch (Keychain through
      `flutter_secure_storage`). After re-signing, confirm the PIN and license
      are still accepted. If the Keychain misbehaves under Sideloadly's
      re-signing, this is the first place to look.
- [ ] License activation with a code issued for this phone's `installationId`.
- [ ] PIN lock works; Face ID / Touch ID unlock works (the Face ID prompt shows
      the Persian reason string).
- [ ] Notification permission prompt appears when a flock is created or the
      schedules screen opens; a vaccination reminder fires at its time, also with
      the app in the background and after a restart of the phone. iOS keeps at
      most 64 pending local notifications.
- [ ] Encrypted backup export and restore through the Files picker.
- [ ] Reports PDF opens the iOS share sheet with readable Persian text.
- [ ] Excel import through the Files picker.
