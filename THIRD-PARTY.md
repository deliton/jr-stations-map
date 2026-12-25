# Third-party material

The [PolyForm Strict License](LICENSE) covers the app's own code and design. It does not cover the material on this page, which belongs to others or is derived from their work. That material keeps the license of its source, and nothing in LICENSE limits what that license lets anyone do with it.

## Data and texts

| Where | What | Source | License |
| --- | --- | --- | --- |
| `data/*.json`, except the rows below | Stations, lines, codes and places | Wikidata | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `data/admin.json`, `data/line_shapes.json`, `data/line_tracks.json`, `data/station_pins.json`, `data/other_lines.json` | Municipalities, track geometry, other companies' lines | 国土数値情報（国土交通省）, processed | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `data/places.json` (rows with `source` `openstreetmap`), `data/station_places.json` | Food, viewpoints and the list of places near each station | © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) | [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) |
| `data/photos.json`, `data/place_photos.json` | Links, authors and captions of photos. The image files are not in this repository | Wikimedia Commons | per photo, in each entry's `license` |
| `data/text/`, except its README | Station and town texts, summarized and translated | Japanese Wikipedia, articles listed in each file | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.ja) |
| Sample texts in the previews and tests (Swift and Python) that name a Wikipedia article as their source | Short station and town texts | Japanese Wikipedia | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.ja) |

[data/README.md](data/README.md) and [data/text/README.md](data/text/README.md) list every file with its source, license and the credit it needs.

The Android app also downloads the map it draws while it runs. None of it is in this repository:

| What | Source | License |
| --- | --- | --- |
| Map tiles | [OpenFreeMap](https://openfreemap.org/), made from © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) | [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) |
| The layout of the tiles | © [OpenMapTiles](https://openmaptiles.org/) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) for the schema, with a visible credit |

## The bundled database

`database/jr-stations.sqlite`, and the copies published under Releases, are built from the files above. No part of the database is under the PolyForm Strict License. Each table keeps the license of the data in it:

| Tables | License |
| --- | --- |
| `place`, `station_place`, `place_search` | ODbL 1.0 where they hold or are built with OpenStreetMap data, CC0 1.0 for the rows with `source` `wikidata` |
| `line_shape`, `line_track`, `station_pin`, `station_other_line`, and the prefecture and city of each `station` | CC BY 4.0 |
| Every text written from Wikipedia articles: `station_event`, `station_glossary_term`, `story`, `story_event`, `glossary_term`, `town`, `town_event`, `town_highlight`, and `about_ja` and `about_en` of `station` | CC BY-SA 4.0, with the articles in `text_source` |
| `photo` | per photo, in its `license` column |
| Everything else | the license [data/README.md](data/README.md) gives for its file, mostly CC0 1.0 |

Anyone may reuse this data under those licenses. The scripts that build it, in `scripts/`, are part of the app's own code.

## Screenshots

The pictures in `docs/screenshots/iphone` show the app with other people's work in it. The photos come from Wikimedia Commons, and the app crops them to fit:

| File | Photo | Author | License |
| --- | --- | --- | --- |
| `station.webp` | [Nara Station](https://commons.wikimedia.org/wiki/File:Nara_Station,_ekisha.jpg) | Saigen Jiro | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `explore.webp` | [Nonomiya Shrine](https://commons.wikimedia.org/wiki/File:Nonomiya-jinja_haiden.jpeg) | nnh | Public domain |
| `explore.webp` | [Togetsu Bridge](https://commons.wikimedia.org/wiki/File:Japan_Kyoto_Togetsukyo.jpg) | 山中紘治 | [CC BY 2.1 JP](https://creativecommons.org/licenses/by/2.1/jp/) |
| `explore.webp` | [Tenryū-ji](https://commons.wikimedia.org/wiki/File:Tenryuji_Kyoto.jpg) | osakaosaka | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `explore.webp` | [Seiryō-ji](https://commons.wikimedia.org/wiki/File:Seiry%C5%8Dji_No,1.JPG) | Mti | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| `place.webp` | [Ujigami Shrine, large photo](https://commons.wikimedia.org/wiki/File:Ujigami-jinja,_honden.jpg) | Saigen Jiro | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `place.webp` | [Ujigami Shrine, second](https://commons.wikimedia.org/wiki/File:Uji_kami_Jinja_%28Uji,_Kyoto%29_Shrine_hdsr_S5_10.jpg) | Hyppolyte de Saint-Rambert | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `place.webp` | [Ujigami Shrine, third](https://commons.wikimedia.org/wiki/File:Ujigami-jinja,_keidaisha-4.jpg) | Saigen Jiro | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `place.webp` | [Ujigami Shrine, fourth](https://commons.wikimedia.org/wiki/File:Ujigami_jinja14s3s4350.jpg) | 663highland | [CC BY 2.5](https://creativecommons.org/licenses/by/2.5/) |
| `place.webp` | [Ujigami Shrine, fifth](https://commons.wikimedia.org/wiki/File:Uji_kami_Jinja_%28Uji,_Kyoto%29_Shrine_hdsr_S5_07.jpg) | Hyppolyte de Saint-Rambert | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |

The texts about Nara Station, Kyōto Station and Ujigami Shrine are summarized and translated from the Japanese Wikipedia articles [奈良駅](https://ja.wikipedia.org/wiki/%E5%A5%88%E8%89%AF%E9%A7%85), [京都駅](https://ja.wikipedia.org/wiki/%E4%BA%AC%E9%83%BD%E9%A7%85), [下京区](https://ja.wikipedia.org/wiki/%E4%B8%8B%E4%BA%AC%E5%8C%BA) and [宇治上神社](https://ja.wikipedia.org/wiki/%E5%AE%87%E6%B2%BB%E4%B8%8A%E7%A5%9E%E7%A4%BE), under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.ja). The maps are Apple Maps, with lines, stations and places from the data listed above.

## Fonts

| Files in `apps/ios/JRStationsMap/Resources/Fonts` and `fonts` | License |
| --- | --- |
| Inter | [SIL Open Font License 1.1](apps/ios/JRStationsMap/Resources/Fonts/Inter-OFL.txt) |
| Noto Sans JP, cut to the characters the app shows, and the complete files in `fonts/` it is cut from | [SIL Open Font License 1.1](apps/ios/JRStationsMap/Resources/Fonts/NotoSansJP-OFL.txt) |
| Letters for the Android map in `apps/android/feature/map/src/main/assets/map/fonts`, drawn from Inter and Noto Sans JP | SIL Open Font License 1.1, the two files above |
| Space Grotesk | [SIL Open Font License 1.1](apps/ios/JRStationsMap/Resources/Fonts/SpaceGrotesk-OFL.txt) |

## Android libraries

Gradle downloads these when it builds the Android app. Their code is not in this repository, except the Gradle wrapper in `apps/android/gradle/wrapper` (Apache License 2.0).

| Library | License |
| --- | --- |
| [AndroidX and Jetpack Compose](https://developer.android.com/jetpack/androidx) | Apache License 2.0 |
| [Kotlin](https://github.com/JetBrains/kotlin) and [kotlinx.coroutines](https://github.com/Kotlin/kotlinx.coroutines) | Apache License 2.0 |
| [kotlinx.serialization](https://github.com/Kotlin/kotlinx.serialization) | Apache License 2.0 |
| [SQLite](https://sqlite.org/copyright.html), inside AndroidX SQLite | Public domain |
| [ICU4J](https://github.com/unicode-org/icu), tests only | Unicode License v3 |
| [MapLibre Native](https://github.com/maplibre/maplibre-native) | BSD 2-Clause |
| [Robolectric](https://github.com/robolectric/robolectric), tests only | MIT |
| [Roborazzi](https://github.com/takahirom/roborazzi), tests only | Apache License 2.0 |
| [Composable Preview Scanner](https://github.com/sergio-sastre/ComposablePreviewScanner), tests only | MIT |
| [JUnit 4](https://github.com/junit-team/junit4), tests only | Eclipse Public License 1.0 |

## Swift packages

Xcode downloads these when it builds the project. Their code is not in this repository.

| Package | License |
| --- | --- |
| [Prefire](https://github.com/BarredEwe/Prefire) | Apache License 2.0 |
| [swift-snapshot-testing](https://github.com/pointfreeco/swift-snapshot-testing) | MIT |
