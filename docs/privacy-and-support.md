# Privacy policy and support pages

Apple asks for a privacy policy link and a support link in App Store Connect, and for the privacy policy inside the app too (App Review Guidelines 5.1.1 and 1.5). The pages live in `docs/site`, in Japanese and English, as plain HTML with one stylesheet: no scripts, no cookies, no build step.

| Page | Japanese | English |
| --- | --- | --- |
| Privacy policy | `docs/site/ja/privacy/` | `docs/site/en/privacy/` |
| Support | `docs/site/ja/support/` | `docs/site/en/support/` |

In the app, the button beside the search bar on the map opens "About this app" (`Screens/Credits/CreditsScreen.swift`), which links to both pages and lists the data sources. The links open in the browser, in the language the app shows.

## Changing them

- **What the app does with data:** a change that stores something new, contacts a new server or adds a package that does has to update both privacy pages and their date, together with `docs/privacy-manifest.md`.
- **Contact:** it is only on the two support pages. The privacy pages point there.
- **App name:** each page has it twice, in the title and in the header, and `docs/site/index.html` has both names twice. Everything else says "this app".
- **Address:** `AppPage.site` in `Screens/Credits/AppPage.swift` is the only place in the app. `AppPageTests` checks that every page the app opens exists in `docs/site`.

## Publishing

`.github/workflows/pages.yml` puts `docs/site` on GitHub Pages at `https://deliton.github.io/jr-stations-map/`. It runs only when someone starts it, never by itself.

1. In the repository settings, under Pages, set the source to GitHub Actions. This is needed once.
2. Under Actions, open "Publish pages" and run it on `main`.

Run it again after a change to the pages. The address follows the name of the repository, and GitHub does not redirect it after a rename. If the app gets a new name, rename the repository first, update `AppPage.site` and the names in the pages, and publish after that.
