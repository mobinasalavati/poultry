# Settings grouping and farm discovery

The user requested clearer top-level settings groups and asked how to add a farm,
what counterparties mean, and what backups do. Keep the underlying finance and
backup behavior unchanged while explaining those concepts in the conversation.

- [x] Reproduce the missing direct add-farm action and missing settings groups.
- [x] Group settings into farms, appearance, units, security, backup/restore and updates.
- [x] Add a direct New Farm button using the existing management screen's
  `startWithAdd` flow, and retain a separate Manage Farms action.
- [x] Make the backup subtitle explain its all-farm encrypted-file scope.
- [x] Verify settings navigation and group membership, farm management, in-session
  preferences and the existing host integration flow with focused tests.
- [x] Verify small-screen/large-text reachability and final focused analysis.
- [x] Build test-signed 1.0.2 (versionCode 3) APKs, verify signature/version/ABI,
  then commit/push the changes and publish the final prerelease on GitHub.

No database schema, backup format or financial calculation changes are included.
The optional updater remains disabled until a server URL is configured in a build.

## Verification and publication

- 20 focused settings/app-shell tests passed, including direct farm creation,
  group membership, small-screen large-text layout and preference persistence.
- Relevant farm-management, font-preference, updater UI and host integration
  tests passed. Focused analysis reported no issues.
- Both optimized APKs were verified as ir.joojeh 1.0.2, versionCode 3, with the same
  existing test certificate and exactly their intended ARM architecture.
- GitHub verified both uploaded APK hashes and the SHA256SUMS.txt hash.
- Published prerelease: https://github.com/mobinasalavati/poultry/releases/tag/v1.0.2-test.1
- The connected A55 reports armeabi-v7a; its matching APK is the 32-bit asset.
- No real update-server URL is configured; live server-update acceptance is still pending.
