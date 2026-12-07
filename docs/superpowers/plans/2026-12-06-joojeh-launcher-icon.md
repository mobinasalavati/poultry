# Joojeh launcher icon implementation plan

**Goal:** Apply the user-approved white chick icon and the launcher label «جوجه», then update the existing Android installation without clearing data.

**Approved design:** `assets/branding/joojeh-icon-concept-v2.png`, confirmed by the user on 2026-12-06. Preserve the artwork and the existing application ID and signing identity.

**Architecture:** Keep the full-resolution final artwork in `assets/branding/joojeh-icon.png`. Generate legacy density-specific launcher PNGs and a 432px adaptive foreground from that artwork. Android 8+ uses an adaptive icon with the existing green background; older devices use the density-specific PNGs.

**Tech stack:** Android resources, PowerShell/System.Drawing, Flutter, ADB.

## Constraints

- Launcher label is exactly `جوجه` per the user's latest instruction.
- Keep `com.example.poultryfarm` and update with `adb install -r`; never uninstall or clear application data.
- Only launcher resources, their generation tool, and implementation documentation change.
- No full test suite: validate generated image dimensions and resource XML, build the debug APK, inspect its packaged label and icon, and verify installation on the connected A55.

## Steps

- [x] Save the approved artwork under its final filename; add `tool/generate_launcher_icons.ps1` to generate five legacy densities and the adaptive foreground without new dependencies.
- [x] Add Android adaptive icon XML and background color; set the application label to `@string/app_name` with value `جوجه` and use the same icon for round launchers.
- [x] Run image generation; validate all PNG dimensions and XML resource references, and visually inspect the generated icon.
- [x] Build `flutter build apk --debug`; inspect packaged launcher name, icon and application ID.
- [x] Update the connected phone using `adb install -r`; verify the package update timestamp and exact installed APK digest, and check application process startup. Record physical-screen availability separately.

## Failure handling

If the phone becomes unavailable, finish the verified APK and report the device blocker. If signing is incompatible, retain the installed application and its data, report the issue, and never attempt an uninstall as a workaround.

## Verification results

- Generated and checked all six PNG sizes, resource XML, PowerShell syntax, and the final artwork's exact match to the approved image. Visual inspection of the generated 192px icon passed. Independent review found no blocking issue.
- `flutter build apk --debug --target-platform android-arm` completed successfully. The first attempt failed to retrieve Google Maven dependencies; the successful attempt used the existing Windows proxy only through process-local `GRADLE_OPTS`. No global proxy or repository settings were changed.
- AAPT confirmed application ID `com.example.poultryfarm`, launcher label `جوجه`, and the packaged adaptive icon resources.
- `adb -s 0123456789ABCDEF install -r build/app/outputs/flutter-apk/app-debug.apk` returned `Success` on the A55.
- Installed APK SHA256 exactly matched the new build: `2A185223644D10A3225F93BC453B08E938758D1B798B328F594894760DEC3247`.
- The original installation timestamp and user-data directory inode were unchanged; the package update timestamp changed. No uninstall or data-clear command was used.
- The application process started (PID 32258). Physical foreground/launcher inspection was unavailable because the phone was asleep and keyguard was showing. The optional `am start -W` wait client was stopped without stopping the application or changing its data; foreground rendering is not claimed as verified.
- `git -c core.whitespace=cr-at-eol diff --check` passed. No full test suite was run; changes are limited to launcher assets, native resource configuration, generation tooling, and this plan.
