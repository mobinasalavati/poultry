# Android development toolchain

The supported development path is Windows Flutter from VS Code. Android Studio is optional as an editor, but the Android SDK and JDK remain required by the Android build.

## Required components

- Flutter stable 3.47.0
- Dart 3.13.0
- Android SDK platform 36
- Android build-tools 36.1.0-rc1 or a compatible stable build-tools release
- Android SDK command-line tools
- JDK 17
- Windows Developer Mode, so Flutter plugins can create symlinks

## Verify the environment

Run these commands from the project directory:

```powershell
flutter --version
flutter doctor -v
java --version
flutter devices
```

`flutter doctor` must recognize the Android toolchain and a JDK. The Visual Studio desktop warning is unrelated to Android builds and can remain when only Android is targeted.

## Windows-specific setup

If Flutter reports that building with plugins requires symlink support, open Windows Settings with:

```powershell
start ms-settings:developers
```

Enable **Developer Mode**, restart the VS Code terminal, and run:

```powershell
flutter pub get
```

If Flutter reports that no JDK is found, install JDK 17, set `JAVA_HOME` to that installation, add its `bin` directory to `PATH`, reopen VS Code, and verify:

```powershell
java --version
flutter doctor -v
```

## Project checks

```powershell
flutter pub get
dart run build_runner build
flutter analyze
flutter test
flutter build apk --debug
```

The application is local-first. Android manifest permissions are limited to local notifications, reboot rescheduling, exact alarms, and biometric authentication. Farm data does not require network permission.
