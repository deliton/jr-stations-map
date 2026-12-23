# Station text

One file per station in `stations/<Wikidata ID>.json`, one per municipality in `towns/<Wikidata ID>.json` and one per place with an article in `places/<Wikidata ID>.json`, written by `scripts/data/text_run.py` and `scripts/data/text_more.py`, never by hand. Hand fixes go in `corrections.json` (below). Each station file names its municipality in `town`; every station in the same municipality shares that one town file, so the municipality is rewritten and paid for once. Japanese is the base text; English is translated from the Japanese, never written from the sources directly.

## License

Everything in this folder except this README is derived from Japanese Wikipedia articles and is licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.ja), not under the PolyForm Strict license of the code. Each file lists its articles in `sources` with the article URL, the revision it was read at, the history page (the list of authors) and the license. Wherever the app shows this text it must show:

- the `notice` of the file (the text was summarized and rewritten, and translated from Japanese),
- a link to each source article (`url`) and its authors (`history_url`),
- the license name with a link (`license`, `license_url`).

The rest of the database (Wikidata, CC0) stays separate from this folder, so the CC BY-SA terms apply only to this text.

## How the text is made

1. **Sources.** For a station's Wikidata item, the Japanese Wikipedia article linked from it (an operator's own item with no article, such as JR東日本品川駅, uses the station item it is part of (P361) when that item's article is a station article, and takes its municipality from it when it has none; the text then names the station as its article does, 品川駅, and the English as the database does without the operator, Shinagawa Station) (sections 冒頭, 概要, 歴史, 年表, 駅周辺; at most 12,000 characters) and the 歴史 section of the article of the municipality the item is located in (P131; at most 6,000 characters). A ward's own article is used first; when it has no history section, the city above it is used. Notes, references and links sections are left out. Readings written in the articles as `漢字（かな）` are collected from the whole articles.
2. **Rules, no AI.** Dated lines of the 年表 form (`1888年（明治21年）11月1日：…`, `令和元年（2019年）…`, and month lines under a year, including `3月末`) become `rule_timeline`. A line the article wraps in the middle of a sentence is joined back. `era_ok` is `false` when the 和暦 in brackets does not convert to the same year; those lines are not passed to the AI as hints. Lines from before the station opened (`opened_on` in the database) are left out unless they name the station or say 当駅, and so are municipality lines that are not about its formation (merger, split, annexation, rename, 市制・町制・村制).
3. **Japanese rewrite (Claude Haiku 5.5, effort low).** Two kinds of call. The station call reads only the station article and returns `about`, `timeline`, `places` and `glossary`; the town call reads only the municipality article, once per municipality, and returns its `timeline` (formation only) and `highlights`. Both write plain Japanese (である調), each item with the exact sentences it is based on (`quote` or `quotes`) and the source they came from. Events of other companies start with the company's name. The station timeline keeps to this station: a line's or company's event only when it changed who ran the station or what it offered, nothing about other stations, roads or offices. The town timeline keeps to mergers, splits, renames and city or town status. `highlights` holds up to four notable facts about the municipality (history, nature, culture, disasters). A subject the source leaves out is the station, and no text starts with 同社, 同年 or 同駅. The `about` text gives the location only down to the municipality.
4. **Checks.** An item is dropped, and listed in `dropped` with the reason, when:
   - a quote is not in that source, or is too short to be a sentence (a place may quote just its own name); a quote the model cut in the middle is first replaced by the one source sentence with the same start and end,
   - a year is not the date of the quote's line (or of the year heading above a month line),
   - the event is from before the station opened and its quote does not name the station (planning of the station in its own article, such as 新駅設置, 起工 or 期成同盟会, is kept); the opening year is the earlier of the database date and the first line of the article that says the station opened (`…として開業`), because the database date is sometimes later than the real opening,
   - the text starts with 同 (a reference to a subject it does not name),
   - a town timeline event is not about the municipality's formation (merger, split, 誕生, 発足, 改称, 成立, 市制 or 町政, 〜を廃し〜を設置 and the like), is only about districts (郡) or a merger council, or moves only part of a village, an 大字 or a boundary without forming a municipality; the town timeline keeps at most 8 events, formation events first,
   - two items of the same kind have the same text,
   - a highlight quotes routine local news (town halls, roads, schools, co-operatives, industrial parks, hospitals, mascots, anniversaries) or is about a murder,
   - a place or term is not named in its quotes,
   - a number in the rewritten text is not in its quotes, or at least 15% of its kanji, katakana, letters and digits are not (the station's own name, the section heading and the source article's title excepted; one paraphrase character such as 在 in 現在 or 取 in 取扱い is allowed), which catches facts added from outside the quotes,
   - a text is empty or too long.

   An `about` whose first sentence is "…にある…駅である" without the station as subject gets "<station>は、" in front before it is checked.
5. **Readings.** `reading` is only filled from a reading written in the articles. The AI never supplies one.
6. **English translation.** A second call sees only the checked Japanese text and a name table: English names from Wikidata and the database (stations with and without 駅, lines, operators, prefectures and municipalities whose Japanese name appears in the text, when the name is unique; the station's own prefecture and municipality always) and kana readings from the articles, plus names written only in hiragana inside 「」 and hiragana line nicknames inside （） (きのくに線), whose reading is the kana itself. Katakana names in 「」 are usually foreign words and are translated back (Seaside Liner), never romanized. Municipality names from the database lose their romanized suffix (Kaiyō-chō is Kaiyō, Kita-ku is Kita Ward). Names with a reading are romanized by the model and checked against a modified Hepburn conversion of that reading. Names written in Latin letters stay as written, companies with an established English name are translated, and any other name is described by its kind ("two villages merge") instead of being copied or guessed. Addresses stop at the municipality; 郡 names are left out everywhere, and ward names not in the table too. Years are Western years only, with no era names. 荷物 is parcels or luggage and 貨物 is freight. An English text with any Japanese character or bracket is set to `null` and listed in `dropped`, and so is one with a romanized word (one with a macron) that is not from the table, one that uses a romanized name that did not match its reading, and one that names a place as "X Town", "X Village", "X City", "X Ward", "X Prefecture" or "X District" where X, the word right before it, is not from the table, and one that translates 荷物 as freight when the Japanese has no 貨物. The five modern era names (Meiji to Reiwa) count as known words, and a possessive 's is ignored. A romanized name that did not match its reading only drops texts when the table does not already know every word of it. `name_en` of a place is `null` when the place has no English name or reading in a source. When the translation has a different number of items or loses a year, the Japanese is kept and every English field is `null`.

7. **More text (`scripts/data/text_more.py`).** A second pass over files that already have `status` `ai`, in three parts:
   - **Stations.** One call reads the station article (S1) and the municipality article (S2) and returns the History screen's `title` (at most 30 characters), `intro` and `today` (at most 200 characters each; `today` only from S1), glossary terms up to six in all (terms already in `glossary` are not repeated) and `building`, the year the current station building was finished or first used. Each item has its quotes and goes through the same checks as above; `building` is kept only when its quote is in S1, names the station building (駅舎, 駅ビル) and its completion (完成, 竣工, 落成, 使用開始, 新築, 改築…), and the year is the year of that line. The English comes from a second call that sees only the checked Japanese. It all goes in `story`, with the sources it read in `revisions` and the S2 article in `extra_sources`. The station's own reading, `kana`, is the reading the article gives for its own title (`西明石駅（にしあかしえき）`); no AI is involved.
   - **Towns.** Each highlight gets a short title (`title_ja`, at most 24 characters) made only of the words of its own text, then its English (`title_en`).
   - **Places.** For each place in `data/places.json` with a Japanese Wikipedia article, one call reads the article (冒頭, 歴史, 沿革, 由緒, 縁起, 概要, 起源; at most 8,000 characters) and returns up to four history paragraphs, each with its quotes, checked like the station text, then translated. They go in `places/<Wikidata ID>.json`. A place without an article gets no file.
   - **Missing English.** Items whose Japanese has no English (`en` is `null`) are translated again once, with the reasons the earlier English was not used, and the same checks. So are items whose English has an era year (Shōwa 37), a romanized municipality suffix (Nishi-shi, Kita-ku), or a station's name where the Japanese uses the same characters without 駅 for something else (北条氏 as "Kitajō clan"); station names that are also a prefecture or municipality with the same English (東京, 鎌倉) do not count. The name table the model sees only lists such a short station name when the text names the station with 駅, so 北条氏 is read from the article (Hōjō); the checks still accept the station's romanization (上郡 as Kamigōri) when the model uses it. Municipality names from the municipality article lose their suffix too. English with an era year or a municipality suffix is set to `null`; when the new translation of an item fails its checks, English that had neither stays as it was. Story parts, highlight titles and place histories are included. `retranslated` marks a file that was tried. With `--stations` and no `--place-ids`, only the places linked to those stations run; in the workflow, `place_ids` lists places to run instead of all of them.

   A file is skipped when its station article has a newer revision than the file, so the station text runs first. A part is not called again while its version and source revisions are unchanged; a story whose `today` gives an address below the municipality (丁目, 番地, 大字) is written again. Japanese text with a character Noto Sans JP cannot draw (a Korean letter in place of a katakana one) is rejected by the checks, and `text_db.py` leaves such a story part, highlight title, glossary term or place history out of the database. The same `--mode`, `--max-usd` and `--save-replies` apply: the run stops before any call when the estimate of the calls it needs is above `--max-usd`, and stops making calls once the measured usage reaches it, leaving the rest for a later run. In the station text workflow, choose `part: more`.

`status` is `dry-run` (sources and rules only, no AI call), `ai` or `no-source`. `review` lists conflicts between the article and the database that a person should settle: the article says the station is closed, or that it is a signal station rather than a passenger station. A station whose sources have the same revisions and whose `prompt_version` is current is not sent to the AI again.

What the checks cannot catch: a rewrite that uses the quote's own words but changes their meaning or its subject (a line "abolished" where the source says the signal station was), a scope change in English, a line or company event that does not concern the station, a glossary entry whose quote uses the term without explaining it, an English description that adds a word such as "River" to a name, and a romanized name without a macron that the model did not list. These need a person to read the output.

## Hand corrections

`corrections.json` is a list of fixes a person writes after reading the output. Each run applies them after the AI and the checks, and to files it keeps without a call, so a fix survives later runs. Japanese is the base: `ja` is required and `en` is its translation (`null` when there is none).

```json
[
  {"id": "parcels-1986", "target": "<station ID>", "kind": "timeline", "match": "荷物の扱いを廃止する。", "ja": "荷物の扱いを廃止する。", "en": "Parcel handling ends.", "note": "the model wrote freight"},
  {"id": "repeat-highlight", "target": "<town ID>", "kind": "highlights", "match": "<the exact ja text>", "drop": true},
  {"id": "about-subject", "target": "<station ID>", "kind": "about", "ja": "<new about>", "en": "<its translation>"}
]
```

`target` is a station or town ID, `kind` is `about`, `timeline`, `places`, `glossary` or `highlights`, and `match` is the item's whole Japanese text (not needed for `about`). A fix is applied once and its `id` is added to the file's `corrected`. A timeline event always needs its English: a unit test lists the events without one, and their translation goes in this file. When a re-run rewrites the item so `match` no longer fits, the run report lists the fix under "Corrections that matched nothing", so it can be rewritten or removed.

## English written by hand

`english.json` is a list of English texts a person translated from the Japanese, for items whose English was missing, did not say what the Japanese says, or left out a name the Japanese gives ("a private railway" for 播州鉄道).

```json
[
  {"target": "<station ID>", "kind": "timeline", "match": "<the exact ja text>", "en": "<its translation>"},
  {"target": "<station ID>", "kind": "glossary", "match": "<the exact ja text>", "en": "<its translation>", "term_en": "<the term>"}
]
```

`target` is a station, town or place ID. `kind` is `about`, `timeline`, `glossary`, `highlights` (with `title_en`), `title`, `intro` or `today` (the parts of a story), `history` (a paragraph of a place) or `town_name` (`match` is then the town's Japanese name). Every run of `text_run.py` and `text_more.py` puts these texts back while the Japanese is the same, so a later run cannot undo them; when the Japanese changes, the entry no longer applies and the new text gets its own translation. The monthly data refresh does not touch `data/text`.

## Weakest stations

```sh
python3 scripts/data/text_weak.py --text data/text --limit 50
```

ranks station and town files by what went wrong (no source 10, no `about` 4, each review flag 4, empty timeline 3, each Japanese item without English 1, each dropped item 1) and prints the IDs of the stations to re-run. The station text workflow adds the top 20 to its summary.

## Database

`scripts/data/text_db.py` (called by `scripts/data/build_db.py`) loads every file with `status` `ai`; files in any other status are left out. Japanese bodies are required; English bodies may be `NULL`.

| Table | Content |
| --- | --- |
| `station.about_ja`, `station.about_en` | The station's `about` |
| `station.name_kana`, `station.name_romaji`, `station_search.name_kana` | The reading from `kana`, only where Wikidata has none and the station's name is the article's title |
| `station.building_year` | `story.building`, only where the data has none |
| `story` | The station's History header: `title`, `intro` and `today` (Japanese and English) and `source_ids`, the sources they quote |
| `station_event` | The station's `timeline`, in file order (`seq`), with the year |
| `station_glossary_term` | The station's `glossary`, then the terms of `story`, six at most: term, reading, English term and explanation |
| `town`, `town_event`, `town_highlight` | The municipality's name, `timeline` and `highlights` with their titles |
| `place.history_ja_md`, `place.history_en_md` | A place's history paragraphs, separated by a blank line; the English only when every paragraph has one |
| `station_town` | The link from each station file to its town, when that town file is loaded |
| `text_source` | Every source article of every loaded station (`owner_type` `station`, with the municipality article of `story` as its `S2`), town (`town`) and place (`place`) file: title, URL, revision, history URL, license and license URL |
| `text_notice` | The distinct `notice` texts; `text_source.notice_id` points to the one of its file |

Every event, term and highlight keeps its `source_id` (`S1`…), which is the `source_id` of its row in `text_source` with the same owner. Only stations that are in the `station` table are loaded. A station with no file of its own takes the file and the town of the first of its company items (stations whose `parent_id` it is) that has one, so 品川駅 shows the text written for JR東日本品川駅. The `places` of station files are not loaded: they have no coordinates, and places come from their own pipeline.

## Running

```sh
python3 scripts/data/text_run.py --stations Q590272 --mode dry-run --report build/text-report.md --prompts build/text-prompts
```

A record whose English was left out because the translation did not match is called again on the next run even when its sources and prompt are unchanged. `--workers N` runs N stations, and then N towns, at the same time; a station or town whose call fails is listed under "Errors" in the report and the rest still run. Wikipedia and Wikidata answers are fetched once per run even when many stations share a town. `--save-replies <folder>` keeps every raw model reply, so a later check can replay a run with `--mode replay` without paying again. `--mode live` needs `ANTHROPIC_API_KEY` and stops before any call when the estimate is above `--max-usd`. On a pull request, the `text:sample` label runs the dry run on four sample stations and commits the result; `text:live` does the same with the AI, using the `ANTHROPIC_API_KEY` secret of the `anthropic-pr` environment. A live run on `main` uses the `anthropic` environment instead, which only `main` can use, so no other branch, pull request or workflow can read the production key. The `anthropic-pr` key is a separate key with a low monthly spend limit in the Anthropic Console.
