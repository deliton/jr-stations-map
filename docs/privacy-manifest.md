# Privacy manifest

`apps/ios/JRStationsMap/PrivacyInfo.xcprivacy` is the file Apple reads to know what the iPhone app collects and why it calls certain system APIs. Xcode copies it to the root of `JRStationsMap.app`. App Store Connect refuses an upload that calls one of those APIs without declaring it.

## What it declares, and why it is true

| Key | Value | Why |
| --- | --- | --- |
| `NSPrivacyTracking` | `false` | No ads, no analytics, no advertising identifier, nothing shared with a data broker |
| `NSPrivacyTrackingDomains` | empty | Follows from the line above |
| `NSPrivacyCollectedDataTypes` | empty | The project has no server. Recent searches, the onboarding choice and the photo cache stay in the app's container, and the location is used on the device only |
| User defaults, `CA92.1` | declared | `AppSettings` and `RecentSearchStore` read and write values that only this app can see |
| System boot time, `35F9.1` | declared | Prefire 6.6.3, linked for the component playbook, reads `systemUptime` to time how long a preview takes to settle. It has no manifest of its own and its code ends up inside the app's executable, in Release builds too, so the app declares it |

The app's only network code of its own downloads photos from Wikimedia Commons, with a User-Agent that names the app and nothing about the person. Apple Maps draws the map, and Apple says the developer does not answer for what Apple collects. Links to Google Maps, Wikipedia and official sites open outside the app.

The photo cache keeps its dates in its own `index.json` and never asks the system for file dates or free disk space, so it needs no declaration.

If Prefire ever leaves the app target, the boot time entry has to go with it, and the check below says so.

## The check

`PrivacyManifestTests` runs inside the built app with the other unit tests. It fails when:

- the manifest is missing from the root of the app bundle, or does not decode;
- the compiled code of the app, packages linked into it included, uses an API from Apple's list that the manifest does not declare;
- the manifest declares an API that the compiled code does not use;
- a reason code is not one Apple accepts from an app for that API.

It looks for the symbol and selector names in the compiled files, so it also sees what a Swift package brings in. The list is a copy of [Apple's list](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype) as of 21 December 2026, in `apps/ios/JRStationsMapTests/PrivacyManifest.swift`. Apple changes the list now and then.

The check cannot tell whether data leaves the device. A change that sends anything about the person to a server, adds analytics or crash reporting, or adds a package that does, has to update `NSPrivacyCollectedDataTypes` and the answers below by hand.

## App Store privacy answers

App Store Connect asks for these separately, and the account holder gives them.

| Question | Answer that matches the app today |
| --- | --- |
| Do you or your third-party partners collect data from this app? | No, we do not collect data from this app |
| Privacy policy URL | Required even with that answer |

Apple counts data as collected when it leaves the device and the developer, or a partner whose code is in the app, can keep it. Wikimedia Commons sees the IP address of a photo request, like any web server, but it is not such a partner and the project never receives that address. The [privacy policy](privacy-and-support.md) says so.

## Export compliance

`Info.plist` sets `ITSAppUsesNonExemptEncryption` to `false`, so App Store Connect does not ask about encryption with each build. The app has no encryption code of its own and no package that brings any: photos download over HTTPS with `URLSession`, and MapKit does its own requests, both with the encryption inside iOS. Apple asks for no documents in that case.

A change that adds its own encryption, or a package that does, has to review that value.
