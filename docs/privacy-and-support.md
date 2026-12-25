# Privacy policy and support links

This page is about the iPhone app. Source paths without a root, such as `App/` or `Screens/`, are inside `apps/ios/JRStationsMap/`.

Apple asks for a privacy policy link and a support link in App Store Connect, and for the privacy policy inside the app too (App Review Guidelines 5.1.1 and 1.5).

In the app, the button beside the search bar on the map opens "About this app" (`Screens/Credits/CreditsScreen.swift`), which links to both pages and lists the data sources. The links open in the browser, in Japanese when the app is in Japanese and in English otherwise.

| Page | Japanese | English |
| --- | --- | --- |
| Privacy policy | `https://japanstationmap.sakurabit.net/ja/privacy` | `https://japanstationmap.sakurabit.net/en/privacy` |
| Support | `https://japanstationmap.sakurabit.net/ja/support` | `https://japanstationmap.sakurabit.net/en/support` |

The pages themselves live with the site of the app, in another repository. The site has to keep these four addresses: released versions of the app open them. `AppPage` in `Screens/Credits/AppPage.swift` is the only place in the app that holds them.

## When the pages have to change

A change that stores something new on the phone, contacts a new server or adds a package that does makes the privacy policy wrong. Update both languages and the date on the site, together with [the privacy manifest](privacy-manifest.md), before that version is released.
