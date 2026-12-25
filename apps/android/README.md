# 日本駅マップ · Japan Station Map for Android

The Android version of the iPhone app, written in Kotlin and Jetpack Compose. It has the same screens, texts, languages and data as the iPhone app. It is not on the Play Store.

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

<<<<<<< HEAD
Every module stands alone: a `:feature` module knows the `:core` ones and no other feature, and `:app` joins them. `build-logic/` holds the settings the modules share, and `gradle/libs.versions.toml` every version.

## How :app joins them

`RootScreen` shows the splash, the first questions and then `AppNavigation`: the map stays drawn under a stack of pages, as on iOS. `Router` holds the stack and its rules, `ScreenStates` one state object per page, so a page keeps its place when you come back to it.

A debug build takes launch options, which the tests use:

```sh
adb shell am start -n net.sakurabit.japanstationmap/.MainActivity --es route place/Q1046403 --ez skipSplash true
```

| Option | What it does |
| --- | --- |
| `--es route` | Opens `station/ID`, `nearby/ID`, `place/ID`, `line/ID` or `credits` |
| `--ez skipSplash true` | Starts without waiting on the splash |
| `--ef splashSeconds 6` | Holds the splash for that long |
| `--ez drawnPhotos true` | Draws pictures instead of downloading photos |
| `--ez playbook true` | Opens the component catalog |
=======
The other `:feature` modules are empty for now. `build-logic/` holds the settings the modules share, and `gradle/libs.versions.toml` every version.
>>>>>>> origin/feature/android-map-j2xly9

## The database

The app bundles the same station database as the iPhone app, and git keeps a single copy. `jr.database` in `gradle.properties` says where it is. The build copies it into the assets of `:core:data`. SQLite cannot read inside an app package, so the phone copies the file once to its private storage on the first start, and again only when an update brings another database: a short version, made from the file's contents, names the copy. The app carries its own SQLite, because Android's has no FTS5, which the search needs.

`:core:data` answers in the same words as the iPhone app: `StationDatabase`, `StationLibrary`, `LineTrace` and `LineLayout` follow the Swift files of the same names, with the same SQL. A change to a query belongs in both.

## The components

`:core:design` draws the iPhone app's components with the same names, and its pictures have the file names of the iPhone's snapshots, so the two can be laid side by side. [docs/android-components.md](../../docs/android-components.md) says how. The build copies the fonts from the iPhone app's folder, which `jr.fonts` in `gradle.properties` names.

## The map

`:feature:map` draws the map with MapLibre and the free tiles of OpenFreeMap, dressed like the muted map of the iPhone app. [docs/android-map.md](../../docs/android-map.md) says what draws what, how to change the style and the letters, and what the tile server sees.

## Checks

```sh
scripts/verify-android.sh
```

Run it from the root of the repository. It runs what CI runs for this app: no code comments, formatting (Spotless with ktlint and the Compose rules), the build and Android lint with warnings as errors, unit and screenshot tests, and the coverage gate. `./gradlew spotlessApply` fixes the formatting.

Every `@Preview` becomes a screenshot test, drawn by Robolectric at 375 by 812 dp, and in `:core:design` every entry of `DesignPreviews`. They are compared with the picture in the module's `src/test/snapshots`. `./gradlew recordRoborazziDebug` draws the pictures again. On a pull request, the label `snapshots:record-android` does the same on the machine CI uses and commits them.

```sh
scripts/android-phone.sh
```

This installs the app on the connected phone, or on an emulator that it creates, walks through every flow in `app/src/androidTest` and leaves a picture of each stop in `build/android/phone`.
