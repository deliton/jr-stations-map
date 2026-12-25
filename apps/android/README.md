# 日本駅マップ · Japan Station Map for Android

The Android version of the iPhone app, written in Kotlin and Jetpack Compose. It is in development: the project, its modules and its checks are in place, and the app opens on an empty screen with its name.

## Requirements

- JDK 21
- Android SDK with platform 37.2. Android Studio installs it, and the Gradle build downloads it when the SDK licenses are accepted
- Android 8.0 (API 26) or later to run the app

## Build and run

From this folder:

```sh
./gradlew installDebug
```

This builds the app and installs it on the connected phone or the running emulator. In Android Studio, open this folder, not the root of the repository.

## Modules

| Module | What it holds |
| --- | --- |
| `:app` | The application: entry point, navigation, icon |
| `:core:data` | The station database, models, languages, settings, photo cache |
| `:core:design` | Design tokens and shared components |
| `:core:location` | The person's position |
| `:feature:map` | The map and its sheets |
| `:feature:station` | The station, history and line screens |
| `:feature:places` | The place, explore, search, onboarding and credits screens |

Except for `:app`, the modules are empty for now. `build-logic/` holds the settings the modules share, and `gradle/libs.versions.toml` every version.

## The database

The app bundles the same station database as the iPhone app, and git keeps a single copy. `jr.database` in `gradle.properties` says where it is. The build copies it into the assets of `:core:data`.

## Checks

```sh
scripts/verify-android.sh
```

Run it from the root of the repository. It runs what CI runs for this app: no code comments, formatting (Spotless with ktlint and the Compose rules), the build and Android lint with warnings as errors, unit and screenshot tests, and the coverage gate. `./gradlew spotlessApply` fixes the formatting.

Every `@Preview` becomes a screenshot test, drawn by Robolectric at 375 by 812 dp and compared with the picture in the module's `src/test/snapshots`. `./gradlew recordRoborazziDebug` draws the pictures again. When a check fails in CI, the run also draws them all and attaches them as `android-snapshots`. Look at them before committing.
