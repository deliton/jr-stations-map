# Station data

These files are the source of the database the app ships (`JRStationsMap/Stations/jr-stations.sqlite`). They are written by `scripts/data/refresh.py`, never by hand. `coverage.json` counts, per company, how many shown stations sit on at least one line, how many lines are in one piece and how many have a shape.

| File | Content | Source | License |
| --- | --- | --- | --- |
| `operators.json` | The six JR passenger companies and their Wikidata items | Wikidata | CC0 1.0 |
| `stations.json` | Every item that a JR company operates and that is a railway station (or a subclass) | Wikidata | CC0 1.0 |
| `adjacency.json` | Adjacent stations (P197), with the line from the statement's qualifier (P81) when Wikidata has one | Wikidata | CC0 1.0 |
| `codes.json` | Station codes (P296) with their qualifiers, as Wikidata has them | Wikidata | CC0 1.0 |
| `station_lines.json` | Lines each station is on (P81) | Wikidata | CC0 1.0 |
| `line_items.json` | Every line item those files name: labels, operators, colour (P465), types | Wikidata | CC0 1.0 |
| `lines.json` | One line per Wikidata line and JR company, with its stations in order (computed, see below) | computed from Wikidata | CC0 1.0 |
| `line_shapes.json` | Track geometry per line at two zoom levels, Google encoded polylines | MLIT 国土数値情報 N02 鉄道 | CC BY 4.0 |
| `photos.json` | One photo per station: thumbnail URLs, size, author, license, link to the file page | Wikimedia Commons | per photo, see each entry |
| `coverage.json` | Per company: how many stations have coordinates, an English name, kana, station codes, an opening date, adjacent stations and a photo | computed | CC0 1.0 |
| `meta.json` | Date of the last fetch that changed something | computed | CC0 1.0 |

## How stations are picked

- A station is any Wikidata item with a JR company as operator (P137) that is an instance of railway station (Q55488) or a subclass of it.
- A station item that is part of (P361) another station item in the set gets `parent_id`. Wikidata splits some big stations into one item per company (Kyōto Station, JR West Kyōto Station, JR Central Kyōto Station); the app shows only the item without a parent.
- `status` comes from the closing date (P3999, P576) and the state of use (P5817): `closed`, `suspended` (not in operation, temporarily closed), `planned` (proposed, under construction) or `open`. The app shows only `open` stations.

## Station codes and lines

- **Codes:** Wikidata keeps station numbers (JR-A74, JY14) and JR telegraph codes (ニア) in the same property. The build splits them: codes like `JR-A74` or `JY 14` become `station_numbers`, short katakana codes become `telegraph_code`, anything else goes to `other_codes`.
- **Which line two neighbours share:** when the adjacent-station statement names its line, that line is used. When it does not (most statements), the line is the only one both stations list in P81; neighbours that share two or more lines are left out.
- **Order:** only open and suspended stations count (closed and planned ones are left out). For each line the stations form a graph. Edges that skip stations (express stops listed as neighbours) are dropped when a path through other stations is at most 25% longer. The longest path is the main line, starting at the end nearest Tokyo; stations off it get `branch` set to their junction station; separate pieces (gaps in Wikidata) get `branch` `part-2`, `part-3` and so on. A line run by several JR companies is split into one line per company.
- **Line numbers per line:** a station number goes on a line when its prefix (`JR-A`) appears on at least 3 stations and 10% of that line.
- **Shapes:** a line takes the N02 sections of the same company and kind whose line name matches after `本線` becomes `線` (`山陽本線` and `山陽線`). Lines that N02 names differently (popular names such as 埼京線) take the sections of the same company that lie along their stations. Sections are joined end to end and simplified to about 200 m and 20 m.

## Attribution

- Station data: Wikidata contributors, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). No attribution is required; the app credits Wikidata anyway.
- Line shapes: 「国土数値情報（鉄道データ）」（国土交通省）, edition in `meta.json`, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The shapes are simplified and matched to Wikidata lines (processed data). The app has to show this credit wherever it draws the lines.
- Photos: the image files stay on Wikimedia Commons. Only their metadata is stored here. Every photo the app shows must display its `author`, `license` and a link to `source_url`. Photos without a license name or an author are left out.

## Refreshing

The **Data refresh** workflow runs on the 1st of every month and on demand. It fetches Wikidata (one SPARQL query per company) and Commons (50 files per request), compares the result with these files by station ID, and opens a pull request when anything changed. On a pull request, the `data:refresh` label runs the same refresh and commits the result to that branch.

When a change to the database reaches `main`, the **Data release** workflow publishes it as a GitHub Release asset named `data-YYYY.MM.DD`, with a `manifest.json` holding its size and SHA-256.

Locally:

```sh
python3 scripts/data/refresh.py --data data --database JRStationsMap/Stations/jr-stations.sqlite --report build/data-report.md
python3 scripts/data/build_db.py --data data --database JRStationsMap/Stations/jr-stations.sqlite --check
```
