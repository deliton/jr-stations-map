# Station data

These files are the source of the database the app ships (`JRStationsMap/Stations/jr-stations.sqlite`). They are written by `scripts/data/refresh.py`, never by hand. `coverage.json` counts, per company, how many shown stations sit on at least one line, how many lines are in one piece and how many have a shape.

| File | Content | Source | License |
| --- | --- | --- | --- |
| `operators.json` | The six JR passenger companies and their Wikidata items | Wikidata | CC0 1.0 |
| `stations.json` | Every item that a JR company operates and that is a railway station (or a subclass) | Wikidata | CC0 1.0 |
| `adjacency.json` | Adjacent stations (P197), with the line from the statement's qualifier (P81) when Wikidata has one | Wikidata | CC0 1.0 |
| `codes.json` | Station codes (P296) with their qualifiers, as Wikidata has them | Wikidata | CC0 1.0 |
| `station_lines.json` | Lines each station is on (P81) | Wikidata | CC0 1.0 |
| `line_items.json` | Every line item those files name: labels, kana reading (P1814), operators, colour (P465), types | Wikidata | CC0 1.0 |
| `lines.json` | One line per Wikidata line and JR company, plus the popular line names, with stations in order and the end stations in Japanese and English (computed, see below) | computed from Wikidata | CC0 1.0 |
| `popular_missing.json` | Popular line names from `scripts/data/popular_lines.json` that could not be built, and why | computed | CC0 1.0 |
| `admin.json` | The administrative areas each station is in (P131), two levels up, with Japanese and English labels | Wikidata | CC0 1.0 |
| `interchanges.json` | Stations each station is an interchange with (P833, either direction), with their Japanese labels, plus the `interchanges` of `scripts/data/station_rules.json` (connections a JR company lists and Wikidata lacks, such as 高速神戸 and ハーバーランド at 神戸) | Wikidata, JR company station pages | CC0 1.0 |
| `other_lines.json` | Other companies' lines at each station: a N02 station within 500 m with the same name or the name of one of its interchange stations, named after the Wikidata line item (see below) | MLIT 国土数値情報 N02 鉄道, Wikidata | CC BY 4.0, CC0 1.0 |
| `line_shapes.json` | Track geometry per line at two zoom levels, Google encoded polylines | MLIT 国土数値情報 N02 鉄道 | CC BY 4.0 |
| `photos.json` | Up to four photos per shown station (one for the others), in carousel order: thumbnail URLs, size, Japanese and English captions, author, license, link to the file page | Wikimedia Commons | per photo, see each entry |
| `places.json` | Temples, shrines, castles, gardens, viewpoints, museums and places to eat near the shown stations: names, kana reading (P1814), coordinates, founding year, height, World Heritage, short description, city | Wikidata | CC0 1.0 |
| `station_places.json` | Which places each shown station lists, with distance, walking time, the station to ride to and the rank on its list (computed, see below) | computed from Wikidata | CC0 1.0 |
| `place_photos.json` | Up to five photos per place, with the same fields as `photos.json` | Wikimedia Commons | per photo, see each entry |
| `coverage.json` | Per company: how many stations have coordinates, an English name, kana, station codes, an opening date, adjacent stations and a photo | computed | CC0 1.0 |
| `meta.json` | Date of the last fetch that changed something | computed | CC0 1.0 |

## How stations are picked

- A station is any Wikidata item with a JR company as operator (P137) that is an instance of railway station (Q55488) or a subclass of it. Only current statements count: a deprecated statement, or one whose end time (P582) has passed, is left out. The same holds for adjacent stations (P197), station codes (P296) and lines (P81).
- Station names are compared by their matching name: the company prefix (JR東日本), a bare `JR` (JR博多駅), a bracketed qualifier at the end (山科駅 (JR西日本), 六地蔵駅 (JR)) and 駅 are removed, and a small ヶ or ヵ is read as ケ or カ (N02 writes 忍ヶ丘, Wikidata 忍ケ丘). End station names on lines keep the bare `JR` (JR難波方面).
- A station item that is part of (P361) another station item in the set gets `parent_id`. Wikidata splits some big stations into one item per company (Kyōto Station, JR West Kyōto Station, JR Central Kyōto Station); the app shows only the item without a parent.
- Some of those station items are run by no JR company in Wikidata, so the operator query misses them and the company items (JR東日本品川駅, JR東海品川駅) would show on their own, without kana or photo. Every item that a station in the set is part of (P361) and that is not in the set is looked up by ID among railway stations, in batches of 100. It joins the set when at least one open or suspended station that is part of it has the same matching name (JR東日本品川駅 and 品川駅, JR博多駅 and 博多駅). It takes the JR companies of those stations, keeps its own names, status and state of use, fills any other empty field (kana, coordinates, opening date, photo, Commons category) from those stations in ID order, and is not itself put under another item. The company items then get it as `parent_id`.
- `status` comes from the closing date (P3999, P576) and the state of use (P5817), and from `scripts/data/station_rules.json` (`closed`), which closes stations that their company has announced as closed while Wikidata still has them open, with the press release it was read from: `closed`, `suspended` (not in operation, temporarily closed), `planned` (proposed, under construction) or `open`. The app shows only `open` stations.
- A station is never deleted. When a station in `stations.json` is no longer returned by Wikidata, its last row is kept with `missing_since` (the refresh date that first missed it) and a status that says why: `merged` with `replaced_by` when the item now redirects to another item, `closed` when it has a closing date or was already closed, `transferred` when its JR operator statement has ended or is deprecated, and `removed` when Wikidata gives no reason. A kept row is not changed again; when Wikidata returns the station later, the fetched row replaces it.

## Stations Wikidata does not tie to a JR company

Some JR stations have a Wikidata item that does not name their JR company as operator (P137), so the operator query above misses them (彦根, 京田辺, 住道 and others). The JR stations of the MLIT N02 station layer fill that in:

- A N02 station that matches a station already in the list by name (company prefix and 駅 removed) within 500 m, but under another JR company, adds its company to that station (a station that N02 lists for JR West and Wikidata only for JR Central gets both).
- When no N02 station of a name and company is within 500 m of a station in the list, but the company has exactly one open or suspended station of that name and all its N02 stations of that name lie within 1 km of each other, the Wikidata coordinate is taken to be wrong (or missing) and the station gets the centre of the N02 points. Its `position` is `mlit-n02`; every other station's is `wikidata`. Wikidata puts 坂田 and 田村 on the same point as 長浜, for example.
- Any other N02 station with no match is looked up in Wikidata by its name plus 駅 as a Japanese label, written with both ケ and ヶ, among railway stations, in batches of 100. The item within 500 m of the N02 station is taken, unless Wikidata names only non-JR operators for it. It enters the list with every field from Wikidata and the company from N02.

## Language

Japanese is the base and English is the translation, in every table. Japanese columns are filled first and are required where a text is required; English columns are optional and stay empty when no English exists, never filled with Japanese. Photo captions take the Japanese caption when Commons has one, and a caption written in Latin script counts as English even when Commons tags it as Japanese.

## Place and reading

- **Prefecture and city:** from P131. The prefecture is the first area up the chain whose Japanese name is a prefecture (ends in 都, 道, 府 or 県). A ward of a designated city is written with its city (京都市下京区, "Shimogyō-ku, Kyoto"); Tokyo's special wards stand alone (千代田区).
- **Romaji:** made from the kana reading in modified Hepburn with long vowels (きょうとえき → Kyōto-eki), m before b, m and p (Shimbashi), and an apostrophe before a vowel after n (Shin'ōsaka). The kana has no word breaks, so compound names come out joined (Nishiakashi-eki).

## Station codes and lines

- **Numbers from official maps:** Wikidata lacks many station numbers and has a few wrong ones. `scripts/data/station_rules.json` (`numbers`) holds the numbers read from each company's own numbering map or station page, with the source of each: JR West's Kinki, Okayama and Hiroshima maps, JR Central's railway map, JR Kyushu's northern Kyushu map, JR Hokkaido's route map, and JR Shikoku's station pages and station timetables. The refresh adds each one Wikidata does not already give to that station. `wrong_numbers` drops the few Wikidata numbers those sources contradict (富士川 CB09, 西小坂井 CA41, 小歩危 D25). Stations a company leaves unnumbered (中央本線 beyond 中津川 apart from 南木曽, 上松 and 木曽福島, 高山本線 between 美濃太田 and 下呂, 山陽本線 between 姫路 and 上郡, seasonal stops such as 津島ノ宮) stay without a number. JR Hokkaido numbers 札幌 as `01`, with no letter, and JR East's site does not answer the refresh's network, so 札幌 and JR East's few missing numbers (東川口) are not filled.
- **Codes:** Wikidata keeps station numbers (JR-A74, JY14) and JR telegraph codes (ニア) in the same property. The build splits them: codes like `JR-A74`, `JY 14` or `G11-1` (a station added between two numbered ones) become `station_numbers`, short katakana codes become `telegraph_code`, anything else goes to `other_codes`.
- **Which line two neighbours share:** when the adjacent-station statement names its line, that line is used. When it does not (most statements), the line is the only one both stations list in P81; neighbours that share two or more lines are left out.
- **Order:** only open and suspended stations count (closed and planned ones are left out). For each line the stations form a graph. Edges that skip stations (express stops listed as neighbours) are dropped when a path through other stations is at most 25% longer. The longest path is the main line, starting at the end nearest Tokyo; stations off it get `branch` set to their junction station; separate pieces (gaps in Wikidata) get `branch` `part-2`, `part-3` and so on. A line run by several JR companies is split into one line per company.
- **Track order:** Wikidata leaves many stations off their lines, so the MLIT N02 layers fill the gaps. Each JR station in the N02 station layer names its company and line; it is matched to a Wikidata station of the same company by name (company prefix and 駅 removed) within 500 m, preferring a station already on the Wikidata line, then a company's own item of a shared station, then the nearest. The N02 line name is matched to the Wikidata line item with the same name (本線 read as 線), the same kind (Shinkansen or not) and the same company, the one with the most Wikidata neighbours when several fit. The N02 track sections of that line are joined, and the matched stations within 300 m of the track are put in order along it; each pair of consecutive stations becomes an edge of the line, added to the Wikidata edges before the order above is worked out.
- **Line numbers per line:** a station number goes on a line when its prefix (`JR-A`) appears on at least 3 stations and either 10% of that line or 3 stations in a row, so a long line numbered only in some sections (山陽本線: A, S, W, X, G and R) keeps the numbers of each section. A number that Wikidata gives with another company as its operator (東武 TJ at 越生 on 八高線) never goes on a JR line.
- **Line symbol:** `symbol` is the number prefix of a line, without `JR-` (O for 大阪環状線, JY for 山手線), when one prefix covers at least half of the stations on its main path. A line numbered in several sections, or mostly unnumbered, has none.
- **Popular name over the official line:** at a station where a popular line runs over an official line (JR京都線 over 東海道本線 at 京都), the official line's stop gets `covered_by`, the id of that popular line, worked out from the popular line's sections. The app lists only the stops with no `covered_by` at a station, so 京都 shows JR京都線, 琵琶湖線, 嵯峨野線, 奈良線 and 東海道新幹線. The official line still lists every station for its own page and map. A line of another company is never covered (JR Central's 東海道本線 at 米原 stays).
- **Stations split by company:** a line that lists a company's own item of a big station (JR West Kyōto Station) lists the parent item instead (Kyōto Station), so the station the app shows has its lines.
- **Ends:** each line stores the names of the first and last stations of its main path (`toward_start_*`, `toward_end_*`), for "方面" signs. Loops have none.
- **Popular names:** an end station in `scripts/data/popular_lines.json` whose Wikidata item has been merged into another item is replaced by that item for the build. `scripts/data/popular_lines.json` defines each popular name (JR神戸線, JR京都線, 山手線…) as sections of official lines between two stations, with the number prefix that belongs to it. The build finds each section on the official line's graph (plus the Wikidata popular item's own neighbours where one exists), joins the sections and takes the numbers with that prefix. A popular line replaces the Wikidata item of the same name, which usually lists only a few stations. A section with a gap in Wikidata is not built and is listed in `popular_missing.json`.
- **Line rules:** `scripts/data/line_rules.json` corrects what Wikidata gets wrong about lines, and each entry says why. `aliases` folds regional or branch items into their official line (東海道線 (静岡地区) into 東海道本線, 成田線我孫子支線 into 成田線): a station listed on both would otherwise share two lines with its neighbours and lose them, which split the line. `ignored` items are popular names spanning several lines (福北ゆたか線); they are left out of the edges and built from `popular_lines.json`. A line is kept only under a JR company that its Wikidata item names as operator; `jr_lines` lists JR lines whose item names no operator, and `excluded` drops freight lines, a bus line and connecting track with no service of its own (their edges stay available to popular names). `main_only` keeps only the main piece of a line whose extra piece comes from through trains, `real_gaps` lists the lines that are in pieces on the ground, and `colors` sets a colour where Wikidata has none or one the company does not use, with the official map it was read from: JR Kyushu's station numbering map for its numbered lines in northern Kyushu, JR Kyushu's route map for its other lines (all drawn in one green) and for 九州新幹線 and 西九州新幹線, JR West's Okayama numbering map for 瀬戸大橋線, JR West's Hiroshima numbering map for 美祢線 (drawn outside the numbered area), and JR Kyushu's numbering map for 若松線 and 原田線. `no_official_color` lists the lines that have no colour from their company: their Wikidata colour, if any, is dropped. 筑豊本線 is one of them, because JR Kyushu colours its three sections (若松線, 福北ゆたか線 and 原田線, built from `popular_lines.json`) and not the whole line. `off_line` takes a station off a line whose N02 track runs past it without a stop (福島 on 東海道線), or that Wikidata puts on a line because its trains run on over another line (徳島 on 鳴門線, 宮崎 on 宮崎空港線); it is left out like a signal station.
- **Signal stations:** a 信号場 or 信号所 is left out of every line's order, and its neighbours are joined, so it is never shown as the previous or next station. It stays in `stations.json` for that, but is not built into the database and does not count as shown: it has no passengers.
- **Rapid sections:** a popular section with `"stops": "numbered"` keeps only the stations that carry the line's number prefix (中央線快速 stops at 四ツ谷 but not 信濃町), plus its two ends.
- **Shapes:** a line takes the N02 sections of the same company and kind whose line name matches after `本線` becomes `線` (`山陽本線` and `山陽線`). Lines that N02 names differently (popular names such as 埼京線) take the sections of the same company that lie along their stations. Sections are joined end to end and simplified to about 200 m and 20 m.

## Other companies' lines

N02 names other companies' lines and operators in its own way (`1号線(御堂筋線)`, operator `東京都`). The refresh reads every railway line in Japan that Wikidata has (one query: Japanese and English labels, Japanese aliases and the operator's labels) and matches each N02 line to one item:

- The N02 name loses its line number (`1号線(御堂筋線)` becomes `御堂筋線`, `11号線半蔵門線` becomes `半蔵門線`).
- Items run by the N02 operator are tried first (`東京都` matches `東京都交通局`), then all items. Within them, the best match wins, in this order: the same label, the same alias, a label ending in the name (`東京メトロ半蔵門線`), an alias ending in it (`横浜市営地下鉄3号線` for `3号線`), and a label ending in the name with `本線` (`阪急京都本線` for `京都線`); a shorter label beats a longer one. When two items still tie, the line is left unmatched.
- A matched line takes the item's Japanese and English labels. The operator keeps its N02 name, except that a city or prefecture (`東京都`, `大阪市`…) becomes the operator of the item (`東京都交通局`); its English name is the item operator's English label. An unmatched line keeps its cleaned N02 name and has no English name.
- Two N02 lines that match the same item at one station (`2号線名城線` and `4号線名城線`) become one row.

## Places near stations

The Explore and Place screens read the `place`, `station_place` and `photo` (with `owner_type` `place`) tables.

- **Which places:** every Wikidata item located in Japan (P17) with coordinates and a Japanese Wikipedia article that is an instance (P31) of one of these classes or a subclass: Buddhist temple (`temple`), Shinto shrine (`shrine`), Japanese castle (`castle`), Japanese garden (`garden`), observation tower and observation deck (`view`), museum (`museum`), restaurant and marketplace (`food`, leaving out inns, which take the old post towns with them, and restaurant chains, which are companies). The classes are looked up by their English label, the item with the most sitelinks winning a shared label, and the refresh stops when a label finds no class or a category finds no place. An item in two categories takes the first in that order. Items with an end date (P576, P3999) are left out. The Japanese Wikipedia article is the bar for being worth a visit; it keeps out the tens of thousands of small shrines and temples Wikidata also lists.
- **Fields:** Japanese and English labels, official name (P1448) when it differs from the label, Wikidata's short description in both languages as the summary, founding year (P571, only when given to the year or better), height in metres (P2048), `heritage` `world_heritage` when the item is a World Heritage Site or part of one (P1435), or is part of (P361) an item that is a World Heritage Site, otherwise `national_treasure` when the item itself is a National Treasure of Japan (a sub-temple does not take the mark of its head temple), city from P131 as for stations, and its photos with their Commons credit (see Photos below). A place is kept only when at least one station lists it.
- **Walking:** each shown station lists up to 12 places within 1,500 m in a straight line. When more are in reach, World Heritage places come first, then National Treasures, then the places with the most Wikipedia language editions. The list is in order of distance. `walk_min` is the straight-line distance times 1.2 for the street detour, at 80 m a minute, so 1,500 m is 23 minutes.
- **A few stops away:** after the walking list, a station lists up to 3 places that are within 800 m of a station one or two stops away on the same line and are not on its own walking list. Only World Heritage places, National Treasures and places with at least 10 Wikipedia language editions count, so a station is not sent two stops for a small shrine. `via_station_id` is the station to ride to, `stops` the number of stops, and `distance_m` and `walk_min` the walk from that station.
- **Not in Wikidata:** opening hours, admission fees and longer history are not filled in; the `hours_*`, `admission_*`, `history_*` and `notes_*` columns stay empty.

## Photos

The station carousel reads up to four rows of `photo` with `owner_type` `station`, and the Place screen up to five with `owner_type` `place`, ordered by `position`.

- **Where they come from:** the item's own photo (P18) comes first. The rest come from its Commons category (P373): the 100 files added to it most recently are listed with their size, type and uploader. A shown station or a place with no P18 still gets photos from its category. Stations the app does not show keep their P18 photo only.
- **Which files:** JPEG, PNG or WebP, at least 1,200 px wide, between 3:4 and 2:1, and not named as a map, plan, diagram or logo (路線図, 構内図, 案内図, 地図, 配線図, 図面). For stations, files named after a train (223系, キハ40形, 225 series, EMU) are left out too, since a station's category holds many train photos.
- **Order:** newest first, one file per uploader before a second one from the same uploader, so a carousel is not four shots of one visit. Files whose names point to a notice rather than the place (発車標, 案内, 時刻表, tickets, toilets, signs and name boards) are left out, and for stations so are ticket machines and files named after another railway company (阪神, 阪急, 近鉄, Metro and the like), which share categories with JR stations.
- **Subcategories:** when a category has fewer usable files than the gallery needs, up to three of its subcategories whose names contain the category's own name are listed too (鹿児島駅's photos are all in "Kagoshima Station (2020)"), leaving out history, train, map and pre-2000 subcategories.
- **A few thousand a run:** a run lists at most 2,000 categories for stations and 2,000 for places (a fifth of each kept for subcategories), starting with the items that have the fewest photos. The items it does not reach keep the photos they had, so the first fill of the galleries takes three runs and later runs only top up.
- **Kept from month to month:** a full gallery whose first photo is still the item's P18 is kept as it is; only its credits are fetched again, and a file that is gone or no longer free is dropped. Galleries that are not full, or whose P18 changed, are picked again. This keeps the same URLs in the app's photo cache and keeps the monthly run short.
- **Licenses:** only files whose Commons license is CC0, public domain, CC BY or CC BY-SA (any version or port) are kept. A file with any other license (GFDL alone, Free Art License, "Attribution" or other custom terms), one marked non-free, or one without an author is skipped, and the next file in order takes its place.
- **URLs:** `url_960` and `url_1920` are Commons thumbnail URLs without the tracking query Commons adds, so the same file keeps the same URL from one refresh to the next and the app's photo cache keeps working.

## Search

The app searches three FTS5 tables, all with the `unicode61` tokenizer and diacritics removed, so `kyoto` finds Kyōto:

| Table | Key | Columns |
| --- | --- | --- |
| `station_search` | `station_id` | `name_ja`, `name_kana`, `name_en`, `name_romaji` |
| `line_search` | `line_id` | `name_ja`, `name_kana`, `name_romaji`, `name_en` |
| `place_search` | `place_id` | `name_ja`, `name_formal` (official name), `name_kana`, `name_romaji`, `name_en` |

- **Kana:** stations, lines and places take Wikidata's kana reading (P1814). A popular line (JR神戸線) takes the reading of its own Wikidata item. Where Wikidata has no reading, the kana and romaji columns stay empty and the row is found by its Japanese and English names.
- **Romaji:** made from the kana as described under "Place and reading".
- **Joined spellings:** when an English name or a romaji has a hyphen or an apostrophe, the column also holds the name without them, so `toji` finds Tō-ji, `sanyo` finds San'yō Main Line and `shinosaka` finds Shin'ōsaka.
- Japanese names are not split into words: a CJK run is one token, so a prefix query (`京都*`) finds 京都タワー, but text in the middle of a name needs a `LIKE` on the Japanese column.

## Attribution

- Station data: Wikidata contributors, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). No attribution is required; the app credits Wikidata anyway.
- Line shapes and other companies' lines: 「国土数値情報（鉄道データ）」（国土交通省）, edition in `meta.json`, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The shapes are simplified and matched to Wikidata lines (processed data). The app has to show this credit wherever it draws the lines.
- Places: Wikidata contributors, CC0 1.0, like the station data.
- Photos: the image files stay on Wikimedia Commons. Only their metadata is stored here. Every photo the app shows must display its `author`, `license` and a link to `source_url`. Photos without a free license or an author are left out.

## Refreshing

The **Data refresh** workflow runs on the 1st of every month and on demand. It fetches Wikidata (one SPARQL query per company, and one per place category) and Commons (one request per station or place category whose gallery is not full, then 50 files per request for the credits, three at a time and at most 170 requests a minute, under Wikimedia's limit of 200 a minute for tools that send a user agent), compares the result with these files by station ID, and opens a pull request when anything changed. The run stops without writing anything when Commons answers a request with an error instead of photos (it waits out a replication lag error four times, 5 to 40 seconds, first), or when more than 5% of a company's stations (`--max-loss`) are missing from Wikidata with no merge, closure or transfer to explain it, which is what an empty answer or a vandalised operator item looks like. On a pull request, the `data:refresh` label runs the same refresh and commits the result to that branch.

When a change to the database reaches `main`, the **Data release** workflow publishes it as a GitHub Release asset named `data-YYYY.MM.DD`, with a `manifest.json` holding its size and SHA-256.

Locally:

```sh
python3 scripts/data/refresh.py --data data --database JRStationsMap/Stations/jr-stations.sqlite --report build/data-report.md
python3 scripts/data/build_db.py --data data --database JRStationsMap/Stations/jr-stations.sqlite --check
```
