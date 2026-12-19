# Station data

These files are the source of the database the app ships (`JRStationsMap/Stations/jr-stations.sqlite`). They are written by `scripts/data/refresh.py`, never by hand.

| File | Content | Source | License |
| --- | --- | --- | --- |
| `operators.json` | The six JR passenger companies and their Wikidata items | Wikidata | CC0 1.0 |
| `stations.json` | Every item that a JR company operates and that is a railway station (or a subclass) | Wikidata | CC0 1.0 |
| `photos.json` | One photo per station: thumbnail URLs, size, author, license, link to the file page | Wikimedia Commons | per photo, see each entry |
| `coverage.json` | Per company: how many stations have coordinates, an English name, kana, station codes, an opening date, adjacent stations and a photo | computed | CC0 1.0 |
| `meta.json` | Date of the last fetch that changed something | computed | CC0 1.0 |

## How stations are picked

- A station is any Wikidata item with a JR company as operator (P137) that is an instance of railway station (Q55488) or a subclass of it.
- A station item that is part of (P361) another station item in the set gets `parent_id`. Wikidata splits some big stations into one item per company (Kyōto Station, JR West Kyōto Station, JR Central Kyōto Station); the app shows only the item without a parent.
- `status` comes from the closing date (P3999, P576) and the state of use (P5817): `closed`, `suspended` (not in operation, temporarily closed), `planned` (proposed, under construction) or `open`. The app shows only `open` stations.

## Attribution

- Station data: Wikidata contributors, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). No attribution is required; the app credits Wikidata anyway.
- Photos: the image files stay on Wikimedia Commons. Only their metadata is stored here. Every photo the app shows must display its `author`, `license` and a link to `source_url`. Photos without a license name or an author are left out.

## Refreshing

The **Data refresh** workflow runs on the 1st of every month and on demand. It fetches Wikidata (one SPARQL query per company) and Commons (50 files per request), compares the result with these files by station ID, and opens a pull request when anything changed. On a pull request, the `data:refresh` label runs the same refresh and commits the result to that branch.

When a change to the database reaches `main`, the **Data release** workflow publishes it as a GitHub Release asset named `data-YYYY.MM.DD`, with a `manifest.json` holding its size and SHA-256.

Locally:

```sh
python3 scripts/data/refresh.py --data data --database JRStationsMap/Stations/jr-stations.sqlite --report build/data-report.md
python3 scripts/data/build_db.py --data data --database JRStationsMap/Stations/jr-stations.sqlite --check
```
