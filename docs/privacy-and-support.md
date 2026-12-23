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

`.github/workflows/pages.yml` puts `docs/site` on GitHub Pages at `https://eki-maps.sakurabit.net/`. It runs only when someone starts it, never by itself.

These steps are needed once, in this order. GitHub asks for the domain in the settings before the DNS record exists, so that nobody else can put a site on it.

1. In the repository settings, under Pages, set the source to GitHub Actions, write `eki-maps.sakurabit.net` under Custom domain and save.
2. In the DNS of `sakurabit.net`, add a `CNAME` record from `eki-maps` to `deliton.github.io`, with no repository name.
3. When GitHub offers it, which can take up to 24 hours, turn on Enforce HTTPS.

To publish, open "Publish pages" under Actions and run it on `main`. Run it again after a change to the pages. With a workflow, GitHub needs no `CNAME` file in the repository, and the address stays the same if the repository is renamed.
